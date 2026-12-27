#include <algorithm>
#include "Vipl.h"
#include <array>
#include <fstream>
#include <iostream>
#include <random>
#include <stdexcept>
#include <vector>
using namespace std;
using Bytes=vector<unsigned char>;

static void check(bool ok, const string &why){
    if(!ok) throw runtime_error(why);
}
static Bytes read_file(string name){
    ifstream f(name,ios::binary);
    check(bool(f),"missing "+name);
    return Bytes(istreambuf_iterator<char>(f),{});
}

#include "sdlc.h"
#include "load_check.h"

struct Bench {
    Vipl d;
    Bytes mem=Bytes(1<<18,0xa5);
    mt19937 rng{3705};
    bool slow;
    unsigned clocks=0, delay=0, writes=0, reads=0;
    bool pending=false;
    array<unsigned,4> held{};
    unsigned reg(unsigned i){ d.inspect=i; d.eval(); return d.gr; }
    void edge(){
        d.clk=1; d.eval(); d.clk=0; d.eval();
    }
    void reset(){
        pending=false; writes=reads=0;
        d.b_tick=d.b_rx=d.line23_cts=d.line23_bit_tick=0;
        d.line20_rx_tick=d.line20_cts=d.line20_bit_tick=0;
        d.line20_rx=1;
        d.scanner_run=1;
        d.timer_tick=0; d.load=1; d.ack=d.cmd_valid=d.data_valid=d.response_ready=0;
        d.clk=0; d.eval(); edge(); d.load=0; d.eval();
        check(!d.irq && !d.response_valid && !d.data_ready && !d.error,"reset");
    }
#include "assignment.h"
    void run(string mode, bool stalls, bool truncated, bool live, bool interrupt_write=false, bool absent=false, unsigned modem=0, unsigned pcf=2){
        d.csb1_present=!absent;
        bool bsc=modem&4;
        d.line23_dcd=bsc && (modem&1);
        d.line23_dsr=bsc && (modem&2);
        modem&=3;
        d.line20_dcd=!bsc && (modem&1);
        d.line20_dsr=!bsc && (modem&2);
        unsigned stage=0, lines=0;
        bool alternate=false, bad_return=false;
        slow=stalls;
        bool probe=mode=="probe-activation";
        bool act02=mode=="act02" || mode=="act02-late";
        bool act32=act02 || mode=="act32" || mode=="act32-late";
        bool act03=act32 || mode=="act03" || mode=="act03-late";
        bool act09=act03 || mode=="act09" || mode=="act09-late";
        bool act31=act09 || mode=="act31" || mode=="act31-late";
        bool read02=act31 || mode=="read02" || mode=="read02-late";
        bool select52=read02 || mode=="select52" || mode=="select52-late";
        bool noop23=select52 || mode=="noop23" || mode=="noop23-late";
        bool tso=mode=="tso20" || mode=="realtso20";
        bool enter=tso || mode=="enter" || mode=="realenter";
        bool retry23=mode=="bsc-retry";
        unsigned ackMs=mode=="bsc-ack180" ? 180 : mode=="bsc-ack200" ? 200 : 176;
        check(!live || (!retry23 && ackMs==176),"offline BSC experiments only");
        bool tso23=ackMs!=176 || mode=="bsc-tso" || mode=="realtso23";
        bool terminal23=retry23 || tso23 || mode=="bsc-terminal" || mode=="realkey23";
        bool poll=terminal23 || mode=="bsc-poll" || mode=="realpoll";
        bool cluster=poll || mode=="bsc23" || mode=="realbsc";
        bool display=enter || mode=="display" || mode=="realdisplay";
        bool lus=cluster || display || mode=="lus" || mode=="reallus";
        bool station_act=lus || mode=="actpu" || mode=="realpu";
        bool link=station_act || mode=="link20" || mode=="station20";
        bool external=mode=="realtso23" || mode=="realkey23" || mode=="realpoll" || mode=="realtso20" || mode=="realenter" || mode=="realbsc" || mode=="realdisplay" || mode=="reallus" || mode=="realpu" || mode=="serial20" || mode=="station20";
        bool pu=link || external || mode=="pu20";
        bool write23=pu || noop23 || mode=="write23" || mode=="write23-late";
        bool select23=write23 || mode=="select23" || mode=="select23-late";
        bool late=mode=="act02-late" || mode=="act32-late" || mode=="act03-late" || mode=="act09-late" || mode=="act31-late" || mode=="read02-late" || mode=="select52-late" || mode=="noop23-late" || mode=="write23-late" || mode=="late-dsr" || mode=="select23-late";
        bool idle=mode=="idle20";
        bool connected=idle || select23 || late || mode=="connected";
        bool peer=connected || probe || mode=="peer";
        bool activate=mode=="activate" || peer;
        bool assignment=mode=="assign" || activate;
        if(assignment) mode="load";
        bool full=mode=="load";
        LoadCheck proof;
        if(full) proof.begin(mem);
        unsigned limit=full?158:mode=="write3"?3:mode=="write2"?2:mode=="write"?1:0, ordinal=0;
        bool writing=limit!=0, extended=writing || mode=="break", real=extended || mode=="ncp", capture=real || mode=="smoke", short_ccw=mode=="short";
        string path="build/"+mode;
        Bytes bus=capture?read_file(path+".bus"):Bytes{
            6,0x60,5,0,0,0,0,0,0,14,0xa8,3,0,14,0x11,0xc8,0x80,12,0x51,0x44,0x57,0x74,0xa8,3};
        // Synthetic pre-NCP program. Use the same IPL path and status
        // release as builtin, then issue adapter OUT/IN instructions.
        vector<unsigned> expected_reads;
        unsigned stop_pc=0x40c;
        if(mode=="adapters"){
            bus.resize(bus.size()-2);
            auto emit=[&](unsigned op){bus.push_back(op>>8); bus.push_back(op);};
            auto output=[&](unsigned op,unsigned v){
                emit(0x8000|(v>>8)); emit(0x8100|(v&255)); emit(op);
            };
            auto input=[&](unsigned op,unsigned v){
                emit(op); expected_reads.push_back(v);
            };
            for(unsigned port:{0x5704,0x5714})
                for(unsigned pattern:{0xffff,0,0xaaaa,0x5555}){
                    output(port-0x600,pattern);
                    input(port+8,pattern);
                }
            // Synthetic X402 and diagnostic bus/tag readback.
            output(0x5174,0x0d); input(0x575c,0x8021);
            output(0x5184,0x6680); input(0x578c,0x6688);
            output(0x51b4,0xc800); input(0x57bc,0xc800);
            output(0x5174,8); input(0x575c,0x21);
            input(0x578c,8); input(0x57bc,0);
            // X403 and a diagnostic No-Op selection, including bad order.
            output(0x5174,9);
            output(0x51b4,0x8800); input(0x57bc,0x8800);
            output(0x5184,0x6080);
            output(0x51b4,0xc800); input(0x57bc,0xc820);
            output(0x51b4,0x8800); input(0x57bc,0x8830);
            output(0x5184,0x380); output(0x51b4,0xa800);
            output(0x5144,0x400); output(0x5134,0x8000);
            output(0x5184,0xaa80);
            input(0x573c,0x8000); input(0x574c,0x600); input(0x57bc,0xa820);
            input(0x57cc,0x1000); input(0x578c,0xaa88);
            output(0x5184,0xff81);
            input(0x573c,0); input(0x574c,0); input(0x57bc,0);
            input(0x57cc,0); input(0x578c,8); input(0x575c,0x8021);
            output(0x5174,8); input(0x575c,0x21);
            for(unsigned address:{0,0xffff,0xaaaa,0x5555}){
                output(0x4104,address);
                input(0x470c,0x800|(address&0x3fe));
            }
            output(0x7194,0x20);
            for(unsigned bar:{0x840,0x8be,0x841,0x83e,0x8c0}){
                output(0x4104,bar); input(0x470c,bar&~1u); output(0x4134,0x4206);
                input(0x77dc,absent || (bar!=0x840 && bar!=0x8be)?0x1000:0);
                output(0x7174,4); input(0x77dc,0);
            }
            output(0x4104,0x840);
            output(0x4134,0x8004);
            input(0x473c,absent?0:0xfff0); input(0x776c,absent?0:0x4000);
            output(0x4134,0x4004);
            input(0x473c,0); input(0x776c,0);
            output(0x4144,0xffa5); input(0x474c,absent?0:0x3a5);
            output(0x4144,0x5a); input(0x474c,absent?0:0x5a);
            // L1 diagnostic readback. L2/L3 snapshots are checked from LOAD.
            output(0x4154,0xab); input(0x475c,absent?0:0xab00);
            output(0x4164,0x3ff); input(0x475c,absent?0:0xabff);
            output(0x4104,0x846);
            input(0x474c,0); input(0x475c,0);
            output(0x4164,0x38); output(0x4154,bsc?0:0x4202);
            output(0x4144,0x35fe);
            input(0x475c,absent?0:bsc?0xe:0x20e); input(0x474c,absent?0:0x1fe);
            output(0x4104,0x8be); input(0x475c,0);
            output(0x4154,0x72); input(0x475c,absent?0:0x7200);
            output(0x4104,0x841); output(0x4154,0); input(0x475c,0);
            output(0x4104,0x840);
            input(0x474c,absent?0:0x5a); input(0x475c,absent?0:0xabff);
            // Exercise one connected interface at a time.
            if(bsc) output(0x4104,0x846);
            output(0x4154,pcf);
            for(unsigned i=0;i<48;i++) emit(0x8000);
            unsigned pdf=bsc?0x1fe:0x5a;
            unsigned flags=(modem&1?0x800:0) | (pcf==2 && (modem&2)?0x4000:0)
                           | (pcf==5 && !(modem&2)?0x1000:0);
            unsigned next=pcf==2 && (modem&2) ? 4 : pcf;
            input(0x474c,absent?0:pdf|flags);
            input(0x475c,absent?0:(next<<8)|(bsc?0xe:0xff));
            output(0x4104,bsc?0x840:0x846);
            input(0x475c,absent?0:bsc?0xabff:0x20e);
            stop_pc=0x400+bus.size()-10;
            emit(0xa803);
            bus[8]=bus[12]=(bus.size()-10)>>8;
            bus[9]=bus[13]=bus.size()-10;
        }
        // Advertise 13 bytes while leaving the module length field at 14.
        if(short_ccw){ bus[9]=13; bus.pop_back(); }
        Bytes ram=capture?read_file(path+".ram"):Bytes(bus.begin()+10,bus.end());
        Bytes reply=capture?read_file(path+".reply"):Bytes{12};
        if(short_ccw) reply[0]=1;
        ifstream ref(path+".steps");
        reset();
        unsigned pos=2, sent=0, response=0, compared=0, start=0;
        bool entry=false, first=false, loop=false, sync=false, finished=false;
        bool issued=false, status_written=false, released=false;
        unsigned since_last=0;
        bool post=false;
        const unsigned target=writing?1:extended?9:5;
        Bytes ros=read_file("build/ros.bin");
        unsigned copied=0;
        unsigned stores=0, service=0, blocked=0, prepared=0;
        bool held_reply=false;
        unsigned length=ram.size(), base=0x400;
        unsigned cw=0x1fa, high=0x8ff8;
        auto receive=[&](unsigned at,unsigned n){
            if(!live) return;
            for(unsigned i=0;i<n;i++){
                int b=cin.get();
                check(b!=EOF,"live disconnect");
                if(n==8 && i>=1 && i<=3) continue;
                check(b==bus.at(at+i),"live mismatch at bus offset "+to_string(at+i));
                bus[at+i]=b;
            }
        };
        receive(0,2);
        try {
        for(clocks=0;clocks<(full?6000000:3000000);clocks++){
            if((!finished || extended) && !issued && d.cmd_ready && !d.cmd_valid){
                receive(pos,8);
                d.cmd=bus.at(pos);
                d.count=bus.at(pos+6)*256+bus.at(pos+7);
                pos+=8;
                if(full && d.cmd==0x31){
                    check(finished && ordinal==158 && compared==82 && !sync && response==reply.size() &&
                          pos==bus.size() && d.count==1 && !absent && stage==10 && proof.ncp && proof.steps==proof.oracle().size() &&
                          proof.payload==81156 && proof.unique==80888 && (proof.manifest>>ws).eof(),"load boundary");
                    cerr<<dec<<"load stalls="<<slow<<" fetch="<<proof.fetch<<" entry="<<proof.entry
                        <<" 13728 A820 -> 1374A NCP retired through release="<<proof.ncp
                        <<" R5="<<proof.steps<<" payload="<<proof.payload<<" distinct="<<proof.unique
                        <<" status=8C 31 boundary="<<clocks<<endl;
                    if(assignment) assign_channel(bus,live,activate,peer,probe,connected,late,select23,write23,noop23,select52,read02,act31,act09,act03,act32,act02,idle,pu,external,link,station_act,lus,display,enter,cluster,tso,poll,terminal23,tso23,retry23,ackMs);
                    return;
                }
                if(d.cmd==1){
                    ++ordinal;
                    if(ordinal==3){
                        Bytes chain={0x90,0xa1,0xff,0xd8,0x87,0x60,4,0x28};
                        check(d.incwar==0x400 && d.control==0x2000 &&
                              prepared==0xff && equal(chain.begin(),chain.end(),mem.begin()+0x400),"third Write CWs");
                    } else if(ordinal==4){
                        check(stores==5 && prepared==15 && mem[0x400]==0x88 && !mem[0x401] &&
                              mem[0x402]==6 && !mem[0x403],"fourth Write CW");
                    } else if(ordinal==2) check(d.incwar==0x400 && d.control==0x2000 && mem[0x400]==0x88 && !mem[0x401] &&
                                      mem[0x402]==2 && !mem[0x403],"next CW");
                    check(d.incwar==0x400 && d.control==0x2000,"prepared INCWAR");
                    prepared=0;
                }
                if(d.cmd==1 && ordinal>limit){
                    check(extended && finished && !interrupt_write && !truncated && compared==82 && !sync && response==reply.size() && pos==bus.size(),"boundary");
                    cerr<<mode<<" stalls="<<slow<<" clocks="<<clocks<<" R5="<<compared
                        <<" IPL=264 break=376 residual=0088 next=20000 status=0C"
                        <<(writing?", 03 completed, write=512 residual=0000 next=00200 status=0C":"")
                        <<(limit>=2?", 03 completed, write2=512 residual=0000 next=00400 status=0C":"")
                        <<(limit==3?", 03 completed, write3=40+472 residual=0000 next=00600 status=0C":"")
                        <<", next 03 completed, 01 count 0200 received"<<endl;
                    return;
                }
                if(d.cmd==1 || d.cmd==9){
                    bool ordinary=d.cmd==1;
                    if(ordinary || ordinal) check(writing && post && d.control==0x2000 && d.incwar==0x400,"write setup");
                    else check(post && d.control==0x200c && d.incwar==0x40c,"break setup");
                    sent=reads=writes=service=blocked=0;
                    length=d.count; base=0x1fe88; cw=0x40c; high=0x8801;
                    if(ordinary || ordinal){
                        base=ordinary?(ordinal-1)*512:ordinal*512;
                        cw=0x400; high=0x8800|(base>>16);
                        if(ordinal==158){ base=0x408; high=0x8010; }
                    }
                    status_written=released=false;
                }
                if(d.cmd==5 || d.cmd==9 || d.cmd==1){
                    start=pos;
                    receive(start,d.count); pos+=d.count;
                    if(full) proof.record(bus,start,d.count);
                }
                d.cmd_valid=1;
            }
            bool targeted=d.cmd==target && (!writing || ordinal==limit);
            bool wb=d.cmd==9, ordinary=d.cmd==1;
            bool final_record=full && ordinal==158 && ordinary;
            bool tail=wb && ordinal==157;
            bool split=ordinary && ordinal==3;
            auto address=[&](unsigned i){
                return split && i<40 ? 0x1ffd8+i : base+i;
            };
            if(d.data_ready && !d.data_valid && sent+unsigned(truncated && targeted)<length
               && (!slow || rng()%7==0)){
                d.data=bus.at(start+sent); d.data_valid=1;
            }
            d.response_ready=!slow || rng()%4==0;
            if((wb || ordinary) && slow && d.response_valid && blocked<8){
                ++blocked;
                d.response_ready=0;
            }
            d.eval();
            check(!held_reply || d.response_valid,"dropped stalled response");
            held_reply=d.response_valid && !d.response_ready;
            bool command=d.cmd_valid && d.cmd_ready;
            bool data=d.data_valid && d.data_ready;
            bool answer=d.response_valid && d.response_ready;
            if(d.response_valid){
                check(issued && d.response==reply.at(response),"unexpected bus response");
                if(d.cmd==5) check(released && (first || short_ccw) && !d.irq,"early IPL status");
            }
            if(ordinary && issued && !final_record){
                check(d.data_buffer==0x100 && d.command_reg==(reads>=2?0x4020:0x4000),"write fields");
                check(d.irq==(writes==length && !released),"write request");
                bool valid=split && (reads==1 || reads==2);
                bool armed=!reads || valid || service>=5;
                check(d.flags==((released?0x101:0x100) | (armed?0x2000:0)),"write flags");
                if(split && reads==2)
                    check(writes<=40 && d.pointer==0x1ffd8+writes && d.residual==40-writes,"first segment");
                if(reads==(split?4:2))
                    check(d.pointer==base+writes && d.residual==512-writes,"write counters");
                if(split && writes==40 && reads<4)
                    check(sent==40 && !d.data_ready && !d.cmd_ready,"chain boundary");
                if(service<=3)
                    check(d.incwar==cw+2*reads && d.control==(reads && !valid?0:0x2000),"write CW consumption");
                if(d.io_req && (d.port_no!=0x76 && (d.port_no!=0x77 || d.irq))){
                    struct Event { unsigned pc,ir,port,value; };
                    static const Event sequence[]={
                        {0x1fec0,0x717c,0x77,8}, {0x1fecc,0x515c,0x55,0x100},
                        {0x1fed6,0x512c,0x52,0}, {0x1ff70,0x5104,0x50,0x400},
                        {0x1ff76,0x5154,0x55,0x2000}, {0x1ff7c,0x5744,0x54,0x400},
                        {0x1ff82,0x5174,0x57,0x3e}
                    };
                    check(service<7 && d.irq && d.level==1,"unexpected write service");
                    auto e=sequence[service];
                    check(d.pc==e.pc && d.ir==e.ir && d.port_no==e.port &&
                          d.io_write==(service>=3) && (d.io_write?d.io_out:d.io_in)==e.value,
                          "write service order");
                    ++service;
                }
                if(d.response_valid) check(released && service==7,"early write response");
            }
            if(full && issued && (ordinary || wb || d.cmd==5) && reads && !(reads&1)){
                check(d.pointer==proof.destination+writes-proof.segment &&
                      d.residual==proof.capacity-(writes-proof.segment),"manifest counters");
            }
            if(final_record && issued){
                check(d.data_buffer==0x100 && d.command_reg==(reads>=2?0x4020:0x4000) &&
                      d.irq==(writes==length && !released),"final command");
                if(reads==2) check(d.pointer==base+writes && d.residual==length-writes &&
                                  d.incwar==0x404 && !d.control,"final CW");
                if(d.response_valid) check(released && proof.ncp && d.flags==0x101,"early final response");
            }
            if(wb && issued){
                check(d.data_buffer==0x900 && d.command_reg==(writes==length?0x220:0x200),
                      "break command fields");
                check(d.irq==(writes==length && !released),"break request timing");
                bool armed=!reads || service>=3;
                unsigned base_flags=released?0x141:writes==length?0x160:0x140;
                check(d.flags==(base_flags | (armed?0x2000:0)),"break flags");
                if(reads==2)
                    check(d.pointer==base+writes && d.residual==512-writes,"break counter");
                if(reads==2 && !service)
                    check(d.incwar==cw+4 && d.control==(tail?0:0xc),"CW not consumed");
                if(d.io_req && !d.io_write && d.port_no==0x55){
                    check(service==0 && d.io_in==0x160 && d.irq,"stop service");
                    ++service;
                }
                if(d.io_req && d.io_write && (d.port_no==0x50 || d.port_no==0x55 ||
                                               d.port_no==0x54 || d.port_no==0x57)){
                    const unsigned ports[]={0,0x50,0x55,0x54,0x57};
                    const unsigned values[]={0,0x400,0x2000,0x400,0x3e};
                    check(service>0 && service<5 && d.port_no==ports[service] &&
                          d.io_out==values[service] && d.irq,"break service order");
                    ++service;
                }
                if(d.response_valid) check(released && service==5,"early break response");
            }
            if(!(mode=="adapters" && finished) && d.io_req && d.io_write && d.port_no==0x54){
                if(short_ccw) check(!entry && d.io_out==0x100,"short status");
                else check(first && d.io_out==(final_record?0x8400:real?0x400:0xc00),"bad OUT 54");
                status_written=true;
            }
            if(mode=="adapters" && (d.flags&0x8000))
                check(!d.cmd_ready && !d.data_ready && !d.steal && !d.response_valid && !d.irq,
                      "external activity in diagnostic wrap");
            // Later diagnostic mode writes belong to the loaded program.
            if(!(mode=="adapters" && finished) && d.io_req && d.io_write && d.port_no==0x57 && (first || (short_ccw && status_written)) && (!final_record || (d.io_out&16))){
                check(status_written && d.irq && (short_ccw || d.io_out==(real && !final_record?0x3e:0x18)),"bad release");
                released=true;
            }
            array<unsigned,4> request{d.addr,d.be,d.wd,d.steal};
            if(pending) check(d.req && request==held,"stalled request changed");
            else if(d.req){
                held=request; pending=true; delay=slow?rng()%6:0;
                if(interrupt_write && final_record && d.steal && writes==2) delay=5;
                if(slow && split && d.steal && (writes==40 || writes==39)) delay=5;
            }
            d.ack=d.req && !delay;
            if(interrupt_write && targeted && writes>=(final_record?2u:split?39u:101u) && d.steal && d.be && !d.ack){
                cerr<<"reset during stalled DMA write at byte "<<writes<<endl;
                reset();
                check(!d.steal && !d.control && !d.pointer && !d.residual && d.flags==0x10,
                      "pending DMA survived LOAD");
                return;
            }
            if(delay) --delay;
            if(d.ack){
                pending=false;
                unsigned a=d.addr;
                check(!(a&1),"odd storage request");
                if(!d.level){
                    check(!d.steal && a==(copied&~1u) && d.be==(2>>(copied&1)),"ROS lane");
                    check(((d.wd>>(copied&1?0:8))&255)==ros.at(copied),"ROS data");
                    ++copied;
                } else check(copied==512,"incomplete ROS copy");
                d.rd=(mem[a]<<8)|mem[a+1];
                if(d.steal && !d.be){
                    if(full){
                        if(reads&1) check(d.rd==proof.low,"manifest low CW");
                        else proof.cw(start,writes,a,d.rd);
                    }
                    if(split){
                        const unsigned words[]={0x90a1,0xffd8,0x8760,0x428};
                        check(reads<4 && writes==(reads<2?0:40) && a==cw+2*reads &&
                              d.rd==words[reads],"chained CW fetch");
                    } else check(reads<2 && a==cw+2*reads && d.rd==(reads?base&65535:high),"CW fetch");
                    ++reads;
                }
                if(full && proof.jumped && !proof.ncp && d.fetching){
                    check(a==0x13728 && d.rd==0xa820,"NCP fetch");
                    proof.fetch=clocks;
                }
                for(unsigned j=0;j<2;j++) if(d.be&(2>>j)){
                    if((ordinal==2 || ordinal==3) && !d.steal && a>=0x400 && a<0x408){
                        check(writes==512 && d.level==1,"early CW preparation");
                        if(split){
                            const unsigned offsets[]={0,1,2,3,1};
                            const unsigned values[]={0x88,0,6,0,0};
                            check(service==3 && stores<5 && a+j==0x400+offsets[stores] &&
                                  d.pc==(stores<2?0x1ff50:0x1ff52) &&
                                  d.ir==(stores<2?0x2381:0x2182) &&
                                  ((d.wd>>(8-8*j))&255)==values[stores],"fourth CW stores");
                            ++stores;
                        }
                        prepared |= 1u<<(a+j-0x400);
                    }
                    mem[a+j]=d.wd>>(8-8*j);
                    if(full){
                        if(d.steal) proof.dma(writes,a+j,bus.at(start+writes));
                        else if(proof.tracing) proof.stores.push_back(((a+j)<<8)|mem[a+j]);
                        else if(!proof.steps) proof.shadow[a+j]=mem[a+j];
                        else {
                            // The instruction after release can retire under reply backpressure.
                            check(released && final_record && d.pc==0x74d6 && d.ir==0x45a1 &&
                                  a==0x4be0 && d.be==3 && d.wd==0x18,"unexpected CPU overwrite");
                            proof.shadow[a+j]=j?0x18:0;
                        }
                    }
                    if(d.steal){
                        check(d.be==(2>>j) && reads==(split && writes>=40?4:2) && a+j==address(writes) && writes<sent &&
                              mem[a+j]==bus.at(start+writes),"DMA byte");
                        if(++writes==length && (wb || ordinary)){
                            for(unsigned i=0;i<length;i++)
                                check(mem[address(i)]==bus.at(start+i),"DMA RAM");
                        }
                    }
                }
            }
            if(answer){
                if(full && (ordinary || wb || d.cmd==5)){
                    proof.ram(mem);
                }
                if(live) cout.put(d.response).flush();
                ++response;
                if(d.cmd!=4 || d.response==12) issued=false;
                if(d.cmd==5){
                    post=extended; finished=!extended;
                }
                if(d.cmd==9){
                    check(!slow || blocked==8,"missing break status stall");
                    check(released && !d.irq && writes==length && d.pointer==base+length &&
                          d.residual==512-length && d.incwar==0x400 && d.control==0x2000,"break completion");
                    finished=!writing;
                }
                if(d.cmd==1){
                    check(!slow || blocked==8,"missing Write status stall");
                    check(released && !d.irq && writes==length && d.pointer==base+length && !d.residual &&
                          d.incwar==(final_record?0x404:0x400) && d.control==(final_record?0:0x2000),"write completion");
                    finished=ordinal==limit;
                }
            }
            unsigned io=d.io_req?(d.io_write?0x200:0x100)|d.port_no:0;
            unsigned value=io?(d.io_write?d.io_out:d.io_in):0;
            edge();
            if(command){ d.cmd_valid=0; issued=true; }
            if(data){ d.data_valid=0; ++sent; }
            if(d.fault || d.error){
                cerr<<hex<<"fault PC "<<d.pc<<" op "<<d.ir<<endl;
                throw runtime_error("RTL fault");
            }
            if(truncated && targeted && writes+1==length){
                check(!d.irq && !d.response_valid && (wb || ordinary || !entry),"truncated transfer completed");
                if(++since_last==500){
                    cerr<<"truncated transfer held, resetting"<<endl;
                    reset();
                    check(!d.control && !d.pointer && !d.residual && !d.cmd_ready,"stale transfer");
                    return;
                }
            }
            if(d.retire){
                if(full && proof.jumped && stage<10){
                    // CXFINIT offsets from the assembler listing, independent of R5.
                    auto mark=[&](unsigned expected,bool ok){
                        check(stage==expected && ok && d.level==1,"CSB enable stage "+to_string(expected));
                        ++stage;
                    };
                    switch(d.pc){
                    case 0x137da:
                        mark(0,d.ir==0xb901 && reg(1)==0x137de && reg(0)==0x13850);
                        cerr<<"CXFPRIOR call clock "<<clocks<<endl;
                        break;
                    case 0x13850: mark(1,io==0x240 && value==0x840); break;
                    case 0x13856: mark(2,io==0x279 && value==0x28); break;
                    case 0x1385c: mark(3,io==0x243 && value==0x4206); break;
                    case 0x1385e:
                        alternate=absent;
                        mark(4,d.ir==0x77dc && io==0x17d && value==(absent?0x1000:0) && reg(7)==value);
                        break;
                    case 0x13860: mark(5,d.ir==0xf610 && d.zero==!absent && d.carry==absent); break;
                    case 0x13862:
                        mark(6,d.ir==0x884a && reg(0)==(absent?0x13864:0x138ae));
                        cerr<<"SYSMCHK "<<(absent?"program check":"clear")<<" clock "<<clocks<<endl;
                        break;
                    case 0x13868: mark(7,absent && io==0x277 && value==0x4004); break;
                    case 0x1386e: mark(8,absent && io==0x279 && value==0x10); break;
                    case 0x138b2: mark(7,!absent && io==0x279 && value==0x10); break;
                    case 0x13926:
                        check(stage==8 && reg(5)==0x840+2*lines && reg(4)==0x13a41+lines &&
                              d.zero==(lines==63),"priority walk");
                        ++lines;
                        break;
                    case 0x1392e: mark(8,lines==64 && reg(7)==0 && reg(0)==0x137de); break;
                    case 0x137e0:
                        check(stage==9 && d.ir==0x8804 && d.zero==!absent &&
                              reg(0)==(absent?0x137e2:0x137e6) && reg(7)==(absent?255:0),"CSB return");
                        bad_return=absent;
                        if(!absent){
                            ++stage;
                            cerr<<"CSB1 enabled clock "<<clocks<<endl;
                        }
                        break;
                    case 0x137e4:
                        mark(9,bad_return && alternate && reg(2)==0x40 && d.ir==0x7290);
                        cerr<<"CSB1BAD in R2 clock "<<clocks<<endl;
                        reset();
                        return;
                    }
                }
                if(full && !alternate) proof.retire(*this,io,value);
                if(wb && !tail && d.pc==0x498)
                    check(d.ir==0x2506 && reg(5)==base,"L destination");
                if(wb && !tail && d.pc==0x49c)
                    check(d.ir==0x5088 && reg(0)==base+4,"LR entry");
                if(d.pc==0x176 && !proof.jumped) sync=true;
                if(capture && sync && !(d.pc>=0x194 && d.pc<0x1a0)){
                    array<unsigned,9> actual{d.pc,d.ir,d.level,reg(0),reg(1),reg(3),reg(5),reg(7),unsigned(d.irq)*8};
                    for(unsigned i=0;i<actual.size();i++){
                        unsigned want;
                        check(bool(ref>>hex>>want),"missing retirement");
                        if(actual[i]!=want){
                            cerr<<hex<<"PC "<<d.pc<<" field "<<i<<" expected "<<want<<" got "<<actual[i]<<endl;
                            throw runtime_error("R5 divergence");
                        }
                    }
                    ++compared;
                    if(d.pc==(real?0x464:0x40c)) sync=false;
                }
                if(!proof.jumped && d.pc==0x1ee){
                    check(d.level==1 && d.ir==0x1007 && reg(0)==0x404 && d.irq,"entry");
                    check(writes==ram.size() && d.pointer==0x400+writes && d.residual==0x3fe - writes,"count/address");
                    for(unsigned i=0;i<writes;i++)
                        check(mem[0x400+i]==ram[i] && ram[i]==bus.at(start+i),"RAM mismatch");
                    entry=true;
                }
                if(!proof.jumped && d.pc==0x404){
                    check(entry && d.level==1 && d.ir==(real?0xba00:0x11c8) &&
                          reg(0)==(real?0x412:0x406) && (!real || reg(2)==0x408),"first instruction");
                    first=true;
                }
                if(mode=="adapters" && d.pc>=0x40c &&
                   (d.ir==0x573c || d.ir==0x574c || d.ir==0x57cc || d.ir==0x473c ||
                    d.ir==0x475c || d.ir==0x776c || d.ir==0x474c || d.ir==0x575c || d.ir==0x578c || d.ir==0x57bc || d.ir==0x470c ||
                    d.ir==0x570c || d.ir==0x571c || d.ir==0x77dc)){
                    check(reg(7)==expected_reads.at(stage),"adapter read "+to_string(stage)+" got "+to_string(reg(7)));
                    ++stage;
                }
                if(d.pc==stop_pc && !real) loop=d.ir==0xa803 && reg(0)==stop_pc;
            }
            if(finished && short_ccw){
                check(!entry && writes==13 && d.pointer==0x40d && d.residual==0x3f1,"short transfer");
                cerr<<"13-byte CCW, module length 14, ROS returned 01"<<endl;
                return;
            }
            if(finished && !extended && (real || loop)){
                check(!truncated && response==reply.size() && (!capture || (compared && !sync)),"incomplete replay");
                if(mode=="adapters"){
                    check(stage==expected_reads.size(),"missing adapter probes");
                    cerr<<"pre-NCP CA and CSB1 register probes="<<stage<<" absent="<<absent
                        <<" pcf="<<pcf<<" bsc="<<bsc<<" leads="<<modem<<" delayed="<<slow<<" clocks="<<clocks<<endl;
                    return;
                }
                cerr<<mode<<" stalls="<<slow<<" clocks="<<clocks<<" R5="<<compared
                    <<" bytes="<<writes<<" 001EE -> 00404 -> "<<(real?"00412":"00406, loop 0040C")
                    <<" status 0C"<<endl;
                return;
            }
        }
        } catch(...){
            cerr<<dec<<"clock "<<clocks<<" Write "<<ordinal<<" bus "<<pos<<hex<<" cmd "<<unsigned(d.cmd)
                <<" PC "<<d.pc<<" op "<<d.ir<<" flags "<<d.flags<<" pointer "<<d.pointer
                <<" residual "<<d.residual<<" control "<<d.control<<dec<<endl;
            throw;
        }
        cerr<<hex<<"timeout PC "<<d.pc<<" sent "<<sent<<" written "<<writes<<endl;
        throw runtime_error("timeout");
    }
};
int main(int argc,char **argv) try {
    Bench b;
    check(argc==2 || argc==3,"usage: Vipl builtin|smoke|ncp|break|write|write2|write3|load [live]");
    string mode=argv[1];
    if(argc==2 && (mode=="serial20" || mode=="station20" || mode=="realpu" || mode=="reallus" || mode=="realdisplay")) b.run(mode,false,false,false);
    else if(mode=="adapters"){
        for(bool delayed:{false,true}){
            b.run(mode,delayed,false,false,false,true);
            for(unsigned leads:{3,0,1,2,7,4,5,6})
                for(unsigned pcf:{2,4,5})
                    b.run(mode,delayed,false,false,false,false,leads,pcf);
        }
    } else if(mode=="missing-csb"){
        b.run("load",false,false,false,false,true);
        b.run("load",false,false,false);
    } else if(argc==3) b.run(mode,false,false,true);
    else {
        if(mode=="builtin") b.run("short",true,false,false);
        b.run(mode,false,false,false);
        b.run(mode,true,true,false);
        if(mode=="load" || mode=="break" || mode=="write" || mode=="write2" || mode=="write3") b.run(mode,true,false,false,true);
        b.run(mode,true,false,false);
    }
} catch(const exception &e){ cerr<<e.what()<<endl; return 1; }
