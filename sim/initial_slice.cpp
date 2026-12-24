// Isolated development probe only. No path here counts as a LOAD retirement.
#include "Vccu.h"
#include <array>
#include <fstream>
#include <iostream>
#include <stdexcept>
using namespace std;

static constexpr unsigned stops[]={0x832,0x83a,0x84c,0x85a,0x86c,0x87a,0x88c,0x89a};

static void probe(unsigned failure,bool slow){
    Vccu d;
    array<unsigned char,4096> mem{};
    ifstream source("build/initest-replay/write",ios::binary);
    if(!source.seekg(8).read((char*)mem.data()+0x700,512))
        throw runtime_error("missing first YES Write");
    // Two relative branches outside the original block. With reset Z=0
    // entry at a BZL exercises its fall-through without changing the block.
    mem[16]=0xa8; mem[17]=0xee;
    unsigned branch=0xa800+(failure?failure-2:0x828)-0x102;
    mem[256]=branch>>8; mem[257]=branch;
    auto edge=[&](){d.clk=1;d.eval();d.clk=0;d.eval();};
    d.clk=0; d.preload=d.load=1; d.eval(); edge(); d.load=0;
    unsigned seen=0;
    for(unsigned t=0;t<1000;t++){
        d.eval();
        d.ack=d.req && (!slow || t%3==1);
        d.io_ack=d.io_req && (!slow || t%5==1);
        if(d.req){
            unsigned a=d.addr;
            d.rd=mem.at(a)*256+mem.at(a+1);
            if(d.ack && (d.be&2)) mem.at(a)=d.wd>>8;
            if(d.ack && (d.be&1)) mem.at(a+1)=d.wd;
        }
        edge();
        if(d.fault){cerr<<hex<<d.pc<<" "<<d.ir<<endl; throw runtime_error("slice CCU fault");}
        if(!d.retire) continue;
        d.inspect=0; d.eval();
        if(d.hard_stop){
            if(!failure || d.pc!=failure || d.ir!=0x7004 || d.gr!=failure+2 ||
               d.level!=1 || d.grp || d.zero || d.carry || seen!=1)
                throw runtime_error("wrong candidate stop");
            return;
        }
        if(!failure && d.pc==0x89e && seen==8) return;
        if(seen<8 && d.pc+2==(failure?failure:stops[seen])){
            if(d.ir!=0x8804 || d.gr!=d.pc+(failure?2:6) || d.zero!=!failure ||
               d.carry!=(!failure && seen>=2))
                throw runtime_error("unexpected BZL or flags");
            d.inspect=2; d.eval();
            constexpr unsigned expected[]={0,0,0xffff,0xffff,0x5555,0x5555,0xaaaa,0xaaaa};
            if(!failure && d.gr!=expected[seen]) throw runtime_error("R2 mismatch");
            ++seen;
        }
    }
    throw runtime_error("isolated slice timeout");
}
int main() try {
    for(bool slow:{false,true}){
        probe(0,slow);
        for(unsigned pc:stops) probe(pc,slow);
    }
    cout<<"Isolated 0108 checks 1-8 and eight BZL fall-through stops passed"<<endl;
}
catch(const exception &e){cerr<<e.what()<<endl;return 1;}
