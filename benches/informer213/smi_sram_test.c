// Pi 3B only. Destructive SMI direct-mode test. Run with exclusive bus access.
#ifndef SIMULATE
#include "smi_direct.h"
#else
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <time.h>

struct timing { unsigned setup, strobe, hold, pace; };
static const struct timing stages[] = {
    {10,20,10,8}, {5,10,5,4}, {3,6,3,2}, {2,4,2,1},
    {2,3,2,1}, {2,2,2,1}, {1,2,2,1}, {1,2,1,1}, {1,1,1,1}
};


static void set_timing(struct timing t) { (void)t; }
static uint16_t ram[262144], low, high;
static void setup(void) { puts("Simulated SRAM only"); }
static void wr(unsigned reg,uint16_t d)
{
    if (reg==0) low=d;
    if (reg==1) high=d&3;
    if (reg==2) ram[(high<<16)|low]=d;
}
static uint16_t rd(unsigned reg)
{
    return reg==0 ? low : reg==1 ? high : ram[(high<<16)|low];
}
#endif

static void check(unsigned reg,uint16_t expected)
{
    uint16_t got=rd(reg);
    if (got!=expected) {
        fprintf(stderr,"SA%u expected %04x got %04x\n",reg,expected,got);
        exit(1);
    }
}

static int test(int sweep)
{
    const uint16_t patterns[]={0xaaaa,0x5555,0,0xffff};
    for (unsigned i=0;i<4;i++) {
        wr(0,patterns[i]); check(0,patterns[i]);
        wr(1,i); check(1,i);
        wr(2,patterns[i]);
    }
    for (unsigned i=0;i<4;i++) {
        wr(0,patterns[i]); wr(1,i); check(2,patterns[i]);
    }
    puts("Register and SRAM smoke test passed");
    unsigned total=0;
    for (unsigned p=0;p<(sweep ? 5 : 4);p++) {
        unsigned errors=0;
        for (int reading=0;reading<2;reading++) {
            for (unsigned a=0;a<0x40000;a++) {
                if (!(a&0xffff)) wr(1,a>>16);
                wr(0,a);
                // Vary SD on each transfer and distinguish the four banks.
                uint16_t expected=p<4 ? patterns[p] : (a*0x9e37u) ^ ((a>>16)*0x5555u);
                if (!reading) { wr(2,expected); continue; }
                uint16_t got=rd(2);
                if (got!=expected && errors++<8) {
                    printf("%05x expected %04x got %04x xor %04x\n",
                           a,expected,got,expected^got);
                    if (sweep) return 1;
                }
            }
        }
        if (p<4) printf("%04x",patterns[p]);
        else printf("address");
        printf(": 262144 written, 262144 read, %u errors\n",errors);
        total+=errors;
    }
    return total!=0;
}

static double seconds(void)
{
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC,&now);
    return now.tv_sec + now.tv_nsec*1e-9;
}

int main(int argc, char **argv)
{
    int sweep=argc==2 && !strcmp(argv[1],"--sweep");
    if (argc!=1 && !sweep) {
        fprintf(stderr,"Usage: %s [--sweep]\n",argv[0]);
        return 2;
    }
    setbuf(stdout,NULL);
    setup();
    if (!sweep) return test(0);
    for (unsigned i=0;i<sizeof stages/sizeof stages[0];i++) {
        struct timing t=stages[i];
        printf("Stage %u setup/strobe/hold/pace %u/%u/%u/%u clocks (20 ns each)\n",
               i,t.setup,t.strobe,t.hold,t.pace);
        set_timing(t);
        double start=seconds();
        if (test(1)) return 1;
        printf("PASS stage %u in %.3f s\n",i,seconds()-start);
    }
    return 0;
}
