// Check live prefix then decoded validity and polling paths, independent of normal NCP load.
#include "Vipl.h"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <vector>
using namespace std;

enum class Stop { Poll, Next, Write, Service, Chain, Second, More, SectionD, SectionE, Plan, Extended, Yes, Probe };

static void run(bool delayed, bool live, Stop stop){
    bool continuation=stop>=Stop::Next, write=stop>=Stop::Write, service=stop>=Stop::Service;
    bool chain=stop>=Stop::Chain, second=stop>=Stop::Second;
    bool servicing=false;
    Vipl d;
    ostream &log=live?cerr:cout;
    vector<unsigned char> mem(262144,0xa5),bus(818),reply(8);
    ifstream steps("build/initest-replay/steps");
    if(!ifstream("build/initest-replay/bus",ios::binary).read((char*)bus.data(),bus.size()) ||
       !ifstream("build/initest-replay/reply",ios::binary).read((char*)reply.data(),reply.size()) || !steps)
        throw runtime_error("missing INITEST inputs");
    if(continuation){
        bus.resize(826);
        if(!ifstream("build/initest-replay/next",ios::binary).read((char*)bus.data()+818,8))
            throw runtime_error("missing continuation");
    }
    if(write){
        bus.resize(1346);
        if(!ifstream("build/initest-replay/write",ios::binary).read((char*)bus.data()+826,520))
            throw runtime_error("missing captured Write");
    }
    if(chain){
        bus.resize(1354);
        if(!ifstream("build/initest-replay/chain",ios::binary).read((char*)bus.data()+1346,8))
            throw runtime_error("missing chained 03 after Write");
    }
    array<unsigned,128> external{};
    if(second){
        bus.resize(1874);
        if(!ifstream("build/initest-replay/second",ios::binary).read((char*)bus.data()+1354,520))
            throw runtime_error("missing second Write");
    }
    if(stop>=Stop::More){
        ifstream file(stop>=Stop::Extended?"build/initest-replay/extended":stop==Stop::Plan?"build/initest-replay/plan":stop>=Stop::SectionE?"build/initest-replay/section-e":"build/initest-replay/more",ios::binary);
        if(!file) throw runtime_error("missing YES continuation");
        bus.insert(bus.end(),istreambuf_iterator<char>(file),istreambuf_iterator<char>());
        if(bus.size()<=1874) throw runtime_error("empty YES continuation");
    }
    unsigned end=1874, start=1874, block=0, origin=0;
    unsigned routine=0, checks=0;
    bool sectionE=false, entry=false, parity=false, cleared=false, returned=false;
    unsigned highest=1, interrupted=0, maximum=0;
    bool last_io=false, lag=false, handoff=false;
    array<unsigned,6> displays{},retired{};
    unsigned dma=0, step=0;
    auto receive=[&](unsigned start,unsigned len){
        if(!live) return;
        vector<unsigned char> data(len);
        if(!cin.read((char*)data.data(),len)) throw runtime_error("short live input");
        for(unsigned i=0;i<len;i++)
            if((len!=8 || !i || i>=4) && data[i]!=bus.at(start+i))
                throw runtime_error("unexpected live prefix");
    };
    receive(0,2);
    auto edge=[&](){ d.clk=1; d.eval(); d.clk=0; d.eval(); };
    auto reg=[&](unsigned i){ d.inspect=i; d.eval(); return unsigned(d.gr); };
    d.scanner_run=1; d.line23_dcd=d.line23_dsr=0; d.timer_tick=0; d.csb1_present=1; d.load=1; d.clk=0; d.eval(); edge(); d.load=0;
    unsigned pos=2,out=0,answers=0,n=0;
    unsigned next=0x5de, polls=0, events=0;
    struct Event { unsigned pc, port, value; bool write; };
    static const Event io[]={
        {0x57e,0x55,0x121,false}, {0x59c,0x5c,0x21,false},
        {0x5ec,0x50,0x438,true}, {0x5f0,0x51,0x450,true},
        {0x5f4,0x55,0x3050,true}, {0x5f8,0x55,0x3121,false},
        {0x608,0x5c,0x21,false}, {0x61a,0x54,0x43e,true},
        {0x61e,0x57,0x3e,true}, {0x512,0x76,0,false},
        {0x51e,0x72,0xff06,true}, {0x522,0x77,0,false}
    };
    log<<"INITEST stalls="<<delayed<<endl;
    for(unsigned t=0;t<120000000;t++){
        auto check=[&](bool ok,const char *why){
            if(!ok){
                log<<"clock "<<t<<" bus "<<pos<<" PC "<<hex<<d.pc<<dec<<endl;
                throw runtime_error(why);
            }
        };
        d.eval();
        if(!answers && d.cmd_ready && pos<50){
            receive(pos,8);
            d.cmd_valid=1; d.cmd=bus[pos]; d.count=bus[pos+6]*256+bus[pos+7]; pos+=8;
            if(pos==50) receive(pos,768);
            answers=d.cmd==4?2:1;
        }
        if(continuation && polls==8 && pos==818){
            receive(pos,8);
            check(d.cmd_ready && bus[pos]==3,"03 selection");
            d.cmd_valid=1; d.cmd=bus[pos]; d.count=bus[pos+6]*256+bus[pos+7];
            pos+=8; answers=1;
            log<<t<<" accept 03"<<endl;
        }
        if(write && out==9 && pos==826){
            receive(pos,8); receive(pos+8,512);
            check(d.cmd_ready && bus[pos]==1,"Write selection");
            d.cmd_valid=1; d.cmd=bus[pos]; d.count=bus[pos+6]*256+bus[pos+7];
            pos+=8; answers=1;
        }
        if(chain && out==10 && pos==1346){
            receive(pos,8);
            check(d.cmd_ready && bus[pos]==3,"post-Write 03 selection");
            d.cmd_valid=1; d.cmd=3; d.count=1; pos+=8; answers=1;
        }
        if(second && out==11 && pos==1354){
            receive(pos,8); receive(pos+8,512);
            check(d.cmd_ready && bus[pos]==1,"second Write selection");
            d.cmd_valid=1; d.cmd=1; d.count=512; pos+=8; answers=1; dma=0; step=0;
        }
        if(out>=12 && !answers && pos<bus.size() && (pos<3162 || sectionE)){
            receive(pos,8);
            check(d.cmd_ready && (bus[pos]==1 || bus[pos]==9 || bus[pos]==3),"unexpected continuation");
            d.cmd_valid=1; d.cmd=bus[pos]; d.count=bus[pos+6]*256+bus[pos+7];
            pos+=8; answers=1; start=pos; end=start;
            if(d.cmd==1 || d.cmd==9){
                check(d.count && d.count<=512 && start+d.count<=bus.size(),"invalid Write count");
                receive(start,d.count);
                end+=d.count; dma=0;
            }
        }
        if(( (pos>=1874 && pos<end) || (pos>=1362 && pos<1874) || (pos>=50 && pos<818) || (pos>=834 && pos<1346 && write)) && (!delayed || t%5==1)){
            d.data_valid=1; d.data=bus[pos];
        }
        d.response_ready=!delayed || t%7==1;
        d.eval();
        d.ack=d.req && (!delayed || t%3==1);
        unsigned a=d.addr;
        if(d.req) d.rd=mem.at(a)*256+mem.at(a+1);
        d.eval();
        if(out>=12 && d.steal && d.ack){
            if(!dma) {check(a==0x438 && !d.be && d.rd==0x8800,"continuation CW");}
            else if(dma==1){
                origin=d.rd;
                check(a==0x43a && !d.be && origin==(sectionE?0x700:0xb00)+512*block,"continuation destination");
                log<<t<<" destination "<<hex<<origin<<dec<<endl;
            } else {
                unsigned i=dma-2;
                check(i<end-start && a==origin+(i&~1u) && d.be==((i&1)?1:2) &&
                      d.pointer==origin+i && d.residual==512-i &&
                      ((i&1)?(d.wd&255):(d.wd>>8))==bus.at(start+i),"continuation DMA");
            }
            ++dma;
        }
        if((out==9 || out==11) && d.steal && d.ack){
            const unsigned origin=out==9?0x700:0x900;
            const unsigned payload=out==9?834:1362;
            if(dma<2){
                check(!d.be && a==0x438+2*dma && d.rd==(dma?origin:0x8800),"Write CW");
            } else {
                unsigned i=dma-2;
                check(i<512 && a==origin+(i&~1u) && d.be==((i&1)?1:2) &&
                      d.pointer==origin+i && d.residual==512-i &&
                      ((i&1)?(d.wd&255):(d.wd>>8))==bus.at(payload+i),"Write lane");
            }
            ++dma;
        }
        if(entry && d.ack && d.be && !d.steal) maximum=max(maximum,a);
        if(d.ack && (d.be&2)) mem.at(a)=d.wd>>8;
        if(d.ack && (d.be&1)) mem.at(a+1)=d.wd;
        bool sent=d.data_valid && d.data_ready;
        if(d.response_valid && d.response_ready){
            check(answers && (out>=12 || out<(second?12u:chain?11u:service?10u:continuation?9u:8u)),"unexpected reply");
            // OUT 54 supplies DE without UX. The adapter adds CE.
            if(out>=12){
                log<<"response "<<hex<<unsigned(d.response)<<" residual "<<d.residual<<dec<<endl;
                check(pos==end && d.response==12 && !d.irq,"continuation status");
                if(start!=end){
                    check(dma==end-start+2 && d.residual==512-(end-start),"continuation count");
                    for(unsigned i=0;i<end-start;i++){
                        unsigned expected=origin+i==0x75e?4:bus[start+i];
                        check(mem[origin+i]==expected,"continuation image");
                    }
                    ++block;
                }
                log<<t<<" status 0C at offset "<<pos<<endl;
            } else if(out==7){
                check(events==9 && reply.at(out)==0xd && d.response==0xc,"IPL status");
                log<<t<<" status 0C (R5 0D)"<<endl;
            } else if(out==8){
                check(d.response==0xc && !d.irq,"03 status");
                log<<t<<" 03 status 0C"<<endl;
            } else if(out==9 || out==11){
                check(servicing && step==17 && d.response==12 && !d.irq,"Write status");
                log<<t<<" Write status 0C"<<endl;
            } else if(out==10){
                check(d.response==12 && !d.irq,"post-Write 03 status");
                log<<t<<" chained 03 status 0C"<<endl;
            } else check(d.response==reply.at(out),"R5 channel reply");
            if(live) cout.put(char(d.response)).flush();
            ++out;
            answers--;
        }
        if(d.io_req && d.io_write) external[d.port_no]=d.io_out;
        if(d.io_req && d.io_write && d.port_no==0x70){
            edge();
            check(d.retire,"OUT 70 retirement");
            if(!d.hard_stop){
                log<<t<<" bypassed OUT 70 "<<hex<<d.pc<<dec<<endl;
                throw runtime_error("bypassed diagnostic failure");
            }
            log<<"OUT 70 at "<<hex<<d.pc<<" instruction "<<d.ir<<" level "<<int(d.level)
               <<" group "<<(d.level<=2?0:d.level-2)<<" R0(IAR)..7";
            for(unsigned i=0;i<8;i++) log<<" "<<reg(i);
            log<<" C/Z "<<int(d.carry)<<"/"<<int(d.zero)<<" displays "<<external[0x71]
               <<" "<<external[0x72]<<" flags "<<d.flags<<" INCWAR "<<d.incwar<<" memory 710..719";
            for(unsigned i=0x710;i<0x71a;i++) log<<" "<<unsigned(mem[i]);
            log<<dec<<endl;
            ifstream index("docs/initial-test.csv");
            string row;
            getline(index,row);
            while(getline(index,row)){
                istringstream fields(row);
                string f[13];
                for(auto &value:f) getline(fields,value,',');
                if(!f[8].empty() && stoul(f[8],nullptr,16)==d.pc && stoi(f[2])==d.level){
                    log<<"candidate "<<f[0]<<" "<<f[1]<<" expected "<<f[5]
                       <<" check C/Z "<<f[6]<<" "<<f[10]<<" "<<f[11]<<endl;
                    throw runtime_error("programmed diagnostic stop");
                }
            }
            throw runtime_error(d.pc<0x700?"loader stop, unknown code":"unknown programmed stop");
        }
        if(out>=12 && d.io_req){
            if(d.pc!=0x2d28 && d.pc!=0xcbe && d.pc!=0xd8c && d.pc!=0xc2e && d.pc!=0x2d8c && d.pc!=0x512 && d.pc!=0x51e && (d.pc!=0x522 || d.io_in))
                log<<t<<" "<<hex<<d.pc<<(d.io_write?" OUT ":" IN ")<<int(d.port_no)
                   <<" "<<(d.io_write?d.io_out:d.io_in)<<dec<<endl;
        } else if(out==11 && d.io_req && d.pc==0x646){
            check(d.port_no==0x71 && d.io_write && d.io_out==1,"Write display");
        } else if(out==11 && d.io_req && step==2 && !d.irq){
            check(d.pc==0x522 && d.port_no==0x77 && !d.io_write && !d.io_in,"second poll");
            step=0;
        }
        else if(servicing && d.io_req){
            static const Event sequence[]={
                {0x512,0x76,0,false},{0x51e,0x72,0xff06,true},{0x522,0x77,8,false},
                {0x530,0x79,9,false},{0x546,0x72,6,true},{0x57e,0x55,0x1100,false},
                {0x59c,0x5c,0x4020,false},{0x5b4,0x59,0x900,false},{0x5be,0x55,0x1100,false},
                {0x5c0,0x52,0,false},{0x5ec,0x50,0x438,true},{0x5f0,0x51,0x450,true},
                {0x5f4,0x55,0x3050,true},{0x5f8,0x55,0x3100,false},{0x608,0x5c,0x4020,false},
                {0x61a,0x54,0x43e,true},{0x61e,0x57,0x3e,true}
            };
            check(step<17 && (d.irq || (out==11 && step<2)),"Write IRQ lifetime");
            auto e=sequence[step++];
            if(out==11 && e.port==0x59) e.value=0xb00;
            check(d.pc==e.pc && d.port_no==e.port && d.io_write==e.write &&
                  (e.write?d.io_out:d.io_in)==e.value,"Write service I/O");
            log<<t<<" "<<hex<<e.pc<<(e.write?" OUT ":" IN ")<<e.port<<" "<<e.value<<dec<<endl;
        } else if(d.io_req && (events || d.pc==0x57e)){
            const auto &e=io[events<9?events:9+(events-9)%3];
            check(d.pc==e.pc && d.port_no==e.port && d.io_write==e.write &&
                  (e.write?d.io_out:d.io_in)==e.value,"diagnostic I/O");
            if(events++<12) log<<t<<" "<<hex<<e.pc<<(e.write?" OUT ":" IN ")
                                <<e.port<<" "<<e.value<<dec<<endl;
        }
        edge(); d.cmd_valid=0;
        if(sent){ pos++; d.data_valid=0; }
        check(!d.error,"CA2 error");
        if(d.fault) log<<"fault IR "<<hex<<d.ir<<dec<<endl;
        check(!d.fault,"CCU fault");
        if(out>=12 && answers && start<end && d.irq && d.incwar==0x43c){
            check(dma==end-start+2 && d.pointer==origin+end-start,"continuation IRQ");
        }
        if(servicing){
            if(out==11 && pos>=1362){
                if(d.irq) check(pos==1874 && dma==514 && d.pointer==0xb00 && !d.residual &&
                    equal(bus.begin()+1362,bus.begin()+1874,mem.begin()+0x900),"second IRQ");
                continue;
            }
            if(out>=12 && pos>1874){
                if(!answers && start){
                    check(d.cmd_ready && !d.irq,"continuation release");
                    if(pos==bus.size() || pos==3162){
                        if(stop==Stop::More || (sectionE && (stop==Stop::SectionE || stop==Stop::Plan || stop==Stop::Extended))) return;
                        start=0;
                    }
                }
                if(!start && d.retire){
                    if(stop==Stop::Probe && sectionE && ((d.pc>=0x28a0 && d.pc<0x2d20) || d.pc>=0x2f80 || d.pc<0x200)){
                        log<<t<<" retire "<<hex<<d.pc<<" "<<d.ir<<" L"<<int(d.level);
                        for(int i=0;i<8;i++) log<<" "<<reg(i);
                        log<<" "<<int(d.carry)<<int(d.zero)<<dec<<endl;
                    }
                    if(sectionE){
                        unsigned level=d.level;
                        check(level>=1 && level<=5,"E level");
                        retired[level]++;
                        if(level>highest){
                            static const unsigned first[]={0,0,0x80,0x100,0x180,0x2e3a};
                            static const unsigned seed[]={0,0,0x114,0x194,0x1114,0x1194};
                            log<<t<<" enter L"<<level<<" PC "<<hex<<d.pc<<dec<<endl;
                            check(level==highest+1 && d.pc==first[level],"E priority");
                            for(unsigned i=1;i<8;i++){
                                if(level==5 && i==3) continue; // LH at entry
                                check(reg(i)==seed[level]+16*(i-1),"E group retention");
                            }
                            check(!d.zero && d.carry==(level==5),"E entry flags");
                            highest=level;
                        }
                        if(d.pc==0x33f8) displays[level]++;
                        if(d.pc==0x2e86) displays[5]++;
                        if(level==5 && d.pc==0x2fe8){
                            check(d.ir==0x31f4 && reg(0)==0x2fea,"L5 I/O check");
                            last_io=true;
                        }
                        if(level==1 && d.pc==0x10){
                            check(d.ir==0x82 && highest==5,"L1 reentry");
                            ++interrupted;
                        }
                        if(last_io && d.pc==0x28c8 && level==1) lag=reg(1)==0x2fe6;
                        if(d.pc==0x30c8 && level==1){
                            check(highest==5 && last_io && lag && interrupted==286 &&
                                  reg(0)==0x46c && external[0x72]==0x8208,"E final branch");
                            log<<t<<" handoff 030C8 -> 0046C, max store "<<hex<<maximum<<dec
                               <<" L1 checks "<<interrupted<<endl;
                            for(unsigned j=1;j<=5;j++)
                                log<<"L"<<j<<" displays "<<displays[j]<<" retired "<<retired[j]<<endl;
                            handoff=true;
                        }
                        if(handoff && d.pc==0x61e){
                            check(!d.irq && d.cmd_ready && d.incwar==0x438 && d.control==0x3050 &&
                                  maximum==0x3fffe && external[0x57]==0x3e,"control loader ready");
                            log<<t<<" YES controller ready CW "<<hex<<(mem[0x438]*256+mem[0x439])
                               <<" "<<(mem[0x43a]*256+mem[0x43b])<<dec<<endl;
                            return;
                        }
                        continue;
                    }
                    if(d.pc==0x410){
                        unsigned state[]={0x800,0x20,0,0x400,0,0xc0ff,0,0x2c};
                        for(unsigned i=0;i<8;i++) check(reg(i)==state[i],"D initial registers");
                        check(d.level==1 && d.carry && !d.zero,"D entry flags");
                        log<<t<<" D entry 00800"<<endl;
                        entry=true;
                    }
                    static const unsigned branches[]={0x830,0x838,0x84a,0x858,0x86a,0x878,0x88a,0x898};
                    static const unsigned patterns[]={0,0,0xffff,0xffff,0x5555,0x5555,0xaaaa,0xaaaa};
                    if(checks<8 && d.pc==branches[checks]){
                        check(d.ir==0x8804 && reg(0)==d.pc+6 && reg(2)==patterns[checks] &&
                              d.zero && d.carry==(checks>=2),"0108 check");
                        ++checks;
                    }
                    if(d.pc==0xa0a) parity=reg(3)==0x6400 && reg(6)==0xfffc;
                    if(d.pc==0xa2e) cleared=reg(3)==0;
                    if(d.pc==0xed0 || d.pc==0x2ed0){
                        ++routine;
                        check(external[0x72]==(routine*256+8) && d.level==1,"D routine display");
                    }
                    if(d.pc==0x4a2){
                        check(entry && checks==8 && routine==12 && parity && cleared &&
                              d.irq && external[0x57]==0xac,"D return to loader");
                        returned=true;
                    }
                    if(returned && d.pc==0x61e){
                        check(!d.irq && d.incwar==0x438 && d.control==0x3050 &&
                              d.cmd_ready && d.level==1,"D loader rearm");
                        log<<t<<" D complete, loader rearmed CW "<<hex
                           <<(mem[0x438]*256+mem[0x439])<<" "<<(mem[0x43a]*256+mem[0x43b])<<dec<<endl;
                        if(stop==Stop::SectionD) return;
                        check(mem[0x438]==0x88 && !mem[0x439] && mem[0x43a]==7 && !mem[0x43b],"E CW");
                        sectionE=true; block=0; returned=false;
                    }
                }
                continue;
            }
            if(out==12){
                check(d.cmd_ready && !answers && !d.irq && d.incwar==0x438 &&
                      d.control==0x3050 && d.flags==0x3000 && d.pointer==0xb00 &&
                      !d.residual && equal(bus.begin()+1362,bus.begin()+1874,mem.begin()+0x900),"second release");
                if(stop==Stop::Second) return;
                continue;
            }
            check(d.level==1 && d.pointer==0x900 && !d.residual,"Write service state");
            if(d.retire && d.pc==0x61e){
                check(!d.carry && d.zero,"Write C/Z");
                unsigned expected[]={0x620,0x4020,0,0x400,0,0x80ff,0,0x3e};
                for(unsigned i=0;i<8;i++) check(reg(i)==expected[i],"Write registers");
            }
            if(out==10 && pos==1346){
                auto image=bus;
                image[834+0x5e]=4;
                check(d.cmd_ready && !answers && !d.irq && d.incwar==0x438 &&
                      d.control==0x3050 && d.flags==0x3000 &&
                      equal(image.begin()+834,image.begin()+1346,mem.begin()+0x700),"Write release");
                if(!chain) return;
            }
            if(out==11){
                check(!answers && d.cmd_ready && !d.irq,"post-Write 03 release");
                if(!second) return;
            }
            continue;
        }
        if(out==9 && pos>=834){
            check(!d.response_valid,"premature Write response");
            if(d.irq){
                check(pos==1346 && dma==514 && d.pointer==0x900 && !d.residual &&
                      d.flags==0x1100 && d.incwar==0x43c && d.control==0x1050 &&
                      equal(bus.begin()+834,bus.begin()+1346,mem.begin()+0x700),"Write IRQ state");
                log<<t<<" IRQ "<<pos<<" DMA "<<dma<<" pointer "<<hex<<d.pointer<<" flags "<<d.flags<<dec<<endl;
                if(!service) return;
                servicing=true; continue;
            }
        } else if(out==9){
            check(d.cmd_ready && !answers && !d.irq && d.control==0x3050 &&
                  d.incwar==0x438 && d.pointer==0x700 && d.residual==254,"03 release");
            if(!write) return;
        }
        if(d.retire && d.pc>=0x400 && n<75){
            if(!n){
                bool image=pos==818 && equal(bus.begin()+50,bus.begin()+818,mem.begin()+0x400);
                check(image && d.pc==0x404,"IPL DMA image");
            }
            for(unsigned x:array<unsigned,8>{d.pc,d.ir,d.level,reg(0),reg(1),reg(3),reg(5),reg(7)}){
                unsigned expected;
                check(bool(steps>>hex>>expected) && x==expected,"R5 retirement");
            }
            n++;
            if(n==75) check(d.pc==0x5dc && events==2,"live prefix boundary");
        }
        else if(d.retire && n==75){
            // After 005DC there is no live oracle. Check instruction bytes
            // against the original DMA payload and decoded control flow.
            unsigned offset=50+next-0x400;
            check(d.level==1 && d.pc==next &&
                  d.ir==bus.at(offset)*256+bus.at(offset+1),"post-prefix instruction");
            next+=2;
            switch(d.pc){
            case 0x5fa:
                check(reg(1)==0x3121 && d.carry && !d.zero,"INCWAR test");
                next=0x600; break;
            case 0x600:
                check(reg(1)&0x1000,"OUTCWAR test");
                next=0x606; break;
            case 0x606: check(reg(7)==0x43e,"normal status"); break;
            case 0x614: next=0x61a; break;
            case 0x620: check(reg(5)==0x80ef,"error flag clear"); break;
            case 0x624: next=0x634; break;
            case 0x63e: next=0x64c; break;
            case 0x64c: next=0x46a; break;
            case 0x46a: next=0x46e; break;
            case 0x46e: next=0x4de; break;
            case 0x4e2: next=0x4f4; break;
            case 0x4f6: next=0x510; break;
            case 0x52a:
                next=0x510;
                ++polls;
                check(events==9+3*polls && out==(pos>=834?9:8) && answers==unsigned(pos>=834) && !d.irq &&
                      (pos>=834 || (d.cmd_ready && d.flags==0x3000 && d.control==0x3050 &&
                      d.incwar==0x438 && d.residual==254 && d.pointer==0x700)) &&
                      mem[0x418]==9 && mem[0x419]==6 && (pos>=834 || (mem[0x764]==0xa5 && mem[0x765]==0xa5)),
                      "poll state");
                check(!d.carry && d.zero && d.ir==0xa81d,"poll branch");
                for(unsigned i=0;i<8;i++){
                    static const unsigned expected[]={0x510,0,0,0x400,0,0x80ef,0,0x2c};
                    check(reg(i)==expected[i],"poll registers");
                }
                if(polls==8){
                    log<<t<<" 768 bytes, 75 live comparisons, 8 polls at 0052A A81D"
                        <<" R0-R7"<<hex;
                    for(unsigned i=0;i<8;i++) log<<" "<<reg(i);
                    log<<dec<<" C/Z 0/1"<<endl;
                    if(!continuation) return;
                }
            }
            check(reg(0)==next,"decoded next PC");
            if(d.pc==0x5fa || d.pc==0x600 || d.pc==0x606)
                log<<t<<" "<<hex<<d.pc<<" "<<d.ir<<" -> "<<next<<dec<<endl;
        }
    }
    throw runtime_error("INITEST timeout");
}
int main(int argc,char **argv) try {
    string mode=argc==1?"poll":argv[1];
    bool live=mode=="live" || mode.find("live-")==0;
    if(live) mode=mode=="live"?"poll":mode.substr(5);
    const vector<string> names={"poll","next","write","service","chain","second","more","section-d","section-e","plan","extended","yes","probe"};
    auto it=find(names.begin(),names.end(),mode);
    if(argc>2 || it==names.end()) throw runtime_error("bad mode");
    Stop stop=static_cast<Stop>(it-names.begin());
    run(false,live,stop);
    if(!live) run(true,false,stop);
}
catch(const exception &e){ cerr<<e.what()<<endl; return 1; }
