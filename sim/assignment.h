// Continue the same clocks, RAM and ready/valid transfers after the load proof.
void assign_channel(Bytes &bus,bool live,bool activate,bool peer,bool probe,bool connected,bool late,bool select23,bool write23,bool noop23,bool select52,bool read02,bool act31,bool act09,bool act03,bool act32,bool act02,bool idle,bool pu,bool external,bool link,bool station_act,bool lus,bool display,bool enter,bool cluster,bool tso,bool poll,bool terminal23,bool tso23,bool retry23,unsigned ackMs){
    string prefix=peer?"build/continuation":activate?"build/activation":"build/assignment";
    auto suffix=read_file(prefix+".bus");
    auto status=read_file(prefix+".reply");
    auto tags=activate?read_file(prefix+".tag"):Bytes{};
    if(connected){
        // Corrected R5 terminates Read 12 like Read 11, with the next
        // buffer address and sequence. No chained host input follows.
        check(status.size()>=612,"short continuation reply");
        Bytes terminal(status.begin()+563,status.begin()+608);
        terminal.at(26)=0x72;
        terminal.at(35)=7;
        status.resize(612);
        status.insert(status.end(),terminal.begin(),terminal.end());
        check(bus.size()==83774 && suffix.size()>=84339-bus.size(),"short connected input");
        suffix.resize(84339-bus.size());
        if(select23){
            // VARY INACT in rtl-d7uky1_l. Ignore the unset address bytes.
            suffix.insert(suffix.end(),{0x51,0,0,0,0x60,0,0,1});
            status.push_back(0x0c);
            if(write23){
                // Stock early-peer PU request, sequence 6 becomes 8 after the two retries.
                auto frame=pu ? Bytes{9,0,0,0,0x60,0x40,0,18,0x1e,0,0x80,0,8,0,0,8,
                                      0,8,0x0b,0x80,0,1,2,1,0x80,6} : read_file("build/inact23.bus");
                check(frame.size()==26 && frame[0]==9 && frame[4]==0x60 &&
                      frame[5]==0x40 && !frame[6] && frame[7]==18,"INACT 09 frame");
                suffix.insert(suffix.end(),frame.begin(),frame.end());
                status.push_back(0x0c);
                if(noop23){
                    auto header=read_file("build/noop23.bus");
                    check(header.size()==8 && header[0]==3 && !header[4] &&
                          header[5]==0x40 && !header[6] && header[7]==1,"INACT 03 frame");
                    suffix.insert(suffix.end(),header.begin(),header.end());
                    status.push_back(0x0c);
                    if(select52){
                        auto next=read_file("build/select52.bus");
                        check(next.size()==8 && next[0]==0x52 && next[4]==0x60 &&
                              !next[5] && !next[6] && next[7]==1,"INACT 52 frame");
                        suffix.insert(suffix.end(),next.begin(),next.end());
                        status.push_back(0x0c);
                    }
                }
            }
        }
    }
    if(pu){
        suffix.insert(suffix.end(),{3,0,0,0,0,0x40,0,1,0x52,0,0,0,0x60,0,0,1,2,0,0,0,0x60,0x40,15,0xb0});
        Bytes report(status.begin()+612,status.begin()+657);
        report[26]=0xce;
        report[35]=8;
        report[43]=1;
        status.insert(status.end(),{12,12});
        status.insert(status.end(),report.begin(),report.end());
        tags.resize(8);
        tags.push_back(128);
        tags.push_back(128);
    }
    if(link){
        // Station contact report from the early-peer R5 run. Connected
        // NCP allocated 1408E and advanced the report sequence to 3.
        suffix.insert(suffix.end(),{0x32,0,0,0,0x60,0,0,1,2,0,0,0,0x60,0x40,15,0xb0});
        Bytes contact(status.begin()+612,status.begin()+636);
        contact.insert(contact.end(),{0x4d,0x40,0x8e,0x10,0x1c,0,8,0,0x80,0,0,3,
                                     0,9,0x0b,0,0,1,2,0x80,0x80,6,1,13});
        status.push_back(12);
        status.insert(status.end(),contact.begin(),contact.end());
    }
    if(station_act){
        // ACTPU PIU and terminal response, stock timeline 21:57:47 UTC.
        suffix.insert(suffix.end(),{
            0x31,0,0,0,0x60,0,0,1, 9,0,0,0,0x60,0x40,0,22,
            0x1f,0,0x80,6,8,0,0,1,0,12,0x6b,0x80,0,0x11,1,1,5,0,0,0,0,1,
            3,0,0,0,0,0x40,0,1, 0x52,0,0,0,0x60,0,0,1, 2,0,0,0,0x60,0x40,15,0xb0});
        Bytes report(status.begin()+612,status.begin()+636);
        report.insert(report.end(),{0x85,0x40,0xea,0x10,0x1f,0,8,0,0x80,6,0,1,0,23,
                                    0xeb,0x80,0,0x11,0x11});
        report.insert(report.end(),8,0x40);
        report.insert(report.end(),{0,0,7,1,0,0,0,0,0,0,13});
        status.insert(status.end(),4,12);
        status.insert(status.end(),report.begin(),report.end());
        tags.push_back(128);
    }
    if(lus){
        for(unsigned i=0;i<(display?1u:2u);i++){
            suffix.insert(suffix.end(),{static_cast<unsigned char>(i?49:81),0,0,0,96,0,0,1,
                9,0,0,0,96,64,0,16,31,0,128,static_cast<unsigned char>(8+i),8,0,0,1,0,6,107,128,0,13,1,1,
                3,0,0,0,0,64,0,1,static_cast<unsigned char>(i?82:50),0,0,0,96,0,0,1,2,0,0,0,96,64,15,176});
            Bytes report(status.begin()+612,status.begin()+636);
            report.insert(report.end(),{149,65,static_cast<unsigned char>(i?0xa2:0x46),16,31,0,8,0,128,static_cast<unsigned char>(8+i),0,1,0,27,
                                        235,128,0,13,1,1,0,133,0,0,0,12,14,1,0,1,0,0,0});
            if(display) report.at(51)=3; // ACTLU RU byte 10, display powered
            report.insert(report.end(),8,64);
            report.push_back(13);
            status.insert(status.end(),4,12);
            status.insert(status.end(),report.begin(),report.end());
            tags.push_back(128);
        }
    }
    if(enter || cluster){
        string path=tso?"build/tso20":enter?"build/enter":"build/bsc23";
        auto commands=read_file(path+".bus"), replies=read_file(path+".reply");
        check(tso ? commands.size()==814 && replies.size()==865 : commands.size()==(enter?140:161) && replies.size()==(enter?95:108),"station vectors");
        suffix.insert(suffix.end(),commands.begin(),commands.end());
        status.insert(status.end(),replies.begin(),replies.end());
        if(terminal23){
            string prefix=tso23?"build/tso23":"build/key23";
            auto more=read_file(prefix+".bus"), resp=read_file(prefix+".reply");
            check(more.size()==(tso23?962:114) && resp.size()==(tso23?860:108),"023 vectors");
            suffix.insert(suffix.end(),more.begin(),more.end());
            if(retry23){
                // Discarding the bad input consumes one extra 92-byte buffer.
                check(resp.at(26)==0x41 && resp.at(27)==0xfe,"Enter buffer");
                resp[26]=0x42;
                resp[27]=0x5a;
            }
            status.insert(status.end(),resp.begin(),resp.end());
            tags.insert(tags.end(),tso23?11:2,128);
        }
        if(enter) tags.insert(tags.end(),tso?12:2,128);
    }
    if(read02){
        auto frame=read_file("build/read02.bus");
        check(frame.size()==8 && frame[0]==2 && frame[4]==0x60 && frame[5]==0x40 &&
              frame[6]==15 && frame[7]==0xb0,"INACT Read frame");
        suffix.insert(suffix.end(),frame.begin(),frame.end());
        // Terminal report like Read 12, next buffer, sequence and link state.
        Bytes report(status.begin()+612,status.begin()+657);
        report[26]=0xce;
        report[35]=8;
        report[43]=0x0b;
        status.insert(status.end(),report.begin(),report.end());
    }
    if(act31){
        auto frame=read_file("build/act31.bus");
        check(frame.size()==8 && frame[0]==0x31 && frame[4]==0x60 && !frame[5] &&
              !frame[6] && frame[7]==1,"ACT 31 frame");
        suffix.insert(suffix.end(),frame.begin(),frame.end());
        status.push_back(0x0c);
    }
    if(act09){
        auto frame=read_file("build/act09.bus");
        check(frame.size()==26 && frame[0]==9 && frame[4]==0x60 && frame[5]==0x40 &&
              !frame[6] && frame[7]==18,"ACT 09 frame");
        suffix.insert(suffix.end(),frame.begin(),frame.end());
        status.push_back(0x0c);
    }
    if(act03){
        auto frame=read_file("build/act03.bus");
        check(frame.size()==8 && frame[0]==3 && !frame[4] && frame[5]==0x40 &&
              !frame[6] && frame[7]==1,"ACT 03 frame");
        suffix.insert(suffix.end(),frame.begin(),frame.end());
        status.push_back(0x0c);
    }
    if(act32){
        auto frame=read_file("build/act32.bus");
        check(frame==Bytes{0x32,0,0,0,0x60,0,0,1},"ACT 32 frame");
        suffix.insert(suffix.end(),frame.begin(),frame.end());
        status.push_back(0x0c);
    }
    if(act02){
        auto frame=read_file("build/act02.bus");
        check(frame.size()==8 && frame[0]==2 && frame[4]==0x60 && frame[5]==0x40 &&
              frame[6]==15 && frame[7]==0xb0,"ACT Read frame");
        suffix.insert(suffix.end(),frame.begin(),frame.end());
        // Connected terminal report with ACT buffer 13CF6 and sequence 9.
        Bytes report(status.begin()+612,status.begin()+657);
        report[25]=0x3c;
        report[26]=0xf6;
        report[35]=9;
        status.insert(status.end(),report.begin(),report.end());
    }
    bool act_ready=false;
    unsigned act_reads=0, act_selects=0, act_attention=0;
    bool act_released=false;
    unsigned act_io=0, act_dma=0, act_write_io=0;
    bool inactive=false;
    unsigned read_dma=0, read_io=0;
    unsigned reads23=0;
    const unsigned service_reads=4;
    unsigned ready20=0,ready23=0;
    bool connected20=false,connected23=false;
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
    unsigned disables=0;
    unsigned io=0,scanner=0,links=0,peer_reads=0;
    bus.insert(bus.end(),suffix.begin(),suffix.end());
    unsigned pos=83766,phase=0,count=0,dma=0;
    bool issued=false, read12=false;
    unsigned disable_io=0, attention_io=0;
    bool noop_released=false, attention_released=false;
    unsigned select52_io=0, act32_io=0;
    unsigned selection_io=0, write_io=0, write_dma=0;
    auto check_attention=[&](unsigned &n,bool ready,unsigned flags){
        if(d.io_req && d.level==3 && (n || d.pc==0x760e)){
            const unsigned service[][4]={
                {0x760e,0x57,0x88,1},{0x997a,0x7e,0x5b20,1},{0x99b2,0x7f,0x5b20,1},
                {0x9a12,0x77,0x40,1},{0x100,0x7f,0,0},{0x104,0x77,8,0},
                {0x6fb6,0x57,8,1},{0x6fb8,0x55,flags,0},{0x6fec,0x55,0x200,1},
                {0x74d4,0x57,0x18,1}};
            check(ready && n<10,"Attention order");
            auto &e=service[n++];
            check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                  (d.io_write?d.io_out:d.io_in)==e[2],"Attention service");
        }
    };
    constexpr unsigned period=2500000; // 100 ms at 25 MHz
    unsigned frames23=0, bit23=0, rx23=40;
    Bytes rec, screen23;
    unsigned byte23=0, turn23=0;
    unsigned latency23=0, next23=0, key23=0;
    bool badCheckSent=false, nakSent=false, heldAck=false;
    unsigned ctsWait=0;
    Bytes turns23;
    if(tso23) turns23=read_file("build/tso23.turns");
    else if(terminal23) screen23=read_file("build/key23.tx");
    bool sending23=false;
    const Bytes initial{170,50,50,55,255}, general{170,50,50,64,64,127,127,45,255};
    Bytes eot{50,50,55,255,255};
    SerialPeer station;
    station.display=display;
    if(tso) station.load_turns();
    unsigned txclock=0, last_release=0;
    unsigned elapsed=0, acknowledgements=0;
    for(unsigned t=0;t<2000000+(tso?100*period:tso23?55*period:poll?42*period:station_act?22*period:pu?4*period:0)+(idle?3*period:0);t++,clocks++){
        // A modem drops both leads on Disable. Delay DSR in CLOCKS,
        // never in a number of spurious PCF 2 interrupts.
        ready20=d.line20_dtr ? ready20+1 : 0;
        ready23=d.line23_dtr ? ready23+1 : 0;
        d.line20_dcd=connected20 && d.line20_dtr;
        d.line23_dcd=connected23 && d.line23_dtr;
        d.line20_dsr=d.line20_dcd && (!late || ready20>1024);
        d.line23_dsr=d.line23_dcd && (!late || ready23>1024);
        quiet=(!d.req && !d.io_req && !d.retire && !d.irq)?quiet+1:0;
        // External interval ticks, compress idle time only.
        d.timer_tick=wait_tag && quiet==64;
        if(d.timer_tick && phase==46) ++ticks;
        if(d.timer_tick && probe) cerr<<dec<<clocks<<" interval tick phase "<<phase<<endl;
        if(d.timer_tick) quiet=0;
        // Allow dispatch to finish during host turnaround after Attention.
        // Do not advance the interval timer while waiting for the host.
        if(connected && phase==48 && !read12){
            check(pos==84339 && received==657 && tagged==8 && reads23==service_reads &&
                  d.line20_dtr && d.line23_dtr && !d.irq && !d.response_valid &&
                  !d.residual && d.control==0x2000 && d.incwar==0x5874,"connected release");
            cerr<<dec<<clocks<<" verified connected Read 12 late DSR="<<late<<endl;
            read12=true;
            if(!select23 && !idle) return;
        }
        if(idle && read12){
            check(d.scanner_run && !d.response_valid && !issued && !d.cmd_valid &&
                  pos==84339 && !d.data_valid,"unexpected idle channel activity");
            d.timer_tick=++elapsed%period==0;
            if(d.io_req && d.io_write && d.port_no==0x77 && d.io_out==0x40){
                check(d.level==3 && d.pc==0x9a12,"idle interval service");
                ++acknowledgements;
            }
            if(elapsed==2*period+100000){
                cerr<<dec<<"idle clocks "<<elapsed<<" timer acknowledgements "<<acknowledgements<<endl;
                check(acknowledgements==2,"idle timer count");
                return;
            }
        }
        if(select23 && phase==49 && !issued){
            check(read12 && selection_io==10 && pos==84347 && received==658 && tagged==8 &&
                  !issued && !wait_tag && !d.irq && !d.response_valid && !d.residual &&
                  d.control==0x2000 && d.incwar==0x5874 && d.scanner_run &&
                  d.line20_dsr && d.line23_dsr,"INACT selection release");
            cerr<<dec<<clocks<<(pu?" verified PU 51 release late DSR=":" verified INACT 51 release late DSR=")<<late<<endl;
            if(!write23) return;
        }
        if(write23 && phase==50 && !issued){
            check(write_dma==20 && write_io==9 && pos==84373 && count==18 &&
                  received==659 && tagged==8 && !issued && !wait_tag && packet.empty() &&
                  !d.irq && !d.response_valid && !d.control && d.incwar==0x5878 &&
                  d.pointer==0x13ae0 && d.residual==60 && d.scanner_run &&
                  d.line20_dsr && d.line23_dsr,"INACT 09 release");
            cerr<<dec<<clocks<<(pu?" verified PU 09 release late DSR=":" verified INACT 09 release late DSR=")<<late<<endl;
            if(!noop23 && !pu) return;
        }
        if(noop23 && !attention_released && phase==51 && (!noop_released || !wait_tag)){
            check(pos==84381 && !count && received==660 && !issued && packet.empty() &&
                  !d.irq && !d.response_valid && !d.control && d.incwar==0x5878 &&
                  d.pointer==0x13ae0 && d.residual==60 && d.scanner_run &&
                  d.line20_dsr,"INACT 03 channel state");
            if(!noop_released){
                check(wait_tag && tagged==8 && d.line23_dsr,"INACT 03 release");
                cerr<<dec<<clocks<<" verified INACT 03 release"<<endl;
                noop_released=true;
            }else{
                check(tagged==9 && disables==3 && disable_io==3 && attention_io==10 &&
                      !d.line23_dtr && !d.line23_dsr,"INACT Attention release");
                cerr<<dec<<clocks<<" verified INACT Attention release late DSR="<<late<<endl;
                if(!select52) return;
                attention_released=true;
            }
        }
        if(select52 && phase==52 && !issued){
            check(pos==84389 && received==661 && tagged==9 && !count && !issued &&
                  !wait_tag && packet.empty() && !d.irq && !d.response_valid &&
                  d.incwar==0x5878 && d.pointer==0x13ae0 && d.residual==60 &&
                  select52_io==12 && d.control==0x1000 && d.scanner_run && d.line20_dsr &&
                  !d.line23_dtr && !d.line23_dsr,"INACT 52 release");
            cerr<<dec<<clocks<<" verified INACT 52 release late DSR="<<late<<endl;
            if(!read02) return;
        }
        if(read02 && phase==53 && !inactive){
            check(pos==84397 && received==706 && tagged==9 && !count && !issued &&
                  !wait_tag && packet.empty() && !d.irq && !d.response_valid &&
                  d.incwar==0x5878 && d.pointer==0x13ade && !d.residual && !d.control &&
                  read_dma==48 && read_io==8 && d.scanner_run && d.line20_dsr &&
                  !d.line23_dtr && !d.line23_dsr,"INACT Read release");
            cerr<<dec<<clocks<<" verified INACT Read release late DSR="<<late<<endl;
            if(!act31) return;
            inactive=true;
        }
        if(act31 && phase==54 && !issued){
            check(inactive && act_io==10 && pos==84405 && received==707 && tagged==9 &&
                  !count && !issued && !wait_tag && packet.empty() && !d.irq &&
                  !d.response_valid && d.incwar==0x5850 && d.control==0x2000 &&
                  d.pointer==0x13ade && !d.residual && d.scanner_run &&
                  d.line20_dtr && d.line20_dsr && !d.line23_dtr && !d.line23_dsr,
                  "ACT 31 release");
            cerr<<dec<<clocks<<" verified ACT 31 release late DSR="<<late<<endl;
            if(!act09) return;
        }
        if(act09 && phase==55 && !issued){
            check(act_dma==20 && act_write_io==12 && pos==84431 && count==18 &&
                  received==708 && tagged==9 && !issued && !wait_tag && packet.empty() &&
                  !d.irq && !d.response_valid && d.control==0x2000 && d.incwar==0x5854 &&
                  d.pointer==0x13d08 && d.residual==60 && d.scanner_run &&
                  d.line20_dtr && d.line20_dsr && !d.line23_dtr && !d.line23_dsr &&
                  equal(bus.begin()+84413,bus.begin()+84431,mem.begin()+0x13cf6),
                  "ACT 09 release");
            cerr<<dec<<clocks<<" verified ACT 09 release late DSR="<<late<<endl;
            if(!act03) return;
        }
        if(act03 && phase==56 && !act_ready && (!act_released || !wait_tag)){
            check(pos==84439 && !count && received==709 && !issued && packet.empty() &&
                  !d.irq && !d.response_valid && d.control==0x2000 && d.incwar==0x5854 &&
                  d.pointer==0x13d08 && d.residual==60 && d.scanner_run &&
                  d.line20_dtr && d.line20_dsr,"ACT 03 channel state");
            if(!act_released){
                check(wait_tag && tagged==9 && !d.line23_dtr && !d.line23_dsr,"ACT 03 release");
                cerr<<dec<<clocks<<" verified ACT 03 release"<<endl;
                act_released=true;
            }else{
                check(tagged==10 && act_attention==10 && act_selects==5 &&
                      act_reads==service_reads && d.line23_dtr && d.line23_dsr,"ACT Attention release");
                cerr<<dec<<clocks<<" verified ACT Attention release late DSR="<<late<<endl;
                if(!act32) return;
                act_ready=true;
            }
        }
        if(act32 && phase==57 && !issued){
            check(act_ready && act32_io==12 && pos==84447 && !count && received==710 &&
                  tagged==10 && !issued && !wait_tag && packet.empty() && !d.irq &&
                  !d.response_valid && d.control==0x3000 && d.incwar==0x5854 &&
                  d.pointer==0x13d08 && d.residual==60 && d.scanner_run &&
                  d.line20_dtr && d.line20_dsr && d.line23_dtr && d.line23_dsr,"ACT 32 release");
            cerr<<dec<<clocks<<" verified ACT 32 release late DSR="<<late<<endl;
            if(!act02) return;
            read_dma=read_io=0;
        }
        if(act02 && phase==58){
            check(pos==84455 && received==755 && tagged==10 && !count && !issued &&
                  !wait_tag && packet.empty() && !d.irq && !d.response_valid &&
                  d.incwar==0x5854 && d.pointer==0x13d06 && !d.residual && d.control==0x2000 &&
                  read_dma==48 && read_io==8 && d.scanner_run && d.line20_dtr &&
                  d.line20_dsr && d.line23_dtr && d.line23_dsr,"ACT Read release");
            cerr<<dec<<clocks<<" verified ACT Read release late DSR="<<late<<endl;
            return;
        }
        if(tso && phase==127){
            check(pos==bus.size() && received==status.size() && tagged==tags.size() &&
                  !issued && !wait_tag && packet.empty() && !d.irq && !d.response_valid &&
                  d.control==0x2000 && !d.residual && d.incwar==0x5860 &&
                  d.scanner_run && station.turn==station.script.size(),"TSO release");
            cerr<<dec<<clocks<<" TSO release "<<pos<<" received "<<received<<" tags "<<tagged<<endl;
            return;
        }
        if(!tso && enter && phase==75){
            check(pos==84671 && received==986 && tagged==14 && !issued && !wait_tag &&
                  !d.irq && !d.response_valid && packet.empty() && d.control==0x2000 &&
                  !d.residual && d.incwar==0x5860 && d.scanner_run && station.screen,
                  "terminal response release");
            cerr<<dec<<clocks<<" terminal release "<<pos<<" received "<<received<<" tagged "<<tagged<<endl;
            return;
        }
        if(!poll && cluster && phase>=70 && d.io_req && d.io_write && d.port_no==0x45 && d.io_out==0xc8){
            check(d.pc==0x399a && d.level==3 && pos==84748 && received==1069 && tagged==13 &&
                  d.scanner_run && d.line23_dsr,"BSC transmit request");
            edge();
            cerr<<dec<<clocks<<" BSC transmit initial at 0399A offset "<<pos<<endl;
            return;
        }
        if(lus && (phase==65 || (!enter && phase==70)) && !issued && last_release!=phase){
            last_release=phase;
            bool last=phase==70;
            check(pos==(last?84587:84531) && received==(last?961:891) && tagged==(last?13:12) &&
                  !d.irq && !d.response_valid && packet.empty() && d.control==0x2000 && !d.residual &&
                  d.incwar==(last?0x585c:0x5858) && d.scanner_run && station.lu==(last?2:1),
                  "ACTLU Read release");
            cerr<<dec<<clocks<<" verified ACTLU Read "<<pos<<" exchanges "<<station.frames<<endl;
            if(enter){
                station.input_pending=true;
                wait_tag=true;
            }else if(!cluster && (last || display)) return;
        }
        if(station_act && phase==60 && !issued && last_release!=phase){
            last_release=phase;
            check(pos==84475 && received==821 && tagged==11 && !issued && !d.irq &&
                  !d.response_valid && packet.empty() && d.control==0x2000 && !d.residual &&
                  d.incwar==0x5854 && d.scanner_run && station.activated &&
                  station.frames==station.residues,"ACTPU response release");
            cerr<<dec<<clocks<<" verified ACTPU response "<<pos<<" exchanges "<<station.frames<<endl;
            if(!lus) return;
        }
        if(link && phase==55 && !issued && last_release!=phase){
            last_release=phase;
            check(pos==84413 && received==755 && tagged==10 && !issued && !d.irq &&
                  !d.response_valid && packet.empty() && !d.control && !d.residual &&
                  d.scanner_run && station.frames==station.residues && station.frames==(station_act?10:20),"PU contact Read");
            cerr<<dec<<clocks<<" verified PU contact Read "<<pos<<endl;
            if(!station_act) return;
        }
        if(pu && phase>=53){
            if(tagged==10 && !link){
                check(station.frames==20 && station.residues==20,"SDLC polling");
                cerr<<dec<<clocks<<" PU Attention frames "<<station.frames<<" residues "<<station.residues<<endl;
                return;
            }
            if(phase==53 && tagged==9 && !wait_tag){
                check(pos==84397 && received==706 && tagged==9 && !issued && !d.irq &&
                      !d.control && !d.residual && d.scanner_run && d.line20_dsr &&
                      d.line23_dsr && packet.empty(),"PU Read release");
                cerr<<dec<<clocks<<" verified PU Read release"<<endl;
                if(live && !link) return;
                wait_tag=true; // Compress quiescent intervals to the next scanner request.
            }
            if(d.io_req && d.io_write && d.port_no==0x45 && (d.io_out&15)==8 && !(poll && d.io_out==0xc8)){
                check(d.level==3 && d.pc==0x2162 && d.io_out==0xe598 &&
                      d.line20_dtr && d.line20_dsr && d.scanner_run,"PU transmit initial");
                cerr<<dec<<clocks<<" verified PU transmit initial LCD 9 PCF 8"<<endl;
                if(!txclock) txclock=1;
            }
            if(txclock){
                // Start the 100 ms timer 3 ms after modem startup. This leaves
                // room for the extra wire mark on each turnaround.
                d.timer_tick=txclock>75000 && (txclock-75000)%period==0;
                station.step(d,txclock++,external,station_act);
            }
        }
        if(poll && phase>=70){
            // Delay the modem grant on the initial transmission only.
            if(retry23 && !frames23 && d.b_rts && !sending23) ctsWait=3*5208;
            d.line23_cts=d.b_rts && !ctsWait;
            d.line23_bit_tick=clocks%5208==17;
            if(latency23) --latency23;
            d.b_tick=!latency23 && rx23<8*eot.size() && clocks%5208==31;
            if(d.b_tick){
                d.b_rx=(eot.at(rx23/8)>>(rx23%8))&1;
                ++rx23;
            }
            d.eval();
            if(ctsWait){
                check(!d.b_valid && d.b_tx && d.b_rts,"mark while awaiting CTS");
                --ctsWait;
            }
            if(tso23 && phase==148){
                check(heldAck && ackMs!=200,"unexpected selection ACK path");
                check(next23==turns23.size() && pos==85710 && received==1929 && tagged==24 &&
                      !issued && !wait_tag && packet.empty() && d.scanner_run &&
                      !d.irq && !d.response_valid && !d.residual && !d.control &&
                      d.incwar==0x5878,"TSO 023 release");
                cerr<<"TSO 023 released "<<dec<<pos<<endl;
                return;
            }
            if(terminal23 && !tso23 && phase==89){
                check(!retry23 || (badCheckSent && nakSent),"missing BSC retries");
                check(turn23==9 && pos==84862 && received==1177 && tagged==15 &&
                      !issued && !wait_tag && packet.empty() && d.scanner_run &&
                      !d.irq && !d.response_valid && !d.residual && d.control==0x2000 &&
                      d.incwar==0x586c,"BSC terminal release");
                cerr<<"terminal released "<<dec<<pos<<endl;
                return;
            }
            if(d.b_valid && !bit23){
                check(d.b_tx==1,"missing SDF leading mark");
                bit23=1;
                cerr<<"BSC SDF mark"<<endl;
            }else if(d.b_valid){
                byte23|=d.b_tx<<((bit23-1)%8);
                if(bit23++%8==0){
                    rec.push_back(byte23);
                    cerr<<"BSC byte "<<hex<<byte23<<endl;
                    byte23=0;
                }
            }
            if(sending23 && !d.b_rts){
                check(bit23>1 && (bit23-1)%8==0 && rx23==8*eot.size(),"BSC turnaround");
                cerr<<"BSC done "<<dec<<clocks<<endl;
                bit23=0;
                Bytes expected=frames23?general:initial;
                eot=frames23?Bytes{50,50,55,255}:Bytes{};
                if(tso23){
                    // Ignore only differences in the number of idle polls.
                    // Queue input after the prior host Read has released.
                    bool key=rec==general && (frames23==1 || (phase==124 && key23==1) || (phase==141 && key23==2));
                    if(key) ++key23;
                    if(rec!=general || key){
                        auto unpack=[&](){
                            unsigned n=turns23.at(next23++);
                            check(next23+n<=turns23.size(),"short BSC turn");
                            next23+=n;
                            return Bytes(turns23.begin()+next23-n,turns23.begin()+next23);
                        };
                        expected=unpack();
                        eot=unpack();
                        // Hold the first selection ACK until the two pending
                        // reports can be read separately from screen completion.
                        if(expected.at(3)==96 && phase==111){
                            check(!heldAck && eot==Bytes{50,50,16,112,255},"first selection ACK");
                            latency23=ackMs*25000;
                            heldAck=true;
                            cerr<<"BSC selection ACK delay "<<dec<<latency23<<endl;
                        }
                    }
                }else if(terminal23){
                    // Two adjacent idle polls here, one in the R5 capture.
                    switch(turn23++){
                    case 0: break;
                    case 1:
                        eot=read_file("build/key23.rx");
                        if(retry23 && !badCheckSent){
                            eot.at(eot.size()-3)^=1; // First BCC octet on the wire.
                            badCheckSent=true;
                            --turn23;
                        }else if(retry23){
                            // Only an actual NCP NAK permits the intact retry.
                            expected={170,50,50,61,255};
                        }
                        break;
                    case 2: expected={170,50,50,16,97,255}; break;
                    case 3: expected=initial; eot.clear(); break;
                    case 4: if(retry23) ++turn23; break; // One fewer idle poll after retransmission.
                    case 5: break;
                    case 6: expected={170,50,50,96,96,64,64,45,255};
                            eot={50,50,16,112,255}; break;
                    case 7: expected={170};
                            expected.insert(expected.end(),screen23.begin(),screen23.end());
                            if(retry23 && !nakSent){
                                // Simulate the CU rejecting this block. Require
                                // the entire same transmission before ACK1.
                                eot={50,50,61,255};
                                nakSent=true;
                                --turn23;
                            }else eot={50,50,16,97,255};
                            break;
                    case 8: expected=initial; expected.insert(expected.begin(),170);
                            eot.clear(); break;
                    case 9: --turn23; break;
                    default: throw runtime_error("extra BSC frame");
                    }
                }
                check(rec==expected,"BSC output");
                if(external){
                    cout.put(tso23?4:3).put(char(rec.size()));
                    for(auto b:rec) cout.put(char(b));
                    if(tso23) cout.put(char(eot.size()));
                    cout.flush();
                    for(auto &byte:eot){
                        int actual=cin.get();
                        check(actual==byte,"3271 response");
                        byte=actual;
                    }
                }
                rec.clear();
                if(++frames23==3 && !terminal23) return;
                // Allow one full bit interval for RTS drop and CTS release
                // before the peer clocks the first SYN.
                if(!eot.empty() && !latency23) latency23=5208;
                if(!eot.empty()) eot.push_back(255); // R5 empty PCF 7 read
                rx23=0;
            }
            sending23=d.b_rts;
        }
        if(probe && pos==84450 && tagged==10){
            check(received==785 && phase==57 && !issued && !wait_tag && packet.empty() &&
                  !d.irq && !d.response_valid && d.incwar==0x5854 && d.residual==60 &&
                  d.control==0x2000 && overrides==1,"capture end");
            cerr<<dec<<clocks<<" verified final Attention at "<<pos<<endl;
            return;
        }
        bool defer=(station_act && (phase==55 || phase==65 || (cluster && (phase==73 || (tso23 && (phase==92 || phase==102 || phase==104)))) || (enter && (phase==67 || (tso && phase>=65 && pos<bus.size() && bus[pos]==0x31)))) && quiet<16) || (act31 && phase==53 && quiet<16) || (pos<bus.size() && activate && (bus.at(pos)==0x32 || bus.at(pos)==0x52 || (phase>=6 && bus.at(pos)==0x51)) && quiet<16);
        if(!(pu && phase==53 && tagged==9) && pos<bus.size() && !issued && !wait_tag && !defer && d.cmd_ready){
            unsigned cmd=bus.at(pos);
            // The next 51 belongs to a later operator action in R5.
            if(live && phase && !(activate && !peer && pos==84223)){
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
                      disables==2 && links==2 && scanner==8 && !d.irq && !d.response_valid &&
                      !d.residual && d.control==0x2000 && d.incwar==0x586c,"tenth Read release");
                cerr<<dec<<clocks<<" verified tenth Read"<<(live?" released at ":" next 51 at ")<<pos<<endl;
                if(!peer) return;
                check(!d.line20_dtr,"Disable before peer");
                connected20=true;
                connected23=probe || connected;
            }
            if(peer && pos==84281){
                check(cmd==0x31 && phase==43 && tagged==7 && received==608 &&
                      peer_reads==service_reads && d.line20_dtr && !d.irq && !d.response_valid &&
                      !d.residual && d.control==0x2000 && d.incwar==0x5870,"peer release");
                cerr<<dec<<clocks<<" verified Read 11, next 31 at "<<pos<<endl;
                if(!probe && !connected) return;
                // Injected outage only. Stock R5 takes a different Disable
                // path before Read 10 and never retries Set Mode on 23.
                check(!d.line23_dtr,"line 23 still enabled");
                if(probe) d.scanner_run=0;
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
            if((cmd==9 || (tso23 && cmd==1)) && live){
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
        if((d.cmd==9 || (tso23 && d.cmd==1)) && issued && count<d.count && (!slow || t%5==1)){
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
        bool act_read=act02 && phase==57;
        bool link_read=act_read || (read02 && phase==52);
        if(d.ack){
            pending=false;
            unsigned a=d.addr;
            d.rd=mem.at(a)*256+mem.at(a+1);
            if(link_read && d.steal){
                const unsigned words[]={0x1070,0x4c35,0x4041,act_read?0x3cf6u:0x3aceu};
                unsigned n=read_dma++;
                if(act_read)
                    check(d.control==(n<31?0x3000:0x2000),"ACT Read validity");
                check(issued && n<48 && !d.be,"link Read DMA direction");
                if(n<2 || n==30 || n==31){
                    unsigned k=n<2?n:n-28;
                    check(a==0x4c48+2*k && d.rd==words[k],"link Read CW");
                }else{
                    unsigned i=n<30?n-2:n-32;
                    unsigned ptr=(n<30?0x4c35:0x10000+words[3])+i;
                    check(a==(ptr&~1u) && d.pointer==ptr && d.residual==(n<30?28:16)-i &&
                          (ptr&1?d.rd&255:d.rd>>8)==status.at(received),"link Read lane");
                }
            }
            bool act_write=act09 && phase==54;
            if(d.steal && (act_write || (write23 && phase==49))){
                unsigned n=act_write?act_dma++:write_dma++;
                unsigned base=act_write?0x13cf6:0x13ace;
                unsigned cw=act_write?0x5850:0x5874;
                if(n<2)
                    check(!d.be && a==cw+2*n &&
                          d.rd==(n?(base&0xffff):(act_write?0x9139:0xa139)),"link Write CW");
                else {
                    unsigned i=n-2;
                    check(i<18 && a==base+(i&~1u) && d.pointer==base+i &&
                          d.be==(2>>(i&1)) && d.residual==78-i &&
                          ((i&1)?(d.wd&255):(d.wd>>8))==bus.at((act_write?84413:84355)+i),
                          "link Write DMA");
                }
            }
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
        if(act31 && phase==53){
            check(d.scanner_run && !d.steal && !d.data_ready && d.line20_dsr &&
                  !d.line23_dtr && !d.line23_dsr && d.level!=2,"ACT leads or DMA");
            if(d.io_req){
                // Same selection service as the initial 31, including L3 entry.
                const unsigned entry[][3]={{0x100,0x7f,0},{0x104,0x77,8},{0x6fb6,0x57,8}};
                check(issued && d.level==3 && act_io<10 && (act_io || d.irq),"ACT IRQ");
                auto &e=act_io<3?entry[act_io]:ports[act_io-3];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==(act_io==2 || act_io>=6) &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"ACT 31 service");
                if(d.pc==0x7090) check(reg(5)==0x5850,"ACT INCWAR register");
                ++act_io;
            }
            if(d.response_valid)
                check(issued && act_io==10 && !d.response_tag && !d.response_data,"ACT status only");
        }else if(act09 && phase==54){
            check(d.scanner_run && d.line20_dtr && d.line20_dsr &&
                  !d.line23_dtr && !d.line23_dsr && d.level!=2,"ACT 09 leads");
            if(d.io_req){
                const unsigned service[][4]={
                    {0x100,0x7f,0,0},{0x104,0x77,8,0},{0x6fb6,0x57,8,1},
                    {0x6fb8,0x55,0x2161,0},{0x7006,0x5c,0x220,0},
                    {0x7106,0x50,0x5854,0},{0x710c,0x52,60,0},
                    {0x79e6,0x7d,0x8a40,1},{0x832a,0x7e,0x50,1},{0x840e,0x7f,0x50,1},
                    {0x74ce,0x54,0x400,1},{0x74d4,0x57,0x1a,1}};
                check(issued && d.level==3 && act_write_io<12,"ACT 09 service level");
                if(!act_write_io)
                    check(d.irq && act_dma==20 && count==18 && d.control==0x2000 &&
                          equal(bus.begin()+84413,bus.begin()+84431,mem.begin()+0x13cf6),
                          "ACT 09 memory at IRQ");
                auto &e=service[act_write_io++];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"ACT 09 service");
            }
            if(d.response_valid)
                check(issued && act_write_io==12 && !d.response_tag && !d.response_data,
                      "ACT 09 status only");
        }else if(link_read){
            check(d.scanner_run && !d.data_ready && d.line20_dsr &&
                  d.line23_dtr==act_read && d.line23_dsr==act_read &&
                  (!act_read || (d.line20_dtr && d.line23_dcd && d.incwar==0x5854)),"link Read leads");
            if(d.io_req){
                const unsigned service[][4]={
                    {0x100,0x7f,0,0},{0x104,0x77,8,0},{0x6fb6,0x57,8,1},
                    {0x6fb8,0x55,act_read?0x2101u:0x101u,0},{0x7006,0x5c,0x2080,0},{0x745e,0x51,0x4c50,0},
                    {0x74ce,0x54,0x500,1},{0x74d4,0x57,0x18,1}};
                check(issued && d.level==3 && read_io<8 && (read_io || d.irq) &&
                      packet.size()==44 && read_dma==48 && d.control==(act_read?0x2000:0),"link Read interrupt");
                auto &e=service[read_io++];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"link Read service");
            }
            if(d.response_valid)
                check(issued && !d.response_tag && d.response_data==(packet.size()<44) &&
                      (d.response_data || (read_io==8 && d.response==13)),"link Read framing");
        }else if((attention_released && phase==51) || act_ready){
            unsigned &step=act_ready ? act32_io : select52_io;
            check(d.scanner_run && !d.steal && !d.data_ready && d.line20_dsr &&
                  d.line23_dtr==act_ready && d.line23_dsr==act_ready &&
                  (!act_ready || (d.line20_dtr && d.line23_dcd &&
                   d.control==(step<10?0x2000:0x3000))),"52/32 leads, control or DMA");
            if(d.io_req){
                const unsigned service[][4]={
                    {0x100,0x7f,0,0},{0x104,0x77,8,0},{0x6fb6,0x57,8,1},
                    {0x6fb8,0x55,act_ready?0x2101u:0x101u,0},{0x7006,0x5c,8,0},{0x7016,0x5a,act_ready?0x3200u:0x5200u,0},
                    {0x86e6,0x7e,0x30,1},{0x8706,0x7f,0x30,1},
                    {0x743c,0x51,0x4c48,1},{0x7444,0x55,0x1000,1},
                    {0x74ce,0x54,0x400,1},{0x74d4,0x57,0x18,1}};
                check(issued && d.level==3 && step<12 &&
                      ((!act_ready && step) || d.irq),"52/32 interrupt");
                auto &e=service[step++];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"52/32 service");
            }
            if(d.response_valid)
                check(issued && !d.response_tag && !d.response_data &&
                      (!act_ready || (step==12 && !d.irq && d.response==12)),"52/32 status only");
        }else if(act03 && phase>=55){
            check(d.scanner_run && !d.steal && !d.data_ready && d.line20_dtr &&
                  d.line20_dsr && d.line23_dcd==d.line23_dtr,"ACT 03 scanner or DMA");
            if(phase==55)
                check(!d.irq && !d.io_req && !d.line23_dtr && !d.line23_dsr,"ACT 03 automatic status");
            if(d.response_valid)
                check(!d.response_data && (phase==55 ?
                      (!d.response_tag && d.response==12 && issued && d.control==0x2000) :
                      (d.response_tag && d.response==0x80 && d.control==0x2200 && act_attention==10)),
                      "ACT status or Attention");
            if(d.io_req && d.level==3 && d.port_no==0x40){
                const unsigned pcs[]={0x2cc4,0x2ef8,0x37be,0x37f0,0x41cc};
                check(act_selects<5 && d.pc==pcs[act_selects] && d.io_write && d.io_out==0x846,
                      "ACT scanner selection");
                ++act_selects;
            }
            if(d.io_req && d.level==2 && !d.io_write){
                bool flags=act_reads%2;
                check(act_released && act_reads<service_reads && d.line23_dtr &&
                      d.line23_dsr==(!late || act_reads>=2) && d.pc==(flags?0x84:0x80) &&
                      d.port_no==(flags?0x44:0x40) &&
                      d.io_in==(flags?(act_reads==1?0x4020:0x4a20):0x846),"ACT L2 owner or leads");
                ++act_reads;
            }
            check_attention(act_attention,act_selects==5 && act_reads==service_reads &&
                            d.line23_dtr && d.line23_dsr,0x2801);
        }else if(noop23 && phase>=50){
            check(d.scanner_run && !d.steal && !d.data_ready,"unexpected INACT transfer");
            if(d.response_valid)
                check(!d.response_data && (phase==50 ?
                      (!d.response_tag && d.response==12 && issued && !d.control) :
                      (d.response_tag && d.response==0x80 && d.control==0x200 && attention_io==10)),
                      "INACT status or Attention");
            if(d.io_req && d.level==2){
                const unsigned service[][4]={
                    {0x80,0x40,0x846,0},{0x84,0x44,0x41fe,0},{0x36b6,0x44,0x41fe,1}};
                check(noop_released && disable_io<3 && d.line20_dsr &&
                      !d.line23_dtr && !d.line23_dsr,"INACT Disable leads");
                auto &e=service[disable_io++];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"INACT Disable owner and ICW");
            }
            check_attention(attention_io,disable_io==3,0x801);
        }else if(peer && (phase==41 || (connected && phase>=41 && !txclock)) && d.io_req &&
           !d.io_write && d.level==2 && (d.port_no==0x40 || d.port_no==0x44)){
            bool line23=phase==46;
            unsigned &n=line23?reads23:peer_reads;
            unsigned owner=line23?0x846:0x840;
            unsigned flags=n<2?0x4020:n<4 || line23?0x4a20:0x4a00;
            check((phase==41 || line23) && n<service_reads &&
                  d.port_no==(n%2?0x44:0x40) && d.io_in==(n%2?flags:owner) &&
                  (line23?d.line23_dtr:d.line20_dtr) &&
                  (line23?d.line23_dsr:d.line20_dsr)==(!late || n>=2),"peer L2");
            if(live) cerr<<dec<<clocks<<" L2 line "<<(line23?23:20)<<" IN "<<hex
                         <<int(d.port_no)<<" "<<d.io_in<<dec<<" DSR "
                         <<int(line23?d.line23_dsr:d.line20_dsr)<<endl;
            ++n;
        }
        if(write23 && phase==49){
            if(d.io_req && d.port_no>=0x50 && (d.port_no<=0x5c || d.port_no==0x77 || d.pc==0x100)){
                const unsigned service[][4]={
                    {0x100,0x7f,0,0},{0x104,0x77,8,0},{0x6fb6,0x57,8,1},
                    {0x6fb8,0x55,0x161,0},{0x7006,0x5c,0x220,0},
                    {0x7106,0x50,0x5878,0},{0x710c,0x52,60,0},
                    {0x74ce,0x54,0x400,1},{0x74d4,0x57,0x1a,1}};
                check(write_io<9 && d.level==3,"INACT 09 service level");
                if(!write_io)
                    check(d.irq && write_dma==20 && equal(bus.begin()+84355,bus.begin()+84373,
                          mem.begin()+0x13ace),"INACT 09 memory at IRQ");
                auto &e=service[write_io++];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"INACT 09 service");
            }
            if(reply) check(!d.response_tag && !d.response_data && packet.empty(),"INACT 09 status only");
        }
        if(select23 && phase==48){
            check(!d.steal && !d.data_ready,"unexpected selection transfer");
            if(issued && d.io_req){
                const unsigned service[][4]={
                    {0x100,0x7f,0,0},{0x104,0x77,8,0},{0x6fb6,0x57,8,1},
                    {0x6fb8,0x55,0x2101,0},{0x7006,0x5c,8,0},{0x7016,0x5a,0x5100,0},
                    {0x7090,0x50,0x5874,1},{0x7098,0x55,0x2000,1},
                    {0x74ce,0x54,0x400,1},{0x74d4,0x57,0x18,1}};
                check(selection_io<10 && d.level==3,"INACT service level");
                auto &e=service[selection_io++];
                check(d.pc==e[0] && d.port_no==e[1] && d.io_write==e[3] &&
                      (d.io_write?d.io_out:d.io_in)==e[2],"INACT service");
            }
            if(reply) check(!d.response_tag && !d.response_data && packet.empty(),"INACT status only");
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
            // Negative timing test. Stop before accepting the changed Read
            // byte. The original captured response remains mandatory elsewhere.
            if(tso23 && ackMs==200 && received==1628 && !tag){
                check(heldAck && phase==125 && pos==85376 && d.cmd==2 && payload &&
                      expected==0xe6 && d.response==0x8a && !d.irq && d.scanner_run,
                      "unexpected 200 ms divergence");
                cerr<<dec<<clocks<<" BSC 200 ms stopped at 85376 response 1628 (8A vs E6)"<<endl;
                return;
            }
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
            if(connected && phase==47 && !payload)
                check(!tag && packet.size()==44 && d.response==13,"connected Read 12");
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
            else {wait_tag=(tso23 && (phase==123 || phase==140)) || (tso && phase==119) || phase>4 && d.cmd==3 && !(cluster && (phase==72 || phase==75 || (tso23 && (phase==91 || phase==94 || phase==101 || phase==105)))) &&
                     !(enter && (tso?(phase==74 || phase==103):phase==69)); ++phase; issued=false;}
        }
        if(d.fault || d.error || d.hard_stop) throw runtime_error("assignment fault");
        // CMDC 8591-8596. Stock R5 leaves carry set on this LOR.
        if(d.retire && d.level==2 && d.pc==0x36aa){
            check(d.ir==0x05f8 && reg(5)==0x1b56 && !d.carry && !d.zero,
                  "Disable LOR flags");
        }
        if(d.retire && d.level==2 && d.pc==0x36b4){
            check((disables==0 && phase==24 && reg(2)==0x587c) ||
                  (disables==1 && phase==30 && reg(2)==0x5908) ||
                  (noop23 && disables==2 && phase==51 && reg(2)==0x587c),"Disable order");
            check(mem.at(reg(2)+0x39)==0x9c,"Disable completion");
            ++disables;
        }
        if(peer && d.retire && d.level==3 && phase==46 && d.pc==0x3682)
            check(reg(0)==0x368c && (reg(5)&255)==0x9c,"retry pending status");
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
