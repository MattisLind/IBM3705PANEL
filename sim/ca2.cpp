// Standalone Type 2 terminal CW. Synthetic payload and register traffic.
#include "Vca2.h"
#include <iostream>
#include <stdexcept>

int main(int argc,char **argv){
    Vca2 d;
    auto edge=[&](){ d.clk=1; d.eval(); d.clk=0; d.eval(); };
    auto out=[&](unsigned port,unsigned value){
        d.out=1; d.port_no=port; d.value=value; edge(); d.out=0;
    };
    auto expect=[&](bool ok,const char *what){
        if(!ok || d.error) throw std::runtime_error(what);
    };
    d.load=1; d.out=d.cmd_valid=d.ack=d.data_valid=d.response_ready=0;
    edge(); d.load=0;
    unsigned kib=argc==1?128:std::stoul(argv[1]);
    d.port_no=0x70; d.eval();
    expect(d.in_data==kib*16,"IN 70 storage size");
    // Independent register probes derived from D99-3705E ch. 4.
    // These exercise a subset of X401, X405 and X406 before any host CCW.
    out(0x57,0x8c);
    expect(d.irq && (d.flags&0x801)==0x801,"CA1 select and PCI");
    out(0x57,0x10);
    expect(!d.irq && !(d.flags&0x801),"CA1 reset PCI");
    auto read=[&](unsigned port,unsigned expected){
        d.port_no=port; d.eval();
        expect(d.in_data==expected,"diagnostic register");
    };
    // Reset bit cannot clear another (unselected) adapter.
    out(0x54,0x400); out(0x58,1); read(0x54,0x400);
    out(0x54,0);
    out(0x57,0x10c);
    out(0x58,0xff80); out(0x5b,0xfc00);
    read(0x58,8); read(0x5b,0);
    d.cmd=9; d.count=1; d.cmd_valid=1;
    out(0x57,9);
    read(0x55,0x8001);
    out(0x58,0xa5fe); read(0x58,0xa588);
    out(0x5b,0xcbff); read(0x5b,0xc800);
    out(0x5b,0x800); read(0x5b,0x800);
    expect(!d.cmd_ready && !d.data_ready && !d.dma && !d.response_valid && !d.irq,"offline wrap");
    // X403. Address 60 with odd parity, then No-Op.
    out(0x77,0x8000);
    out(0x57,0x89); out(0x55,0x3000);
    out(0x54,0x400); out(0x53,0x8000);
    out(0x58,0x6080); out(0x5b,0xc800);
    out(0x5b,0x8800); out(0x58,0x380); out(0x5b,0xa800);
    out(0x58,0xaa80);
    read(0x53,0x8000); read(0x54,0x600); read(0x5b,0xa820);
    read(0x5c,0x1000); read(0x58,0xaa88);
    out(0x58,0xff81);
    read(0x53,0); read(0x54,0); read(0x5b,0); read(0x5c,0); read(0x58,8);
    read(0x55,0xb801);
    expect(d.irq && !d.cmd_ready && !d.data_ready && !d.dma && !d.response_valid,"isolated CA reset");
    out(0x56,0x3000); out(0x57,0x19);
    out(0x5b,0x8800); read(0x5b,0x8800);
    out(0x58,0x6080); out(0x5b,0xc800); read(0x5b,0xc820);
    out(0x5b,0x8800); read(0x5b,0x8830);
    out(0x58,0x380); out(0x5b,0xa800); read(0x5b,0xa820);
    out(0x5b,0); read(0x5b,0);
    d.cmd_valid=0;
    out(0x57,8); read(0x55,1); read(0x58,8); read(0x5b,0);
    expect(d.cmd_ready,"online after wrap");
    // Complete an online No-Op before using LOAD as a separate reset.
    d.cmd=3; d.cmd_valid=1; edge(); d.cmd_valid=0;
    expect(d.response_valid && d.response==12 && !d.response_tag,"online No-Op");
    d.response_ready=1; edge(); d.response_ready=0;
    out(0x57,9); out(0x58,0x6080); out(0x5b,0xc800);
    read(0x5b,0xc820);
    out(0x53,0x8000); read(0x54,0x200);
    out(0x58,0x5580); out(0x5b,0xfc00);
    d.load=1; edge(); d.load=0;
    read(0x55,0x10); read(0x58,8); read(0x5b,0);
    read(0x53,0x200); read(0x54,0); read(0x5c,0);
    std::cout<<"CA2 synthetic X402/X403 wrap, selection and reset passed\n";
    for(unsigned port:{0x50,0x51}){
        for(unsigned pattern:{0xffff,0,0xaaaa,0x5555}){
            out(port,pattern);
            d.eval();
            expect(d.in_data==pattern,"CA CW address register");
        }
        out(port,0);
    }
    std::cout<<"CA2 synthetic X401/X405/X406 register probes passed\n";
    out(0x57,0x104);
    out(0x50,0x200);
    out(0x55,0x3000);
    out(0x56,0x3001);
    expect(!d.control && d.cmd_ready,"reset validity");
    out(0x55,0x1000);
    d.cmd=9; d.count=1; d.cmd_valid=1; edge(); d.cmd_valid=0;
    edge();
    expect(!d.dma && !d.irq,"wait for validity");
    out(0x56,0x1000);
    out(0x55,0x2000); edge();
    expect(d.dma && !d.be && d.addr==0x200,"CW high");
    d.ack=1; d.rd=0x8009; edge();
    expect(d.dma && !d.be && d.addr==0x202,"CW low");
    d.rd=0x1235; edge(); d.ack=0;
    expect(d.data_ready && !d.control && !d.irq,"inbound ready");
    d.data=0x67; d.data_valid=1; edge(); d.data_valid=0;
    edge();
    expect(d.dma && d.be==1 && d.addr==0x11234 && (d.wd&255)==0x67 &&
           d.residual==2 && !d.irq,"held odd lane");
    d.ack=1; edge(); d.ack=0;
    d.port_no=0x58; d.eval();
    expect(d.in_data==9 && d.irq && d.pointer==0x11236 && d.residual==1 &&
           d.flags==0x160,"extended pointer and stop");
    out(0x57,0x88);
    out(0x54,0x8400);
    expect(d.irq && !d.response_valid,"status waits for release");
    out(0x57,0x1a);
    for(int i=0;i<8;i++){
        expect(!d.irq && d.response_valid && d.response==0x8c && !d.cmd_ready &&
               d.incwar==0x204 && !d.control,"held attention");
        edge();
    }
    d.response_ready=1; edge();
    expect(d.cmd_ready && !d.response_valid,"completion");
    for(unsigned base:{0xffffu,0x1ffffu,0x3ffffu}){
        out(0x50,0x200); out(0x55,0x2000);
        d.cmd=1; d.count=2; d.cmd_valid=1; edge(); d.cmd_valid=0; edge();
        d.ack=1; d.rd=0x8008|(base>>16); edge(); d.rd=0xffff; edge(); d.ack=0;
        for(unsigned i=0;i<2;i++){
            unsigned a=(base+i)&0x3ffff;
            expect(d.data_ready,"boundary ready");
            d.data_valid=1; d.data=0x80+i; edge(); d.data_valid=0;
            for(int j=0;j<3;j++){
                expect(d.dma && d.addr==(a&~1u) && d.pointer==a && d.be==1+i &&
                       d.residual==2-i && d.wd==0x101*(0x80+i),"boundary stall");
                edge();
            }
            d.ack=1; edge(); d.ack=0;
        }
        expect(d.irq && d.pointer==((base+2)&0x3ffff) && !d.residual,"boundary wrap");
        out(0x54,0x400); out(0x57,0x10); edge();
        expect(d.cmd_ready,"boundary release");
    }
    for(unsigned op:{0x31,0x32,0x51,0x52}){
        d.cmd=op; d.cmd_valid=1; edge(); d.cmd_valid=0;
        expect(d.irq && d.command_reg==8 && d.data_buffer==op*256 && !d.dma,"selection");
        out(0x54,0x400); out(0x57,0x18);
        expect(d.response_valid && d.response==12 && !d.irq,"selection release");
        edge();
    }
    out(0x57,0x88);
    out(0x55,0x200); edge();
    expect(d.irq && !d.response_valid && !(d.flags&0x100),"attention without active command");
    out(0x57,0x18);
    d.response_ready=0;
    for(int i=0;i<4;i++){
        edge();
        expect(d.response_valid && d.response_tag && d.response==128 && !d.irq &&
               !d.cmd_ready && !d.dma && (d.flags&0x300)==0x200,"tag stall without new IRQ");
    }
    d.response_ready=1;
    edge();
    expect(!d.irq && !(d.flags&0x200) && !d.response_valid,"tag accepted");
    // First CW exhausts while a Write Break still has one host byte.
    out(0x50,0x100); out(0x55,0x2000);
    d.cmd=9; d.count=2; d.cmd_valid=1; edge(); d.cmd_valid=0; edge();
    for(unsigned i=0;i<2;i++){
        expect(d.dma && d.addr==0x100+4*i && !d.irq,"09 chain fetch");
        d.ack=1; d.rd=i?0x8008:0x9004; edge(); d.rd=0x301+i; edge(); d.ack=0;
        d.data_valid=1; edge(); d.data_valid=0;
        expect(d.dma && d.addr==(i?0x302:0x300) && d.be==1+i,"09 chain lane");
        d.ack=1; edge(); d.ack=0;
    }
    expect(d.irq && d.residual==1 && d.incwar==0x108 && !(d.control&0x2000),"09 terminal stop");
    out(0x54,0x400); out(0x57,0x1a); edge();
    for(unsigned op:{1,9}){
        out(0x50,0x100); out(0x55,0x2000);
        d.cmd=op; d.count=1; d.cmd_valid=1; edge(); d.cmd_valid=0; edge();
        d.ack=1; d.rd=0x9008; edge(); d.rd=0x301; edge(); d.ack=0;
        d.data_valid=1; edge(); d.data_valid=0; d.ack=1; edge(); d.ack=0;
        expect(d.irq && (d.flags&0x20) && d.residual==1 && d.control==0x2000 && d.incwar==0x104,"short chained Write");
        out(0x54,0x4400); out(0x57,0x1a); edge();
    }
    out(0x50,0x104); out(0x55,0x2000);
    d.cmd=9; d.count=1; d.cmd_valid=1; edge(); d.cmd_valid=0; edge();
    d.ack=1; d.rd=0xa008; edge(); d.rd=0x303; edge(); d.ack=0;
    expect((d.flags&0x6000)==0x4000 && d.data_ready,"terminal zero override");
    d.data_valid=1; edge(); d.data_valid=0; d.ack=1; edge(); d.ack=0;
    expect(d.irq && (d.flags&0x6020)==0x20 && d.residual==1 &&
           d.incwar==0x108 && d.pointer==0x304,"override cleared before stop IRQ");
    out(0x54,0x4400); out(0x57,0x1a); edge();
    out(0x51,0x400); out(0x55,0x1000);
    d.cmd=2; d.cmd_valid=1; edge(); d.cmd_valid=0; edge();
    expect(d.dma && d.addr==0x400,"Read CW");
    d.ack=1; d.rd=0x4004; edge(); d.rd=0x501; edge();
    expect(d.dma && !d.be && d.addr==0x500,"Read address");
    d.rd=0xabcd; edge(); d.ack=0; d.response_ready=0; edge();
    expect(d.response_valid && d.response_data && d.response==0xcd && !d.irq,"Read stall");
    d.response_ready=1; edge();
    expect(d.irq && !d.response_data && d.command_reg==0x2080,"Read interrupt");
    d.load=1; edge();
    expect(!d.irq && !d.control && !d.response_valid && !d.cmd_ready,"abort Read");
    std::cout<<"CA2 extended pointer, reset, stop and attention passed\n";
}
