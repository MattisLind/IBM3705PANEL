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

enum { DSR=4, DSW=5, DCS=13, DA=14, DD=15 };
enum { ENABLE=1, START=2, DONE=4, WRITE=8 };
enum { CTL=0xb0/4, DIV=0xb4/4, BUSY=128, PASSWORD=0x5a000000 };
static volatile uint32_t *gpio, *clk, *smi;
static volatile sig_atomic_t stopped;
static uint32_t saved_gpio[3], saved_ctl, saved_div, saved_read, saved_write;
static int pins_active, bus_active;

static void stop(int sig) { stopped = sig; }

static void *page(int fd, off_t address)
{
    void *p = mmap(NULL,4096,PROT_READ|PROT_WRITE,MAP_SHARED,fd,address);
    if (p == MAP_FAILED) { perror("mmap"); exit(1); }
    return p;
}

static int clock_ready(int running)
{
    for (int i=0; i<1000; i++) {
        if (!!(clk[CTL]&BUSY) == running) return 1;
        usleep(10);
    }
    return 0;
}

static void restore(void)
{
    if (pins_active) {
        gpio[0] = saved_gpio[0];
        gpio[1] = saved_gpio[1];
        gpio[2] = saved_gpio[2];
    }
    if (bus_active) {
        smi[DCS] = DONE;
        smi[DSR] = saved_read;
        smi[DSW] = saved_write;
    }
    clk[CTL] = PASSWORD | 6;
    if (!clock_ready(0)) {
        fprintf(stderr,"SMI clock failed to stop\n");
        return;
    }
    clk[DIV] = PASSWORD | saved_div;
    clk[CTL] = PASSWORD | saved_ctl;
}

static void set_timing(struct timing t)
{
    smi[DCS]=DONE;
    smi[DSR]=smi[DSW]=(1u<<30)|(t.setup<<24)|(t.hold<<16)|(t.pace<<8)|t.strobe;
    smi[DCS]=ENABLE|DONE;
    (void)smi[DCS];
}

static void setup(void)
{
    char model[128]={0};
    FILE *f = fopen("/proc/device-tree/model","r");
    if (!f || !fgets(model,sizeof model,f) || !strstr(model,"Raspberry Pi 3 Model B")) {
        fprintf(stderr,"Expected Pi 3 Model B\n"); exit(1);
    }
    fclose(f);
    int fd = open("/dev/mem",O_RDWR|O_SYNC);
    if (fd<0) { perror("/dev/mem"); exit(1); }
    gpio = page(fd,0x3f200000);
    clk = page(fd,0x3f101000);
    smi = page(fd,0x3f600000);
    close(fd);
    for (int i=0;i<3;i++) saved_gpio[i]=gpio[i];
    saved_ctl=clk[CTL]&0xfff;
    saved_div=clk[DIV]&0xffffff;
    if ((saved_ctl & (BUSY|16)) || (saved_gpio[0]&0x3fffffff) ||
        (saved_gpio[1]&0x3fffffff) || (saved_gpio[2]&0xfff)) {
        fprintf(stderr,"Need idle SMI clock and GPIO0..23 in input mode\n"); exit(1);
    }
    signal(SIGINT,stop);
    signal(SIGTERM,stop);
    signal(SIGHUP,stop);
    atexit(restore);
    // PLLD 500 MHz / 10. Timing fields in 20 ns clocks.
    clk[DIV]=PASSWORD | (10<<12);
    clk[CTL]=PASSWORD | 16 | 6;
    if (!clock_ready(1)) { fprintf(stderr,"SMI clock stalled\n"); exit(1); }
    saved_read=smi[DSR];
    saved_write=smi[DSW];
    bus_active=1;
    set_timing(stages[0]);
    pins_active=1;
    // ALT1 = 101. Enable strobes last.
    gpio[2]=(saved_gpio[2]&~0xfffu)|0xb6d;
    gpio[1]=0x2db6db6d;
    gpio[0]=0x2db6db6d;
}

static uint16_t transfer(unsigned reg, unsigned direction, uint16_t value)
{
    if (stopped) exit(128+stopped);
    smi[DCS]=ENABLE|DONE|direction;
    smi[DA]=reg;
    if (direction) smi[DD]=value;
    smi[DCS]=ENABLE|START|direction;
    for (int i=0;i<100000;i++)
        if (smi[DCS]&DONE) return direction ? 0 : (uint16_t)smi[DD];
    fprintf(stderr,"Timeout SA%u DCS=%08x\n",reg,smi[DCS]);
    exit(1);
}

static void wr(unsigned reg,uint16_t d) { transfer(reg,WRITE,d); }
static uint16_t rd(unsigned reg) { return transfer(reg,0,0); }

