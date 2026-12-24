// Continue the same clocks, RAM and ready/valid transfers after the load proof.
void assign_channel(Bytes &bus,bool live,bool activate,bool peer,bool probe){
    string prefix=peer?"build/continuation":activate?"build/activation":"build/assignment";
    auto suffix=read_file(prefix+".bus");
    auto status=read_file(prefix+".reply");
    auto tags=activate?read_file(prefix+".tag"):Bytes{};
    unsigned ticks=0, reports=0, overrides=0;
    unsigned received=0,tagged=0,quiet=0;
    bool wait_tag=false;
    Bytes packet;
    // CA register sequence from the channel supervisor listing and R5.
    const unsigned ports[][3]={
        {0x6fb8,0x55,0x101},{0x7006,0x5c,8},{0x7016,0x5a,0x3100},
        {0x7090,0x50,0x5850},{0x7098,0x55,0x2000},{0x74ce,0x54,0x400},{0x74d4,0x57,0x18},
        {0x6fb8,0x55,0x2161},{0x7006,0x5c,0x220},{0x7106,0x50,0x5854},
        {0x710c,0x52,0x38},{0x74ce,0x54,0x4400},{0x74d4,0x57,0x1a},
        {0x6fb8,0x55,0x2101},{0x7006,0x5c,8},{0x7016,0x5a,0x3200},
        {0x743c,0x51,0x4c48},{0x7444,0x55,0x1000},{0x74ce,0x54,0x400},{0x74d4,0x57,0x18}};
    unsigned io=0,scanner=0,links=0,peer_reads=0;
    bus.insert(bus.end(),suffix.begin(),suffix.end());
    unsigned pos=83766,phase=0,count=0,dma=0;
    bool issued=false;
    for(unsigned t=0;t<2000000;t++,clocks++){
        d.line23_dsr=d.line23_dcd && d.line23_dtr;
        d.line20_dsr=d.line20_dcd && d.line20_dtr;
        quiet=(!d.req && !d.io_req && !d.retire && !d.irq)?quiet+1:0;
        // External interval ticks, compress idle time only.
        d.timer_tick=wait_tag && quiet==64;
        if(d.timer_tick && phase==46) ++ticks;
        if(d.timer_tick && probe) cerr<<dec<<clocks<<" interval tick phase "<<phase<<endl;
        if(d.timer_tick) quiet=0;
        // Allow dispatch to finish during host turnaround after Attention.
        // Do not advance the interval timer while waiting for the host.
        if(probe && pos==84450 && tagged==10){
            check(received==785 && phase==57 && !issued && !wait_tag && packet.empty() &&
                  !d.irq && !d.response_valid && d.incwar==0x5854 && d.residual==60 &&
                  d.control==0x2000 && overrides==1,"capture end");
            cerr<<dec<<clocks<<" verified final Attention at "<<pos<<endl;
            return;
        }
        bool defer=pos<bus.size() && activate && (bus.at(pos)==0x32 || bus.at(pos)==0x52 || (phase>=6 && bus.at(pos)==0x51)) && quiet<16;
        if(pos<bus.size() && !issued && !wait_tag && !defer && d.cmd_ready){
            unsigned cmd=bus.at(pos);
            // The next 51 belongs to a later operator action in R5.
            if(live && phase && !(activate && pos==84223)){
                for(unsigned i=0;i<8;i++){
                    int b=cin.get();
                    check(b!=EOF && ((i>0 && i<4) || b==bus.at(pos+i)),"assignment live header");
                }
            }
            if(phase==4) check(io==20 && dma==24 && d.incwar==0x5854 &&
                              d.residual==56 && d.control==0x3000,"assignment state");
            if(activate && pos==83961){
                check(cmd==2 && tagged==2 && received==156,"activation prefix");
                cerr<<dec<<clocks<<" verified activation prefix "<<pos<<endl;
            }
            if(activate && pos==83969){
                check(cmd==0x51 && bus.at(pos+6)==0 && bus.at(pos+7)==1 &&
                      received==201 && tagged==2 && !d.irq && !d.response_valid &&
                      !d.residual && d.control==0x2000 && d.incwar==0x585c,
                      "fourth Read release");
                cerr<<dec<<clocks<<" verified fourth Read, next 51 at "<<pos<<endl;
            }
            if(activate && pos==84162){
                check(cmd==0x31 && tagged==5 && received==510 && !d.residual && d.control==0x2000 && d.incwar==0x5868,"activation streams");
                cerr<<dec<<clocks<<" activation boundary "<<pos<<endl;
            }
            if(activate && pos==84223){
                check((live || (cmd==0x51 && !bus.at(pos+6) && bus.at(pos+7)==1)) &&
                      tagged==6 && received==559 &&
                      links==2 && scanner==8 && !d.irq && !d.response_valid &&
                      !d.residual && d.control==0x2000 && d.incwar==0x586c,"tenth Read release");
                cerr<<dec<<clocks<<" verified tenth Read"<<(live?" released at ":" next 51 at ")<<pos<<endl;
                if(!peer) return;
                check(!d.line20_dtr,"Disable before peer");
                d.line20_dcd=1;
                d.line23_dcd=probe;
            }
            if(peer && pos==84281){
                check(cmd==0x31 && phase==43 && tagged==7 && received==608 &&
                      peer_reads==4 && d.line20_dtr && !d.irq && !d.response_valid &&
                      !d.residual && d.control==0x2000 && d.incwar==0x5870,"peer release");
                cerr<<dec<<clocks<<" verified Read 11, next 31 at "<<pos<<endl;
                if(!probe) return;
                // Fault scenario. R5 has no scanner trace to establish why
                // Set Mode service was missing. Keep timer and CA running.
                check(!d.line23_dtr,"line 23 still enabled");
                d.scanner_run=0;
            }
            if(probe && pos==84408){
                check(cmd==0x31 && tagged==9 && received==782 && d.incwar==0x5878 && !d.control && !d.residual,"continuation boundary");
            }
            if(!activate && phase==4){
                check(cmd==2 && pos==83820,"expected Read");
                cerr<<dec<<clocks<<" next 02"<<endl;
                return;
            }
            d.cmd_valid=1; d.cmd=cmd; d.count=bus[pos+6]*256+bus[pos+7]; pos+=8;
            count=0;
            if(cmd==9 && live){
                for(unsigned i=0;i<d.count;i++){
                    int b=cin.get();
                    auto &v=bus.at(pos+i);
                    // VTAM inserts MM/DD/YY.DDDHH.MM.SS in EBCDIC.
                    if(pos==83906 && i>=19 && v>=0xf0 && v<=0xf9){
                        check(b>=0xf0 && b<=0xf9,"VTAM timestamp digit");
                        v=b;
                    }
                    check(b==v,"assignment live data");
                }
            }
            cerr<<dec<<clocks<<" accept "<<hex<<cmd<<" L"<<int(d.level)<<" PC "<<d.pc<<endl;
        }
        if(d.cmd==9 && issued && count<d.count && (!slow || t%5==1)){
            d.data_valid=1; d.data=bus.at(pos);
        }
        d.response_ready=!slow || t%7==1;
        d.eval();
        bool command=d.cmd_valid && d.cmd_ready;
        bool sent=d.data_ready && d.data_valid;
        bool reply=d.response_valid && d.response_ready;
        array<unsigned,4> req{d.addr,d.be,d.wd,d.steal};
        if(pending) check(d.req && req==held,"assignment stall");
        else if(d.req){held=req;pending=true;delay=slow?rng()%6:0;}
        d.ack=d.req && !delay;
        if(delay) --delay;
        if(d.ack){
            pending=false;
            unsigned a=d.addr;
            d.rd=mem.at(a)*256+mem.at(a+1);
            if(d.steal && phase<4){
                check(phase==1,"unexpected assignment DMA");
                if(dma<2) check(!d.be && a==0x5850+dma*2 && d.rd==(dma?0x3792:0x9139),"assignment CW");
                else {
                    unsigned i=dma-2;
                    check(i<22 && a==0x13792+(i&~1u) && d.pointer==0x13792+i &&
                          d.be==(2>>(i&1)) && d.residual==78-i &&
                          ((i&1)?(d.wd&255):(d.wd>>8))==bus.at(83782+i),"assignment DMA");
                }
                ++dma;
            }
            if(d.level==4 && d.pc==0x7508 && d.be==3 && (phase==24 || phase==30)){
                check(!d.rd && ((links==0 && a==0x13bda && d.wd==0x4e3d) ||
                                (links==1 && a==0x13c92 && d.wd==0x4e54)),"L4 successor link");
                ++links;
            }
            if(probe && d.be && a==0x5882 && d.pc==0x4250){
                check(d.level==3 && d.be==3 && reports<2 &&
                      phase==(reports?46:24) && d.wd==(reports?0x6e8:0x6f4) &&
                      mem.at(0x58ae)==(d.wd&255),"line 23 saved abort status");
                ++reports;
            }
            if(probe && ((a==0x58ae || a==0x58b4 || a==0x5882) || (a>=0x4c48 && a<0x4c60 && (d.be || d.steal)) ||
                         (d.be && ((a>=0x13b78 && a<0x13b90) || a==0x13bda || a==0x13c92)) ||
                         ((a==0x4ba0 || a==0x4ba2 || a==0x13842) && (d.be || d.pc==0x7372))))
                cerr<<dec<<clocks<<" phase "<<phase<<" L"<<int(d.level)<<hex<<" PC "<<d.pc
                    <<(d.steal?" DMA ":d.be?" store ":" read ")<<a<<" old "<<d.rd<<" lanes "<<int(d.be)
                    <<" wd "<<d.wd<<endl;
            if(d.be&2) mem.at(a)=d.wd>>8;
            if(d.be&1) mem.at(a+1)=d.wd;
        }
        if(d.io_req && !d.io_write && (phase==24 || phase==30) &&
           (d.pc==0x80 || d.pc==0x96c8)){
            unsigned line=phase==24?0x846:0x840;
            unsigned expected[]={line,0x20e,line,0xe};
            bool l2=scanner%2==0;
            check(scanner/4==(phase==24?0:1) && d.level==(l2?2:3) &&
                  d.port_no==(l2?0x40:0x45) && d.io_in==expected[scanner%4],"scanner service");
            ++scanner;
        }
        if(probe && phase==46) check(d.level!=2 && !d.line23_dtr,"unexpected scanner completion");
        if(probe && phase==50 && d.io_req && !d.io_write && d.pc==0x6fb8){
            check(d.port_no==0x55 && d.io_in==0x161 && d.pointer==0x13ae3 &&
                  d.residual==57 && d.incwar==0x5878 && !d.control,"short override stop");
            ++overrides;
        }
        if(peer && phase==41 && d.io_req && !d.io_write && d.level==2 &&
           (d.port_no==0x40 || d.port_no==0x44)){
            unsigned expected[]={0x840,0x4020,0x840,0x4a20};
            check(peer_reads<4 && d.port_no==(peer_reads%2?0x44:0x40) &&
                  d.io_in==expected[peer_reads] && d.line20_dtr && d.line20_dsr,"peer L2");
            ++peer_reads;
        }
        if(d.io_req && phase<4 && d.port_no>=0x50 && d.port_no<=0x5c && d.pc!=0x6fb6){
            check(io<20 && d.level==3 && d.pc==ports[io][0] && d.port_no==ports[io][1] &&
                  (d.io_write?d.io_out:d.io_in)==ports[io][2],"CA service sequence");
            if(d.pc==0x7090) check(reg(5)==0x5850,"INCWAR register");
            ++io;
        }
        if(d.io_req) cerr<<dec<<clocks<<" L"<<int(d.level)<<hex<<" "<<d.pc<<(d.io_write?" OUT ":" IN ")
                         <<int(d.port_no)<<" "<<(d.io_write?d.io_out:d.io_in)<<endl;
        bool tag=d.response_tag,payload=d.response_data;
        if(d.response_valid){
            unsigned expected=tag?tags.at(tagged):status.at(received);
            if(d.response!=expected)
                cerr<<"response "<<dec<<received<<" actual "<<hex<<int(d.response)<<" expected "<<expected<<dec<<" bus "<<pos<<" phase "<<phase<<endl;
            check(d.response==expected && !d.irq,"assignment status or data");
        }
        if(reply){
            if(!payload && !tag && phase>=20 && phase<=37 && d.cmd==2){
                unsigned size=phase==25?71:phase==31?81:phase==26 || phase==32?48:44;
                bool chained=phase==25 || phase==31;
                check(packet.size()==size && !d.residual && d.control==(chained?0x3000:0x2000) &&
                      d.response==(chained?12:13),"Read chain release");
            }
            if(probe && !payload && !tag && (phase==47 || phase==48 || phase==53)){
                check(reports==2 && ticks==56 && packet.size()==(phase==47?71:phase==48?48:44) &&
                      d.response==(phase==47?12:13) && !d.residual &&
                      d.control==(phase==47?0x3000:phase==48?0x2000:0),"retry Read release");
            }
            if(peer && phase==42 && !payload)
                check(!tag && packet.size()==44 && d.response==13 &&
                      mem.at(0x4c4c)==0x40 && mem.at(0x4c4d)==0x41 &&
                      mem.at(0x4c4e)==0x3a && mem.at(0x4c4f)==0x16,"peer terminal CW");
            if(phase==15 && !payload)
                check(!tag && packet.size()==44 && d.response==0x0d &&
                      mem.at(0x4c4c)==0x40 && mem.at(0x4c4d)==0x41 &&
                      mem.at(0x4c4e)==0x38 && mem.at(0x4c4f)==0x4a,
                      "fourth Read terminal CW and status");
            if(tag) ++tagged; else ++received;
            if(payload) packet.push_back(d.response);
            else {
                cerr<<dec<<clocks<<" status "<<hex<<int(d.response)<<" incwar "<<d.incwar<<" control "<<d.control
                    <<" residual "<<d.residual<<dec<<" bytes "<<packet.size()<<endl;
                if(live){
                    if(activate){
                        cout.put(char(tag)).put(char(packet.size()));
                        for(auto b:packet) cout.put(b);
                    }
                    cout.put(d.response).flush();
                }
                packet.clear();
            }
        }
        edge();
        if(command){issued=true;d.cmd_valid=0;}
        if(sent){++count; ++pos; d.data_valid=0;}
        if(reply && !payload){
            if(tag) wait_tag=false;
            else {wait_tag=phase>4 && d.cmd==3; ++phase; issued=false;}
        }
        if(d.fault || d.error || d.hard_stop) throw runtime_error("assignment fault");
        if(d.retire && d.pc==0x74d8 && phase<=3){
            check(d.carry && !d.zero && reg(4)==0x4bc0 && reg(6)==0x5a8,"L3 EXIT state");
            if(phase==1) check(reg(1)==0x5850 && reg(2)==0x13784 && reg(3)==0x2000,"31 EXIT");
        }
        if(d.retire && (d.ir==0xb840 || (probe && d.pc>=0x7426 && d.pc<=0x7436))){
            cerr<<dec<<clocks<<" retire "<<hex<<d.pc<<" "<<d.ir<<" L"<<int(d.level);
            for(unsigned i=0;i<8;i++) cerr<<" "<<reg(i);
            cerr<<" "<<int(d.carry)<<int(d.zero)<<endl;
        }
    }
    throw runtime_error("assignment timeout");
}
