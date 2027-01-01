#include "Vccu.h"
#include "verilated_vcd_c.h"
#include <algorithm>
#include <array>
#include <fstream>
#include <iostream>
#include <random>
#include <sstream>
#include <vector>
using namespace std;

struct Bench {
    Vccu d;
    VerilatedVcdC wave;
    uint64_t time=0;
    array<unsigned char,262144> mem{};
    array<unsigned char,512> rom{};
    mt19937 rng{3705};
    bool tracing;
    explicit Bench(bool trace):tracing(trace) {
        d.irq1=0;
        if(!ifstream("build/ros.bin",ios::binary).read((char*)rom.data(),512))
            throw runtime_error("missing ROS");
        if(trace){ d.trace(&wave,99); wave.open("build/ipl.vcd"); }
    }
    ~Bench(){ if(tracing) wave.close(); }
    void tick(){
        for(int clk:{1,0}){
            d.clk=clk; d.eval();
            if(tracing) wave.dump(time++);
        }
    }
    // Synthetic instructions, independent of any host image. Extend each
    // memory cycle once and check flags and register values at retirement.
    void test_stop(){
        d.clk=0; d.eval();
        for(bool bypass:{false,true}){
            d.bypass_ccu_check=bypass;
            d.load=d.preload=1; d.irq3=d.io_ack=d.ack=d.inspect=0; tick();
            d.load=0; d.ack=1; d.rd=0x7004; tick(); d.ack=0; tick();
            if(!d.io_req || !d.io_write || d.port_no!=0x70 || d.hard_stop)
                throw runtime_error("OUT 70 decode");
            tick();
            if(!d.io_req || d.retire || d.hard_stop) throw runtime_error("OUT 70 stall");
            d.io_ack=1; tick();
            if(!d.retire || d.hard_stop==bypass || d.gr!=0x12 || d.req!=bypass)
                throw runtime_error("OUT 70 bypass");
            if(!bypass){
                d.irq3=d.bypass_ccu_check=1;
                for(int i=0;i<16;i++){
                    tick();
                    if(!d.hard_stop || d.req || d.retire || d.fault || d.gr!=0x12)
                        throw runtime_error("hard stop lost");
                }
            }
        }
        d.bypass_ccu_check=0;
    }
    void test_load_ops(){
        d.load=d.preload=1; d.irq3=d.ack=d.io_ack=0; tick(); d.load=0;
        auto op=[&](unsigned ir,unsigned r,unsigned result,unsigned flags,unsigned next){
            d.eval();
            auto pc=d.addr;
            mem[pc]=ir>>8; mem[pc+1]=ir;
            for(int i=0;i<16;i++){
                d.eval();
                auto a=d.addr;
                d.ack=d.req && (i&1);
                d.io_ack=d.io_req;
                if(d.ack){
                    d.rd=mem[a]*256+mem[a+1];
                    if(d.be&2) mem[a]=d.wd>>8;
                    if(d.be&1) mem[a+1]=d.wd;
                }
                tick();
                if(!d.retire) continue;
                d.inspect=r; d.eval();
                auto actual=d.gr;
                d.inspect=0; d.eval();
                if(d.pc!=pc || d.ir!=ir || actual!=result || d.gr!=next ||
                   (d.carry*2+d.zero)!=flags || d.fault){
                    cerr<<hex<<"vector PC "<<pc<<" IR "<<ir<<" got "<<actual<<" next "<<d.gr
                        <<" flags "<<(d.carry*2+d.zero)<<dec<<endl;
                    throw runtime_error("load instruction vector");
                }
                return;
            }
            throw runtime_error("vector timeout");
        };
        for(unsigned input:{0x800u,0x1000u}){
            d.io_in=input;
            op(0x77dc,7,input,0,0x12);
            op(0xf610,7,input,input==0x800?1:2,0x14);
            op(0x884a,7,input,input==0x800?1:2,input==0x800?0x60:0x16);
            d.load=1; tick(); d.load=0;
        }
        d.io_in=0;
        // GC30-3004-6 5-6. LH seed, OUT character and read both CRC networks.
        mem[0x700]=mem[0x701]=0xff;
        op(0x0101,1,0xffff,2,0x12);
        op(0x83c1,3,0xc1,2,0x14);
        op(0x7344,3,0xc1,2,0x16);
        if(d.sdlc_crc!=0xd802 || d.bsc_crc!=0xd07e)
            throw runtime_error("LH/OUT CRC");
        d.load=1; tick(); d.load=0;
        if(d.sdlc_crc || d.bsc_crc) throw runtime_error("CRC reset");
        // CMDC Disable. Even next IAR must clear incoming carry before BCL.
        op(0x8103,1,3,2,0x12);
        op(0x05f8,5,0xa,0,0x14);
        op(0x980c,5,0xa,0,0x16);
        d.load=1; tick(); d.load=0;
        op(0x8103,1,3,2,0x12);
        op(0x13f8,3,1,2,0x14);  // LOR shifts a one out
        op(0x33f8,3,0,3,0x16);
        op(0xa101,1,2,0,0x18);
        op(0xb102,1,2,1,0x1a);
        op(0xb983,1,1,1,0x1a);  // BCT loops, then falls through
        op(0xb983,1,0,1,0x1c);
        op(0x8202,3,0x200,2,0x1e);
        op(0x8301,3,0x201,2,0x20);
        mem[0x201]=0xa5;
        op(0x3710,3,0x202,2,0x22);
        op(0x3730,3,0x203,2,0x24);
        if(mem[0x202]!=0xa5) throw runtime_error("STCT even lane");
        op(0x7108,1,0xa5,2,0x26);
        op(0x1128,1,0,1,0x28);
        op(0x7118,1,0xa5,0,0x2a);
        op(0x7148,1,0,1,0x2c);
        op(0x7158,1,0xa5,2,0x2e);
        op(0x7178,1,0x52,2,0x30);
        op(0x7580,5,0xa5,2,0x32);
        op(0x1590,5,0xf7,0,0x34);
        op(0x15a0,5,0xa5,0,0x36);
        op(0x75b0,5,0xa5,1,0x38);
        mem[0x680]=0;
        op(0x0900,1,0,3,0x3a);
        op(0x8500,5,0,1,0x3c);
        op(0x8410,5,0x1000,2,0x3e);
        op(0x8510,5,0x1010,2,0x40);
        op(0x75f4,5,0x1010,2,0x42); // clear L3 mask
        d.irq3=1;
        op(0xb840,5,0x1010,2,0x44);
        d.ack=0; tick();
        if(d.level!=3 || d.grp!=1 || !d.req || d.addr!=0x100 || d.carry || d.zero)
            throw runtime_error("EXIT level 3 vector");
        d.irq3=0;
        cout<<"load instruction vectors and level 3 entry passed"<<endl;
    }
    void test_priority(){
        d.load=d.preload=1; d.irq3=d.io_ack=d.ack=0; tick(); d.load=0;
        auto execute=[&](unsigned inst){
            if(!d.req) throw runtime_error("expected instruction fetch");
            d.ack=1; d.rd=inst; tick(); d.ack=0; tick();
            if(d.io_req){ d.io_ack=1; tick(); d.io_ack=0; }
            if(!d.retire || d.fault) throw runtime_error("priority instruction");
        };
        auto enter=[&](unsigned level,unsigned iar,unsigned r1,unsigned cz){
            tick();
            d.inspect=1; d.eval();
            if(!d.req || d.addr!=iar || d.level!=level || d.grp!=level-2 ||
               d.gr!=r1 || d.carry*2+d.zero!=cz)
                throw runtime_error("priority transition to "+to_string(level));
        };
        execute(0x8140); execute(0x1184); // group 3 IAR
        execute(0x8120); execute(0x7194); // test mode
        execute(0x8108); execute(0x7194); execute(0x7004);
        if(d.hard_stop) throw runtime_error("software bypass");
        execute(0x71d4); // request L4 while masked
        execute(0x813c); execute(0x71f4); execute(0xb840);
        enter(4,0x180,0,0);
        execute(0x8102); execute(0x7174); // reset PCI4
        execute(0x8002); execute(0x7174); // diagnostic L2
        d.irq3=1;
        enter(2,0x80,0x3c,2); // priority over L3, shared L1 registers
        execute(0x8001); execute(0x7174); execute(0xb840);
        enter(3,0x100,0,0);
        d.irq3=0;
        execute(0x8100); execute(0xb840);
        enter(4,0x188,0x202,2);
        execute(0xb840);
        enter(5,0x40,0,0);
        d.irq3=1;
        execute(0x8155);
        enter(3,0x100,0,1);
        d.irq3=0; execute(0xb840);
        enter(5,0x42,0x55,2);
        execute(0x31f4); // OUT from L5 is suppressed, raises an I/O check
        if(!d.io_check || d.io_req) throw runtime_error("L5 privilege");
        tick();
        if(d.level!=1 || d.grp || d.addr!=16 || !d.req)
            throw runtime_error("L1 program check entry");
        execute(0x8104); execute(0x7174);
        if(d.io_check) throw runtime_error("reset I/O check");
        execute(0xb840);
        enter(5,0x44,0x55,2);
        d.irq1=d.irq3=1;
        execute(0x8156); tick();
        if(d.level!=1 || d.grp || d.addr!=16 || !d.req || d.io_check)
            throw runtime_error("adapter L1 priority");
        d.irq1=0;
        d.load=1; tick(); d.load=0;
        d.irq3=1; execute(0xb840);
        for(int i=0;i<5;i++){ tick(); if(d.req) throw runtime_error("reset masks"); }
        d.irq3=0;
        d.load=1; tick(); d.load=0;
        execute(0x8109); execute(0x8305);
        execute(0x3168); // NCR
        d.inspect=1; d.eval();
        if(d.gr!=1 || !d.carry || d.zero) throw runtime_error("NCR");
        execute(0x3138); // CCR
        if(!d.carry || d.zero || d.gr!=1) throw runtime_error("CCR");
        for(unsigned op:{0x31d8,0x31e8,0x31d0,0x31e0}){
            execute(op);
            if(d.gr!=5 || !d.carry || d.zero) throw runtime_error("register logic");
        }
        execute(0x31f0);
        if(d.gr!=2 || !d.carry || d.zero) throw runtime_error("LOHR");
        execute(0x8003); execute(0x7194);
        if(d.l5_flags!=3) throw runtime_error("set L5 C/Z");
        execute(0x8004); execute(0x7194);
        if(d.l5_flags!=3) throw runtime_error("inhibit L5 C/Z replacement");
        execute(0x8110); execute(0x7194); // leave test mode
        d.timer_tick=1; tick(); d.timer_tick=0;
        if(!(d.pending&4)) throw runtime_error("interval pending while masked");
        execute(0x8140); execute(0x7174);
        if(d.pending&4) throw runtime_error("reset interval");
        cout<<"priority, shared group, masks and nested return passed"<<endl;
    }
    void test_fault(){
        d.load=1; d.preload=1; d.ack=0; d.io_ack=0; d.eval(); tick();
        d.load=0; d.ack=1; d.rd=0; tick();
        d.ack=0; tick();
        if(!d.fault || d.retire || d.pc!=16 || d.ir!=0)
            throw runtime_error("invalid opcode did not trap");
        cout<<"unsupported opcode 0000 trapped at 00010"<<endl;
    }
    void run(bool preload,bool stalls,bool event){
        ifstream ref(event?"build/event":"build/steps");
        if(!ref) throw runtime_error("missing trace");
        if(preload) copy(rom.begin(),rom.end(),mem.begin());
        else for(unsigned i=0;i<512;i++) mem[i]=~rom[i];
        d.load=1; d.preload=preload; d.ack=0; d.io_ack=0; d.eval(); tick();
        d.load=0;
        unsigned delay=0,held_addr=0,held_be=0,held_wd=0,bytes=0,n=0,io=0,value=0,transactions=0;
        bool pci=false,pending=false;
        vector<unsigned> writes,cycles;
        array<unsigned,6> totals{};
        // Cycle codes from MLM 6-050, checked against the instruction charts.
        constexpr unsigned CS1=1,I1=3,I2=4,I3=5;
        for(int cycle=1;cycle<=50000;cycle++){
            d.eval();
            if(pending && (!d.req || d.addr!=held_addr || d.be!=held_be || d.wd!=held_wd))
                throw runtime_error("memory request changed before acknowledgement");
            if(d.req && !pending){
                held_addr=d.addr; held_be=d.be; held_wd=d.wd;
                delay=stalls?rng()%9:0;
                pending=true;
            }
            d.ack=d.req && !delay;
            d.io_ack=d.io_req;
            if(delay) --delay;
            if(d.ack){
                pending=false;
                unsigned a=d.addr;
                if(a&1) throw runtime_error("unaligned request");
                d.rd=(mem[a]<<8)|mem[a+1];
                if(!d.copying) ++transactions;
                for(unsigned j=0;j<2;j++) if(d.be&(2>>j)){
                    unsigned b=(d.wd>>(8-8*j))&255;
                    // R5 records the three logical ST bytes. The FET CCU
                    // also rewrites the unchanged high byte during I3.
                    bool preserved=d.machine_cycle==I3 && j==0;
                    if(preserved && (d.be!=3 || b!=mem[a]))
                        throw runtime_error("ST corrupted preserved high byte");
                    mem[a+j]=b;
                    if(d.copying){
                        if(bytes>=512 || a+j!=bytes || b!=rom[bytes])
                            throw runtime_error("bad LOAD byte "+to_string(bytes));
                        ++bytes;
                    }else if(!preserved) writes.push_back(((a+j)<<8)|b);
                }
            }
            if(d.io_req){
                io=(d.io_write?0x200:0x100)|d.port_no;
                value=d.io_out;
                if(d.io_write){
                    if(d.port_no==0x57){
                        if(value&0x80) pci=true;
                        if(value&0x10) pci=false;
                    }
                }else{
                    switch(d.port_no){
                    case 0x79: value=9; break;
                    case 0x7d: case 0x76: value=0; break;
                    case 0x7e: value=2; break;
                    case 0x77: value=pci?8:0; break;
                    case 0x55: value=0x811; break;
                    case 0x58: value=8; break;
                    default:
                        cerr<<"unexpected IN #"<<n+1<<hex<<" pc="<<d.pc<<" opcode="<<d.ir
                            <<" port="<<unsigned(d.port_no)<<endl;
                        throw runtime_error("unmodelled input");
                    }
                    d.io_in=value;
                }
            }
            unsigned before=d.machine_cycle;
            bool stalled=(d.req && !d.ack) || (d.io_req && !d.io_ack);
            tick();
            if(d.cycle_end){
                if(stalled || before>=totals.size()) throw runtime_error("invalid cycle end");
                ++totals[before];
                if(before!=CS1) cycles.push_back(before);
            }else if(!d.fault && before!=d.machine_cycle){
                throw runtime_error("machine cycle changed without completion");
            }
            if(d.fault){
                cerr<<"unsupported instruction #"<<n+1<<hex<<" pc="<<d.pc<<" opcode="<<d.ir<<endl;
                throw runtime_error("decode failure");
            }
            if(d.retire){
                ++n;
                string line,mnemonic;
                getline(ref,line);
                istringstream in(line);
                unsigned pc,ir,count;
                array<unsigned,14> expected{},actual{};
                in>>hex>>pc>>ir>>mnemonic;
                vector<unsigned> sequence{I1};
                if(mnemonic=="LH" || mnemonic=="STH" || mnemonic=="ST") sequence.push_back(I2);
                if(mnemonic=="ST") sequence.push_back(I3);
                if(!d.cycle_end || cycles!=sequence){
                    cerr<<"wrong cycle sequence at #"<<n<<" "<<line<<endl;
                    throw runtime_error("IBM cycle mismatch");
                }
                cycles.clear();
                for(auto &x:expected) in>>x;
                if(!(in>>count) || count>8) throw runtime_error("invalid trace");
                vector<unsigned> want(count);
                for(auto &x:want) if(!(in>>x)) throw runtime_error("missing write");
                actual={d.level,d.grp,d.carry,d.zero};
                for(int r=0;r<8;r++){ d.inspect=r; d.eval(); actual[4+r]=d.gr; }
                actual[12]=io; actual[13]=value;
                sort(writes.begin(),writes.end()); sort(want.begin(),want.end());
                if(d.pc!=pc || d.ir!=ir || actual!=expected || writes!=want){
                    cerr<<"Mismatch #"<<n<<" (PC opcode mnemonic level group C Z R0..7 IO data count writes)\n"
                        <<"R5  "<<line<<"\nRTL "<<hex<<d.pc<<" "<<d.ir<<" "<<mnemonic;
                    for(auto x:actual) cerr<<" "<<x;
                    cerr<<" "<<writes.size();
                    for(auto x:writes) cerr<<" "<<x;
                    cerr<<endl;
                    throw runtime_error("retirement mismatch");
                }
                writes.clear(); io=value=0;
                if(event && n==479) pci=true;
                if(ref.peek()==EOF){
                    if(totals[CS1]!=bytes || n!=(event?485u:479u) || bytes!=(preload?0u:512u))
                        throw runtime_error("incomplete test");
                    cout<<(preload?"preload":"LOAD")<<" stalls="<<stalls<<" event="<<event
                        <<" retired="<<n<<" cycles="<<cycle<<" memory="<<transactions
                        <<" CS1/I1/I2/I3="<<totals[CS1]<<"/"<<totals[I1]
                        <<"/"<<totals[I2]<<"/"<<totals[I3]<<endl;
                    return;
                }
            }
        }
        throw runtime_error("cycle timeout");
    }
};
int main(int argc,char **argv){
    Verilated::commandArgs(argc,argv);
    Verilated::traceEverOn(true);
    try{
        Bench b(argc>1);
        b.test_stop();
        b.test_fault();
        b.test_load_ops();
        b.test_priority();
        b.run(true,false,false);
        b.run(false,false,false);
        b.run(false,true,false);
        b.run(false,true,true);
    }catch(const exception &e){cerr<<e.what()<<endl;return 1;}
}
