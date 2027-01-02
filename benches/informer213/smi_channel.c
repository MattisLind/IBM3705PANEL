// Fixed-register SMI helper. After mapping the peripherals drop root
// before handling any channel traffic. Input is a Hercules bus stream.
// Output consists of (kind, byte) pairs: S status, D data, T attention.
#include "smi_direct.h"
#include <grp.h>
#include <poll.h>

static unsigned status(void)
{
    unsigned v=rd(1);
    if (v&0xf000) {
        fprintf(stderr,"Controller stopped, status=%04x PC=%04x\n",v,rd(3));
        exit(1);
    }
    return v;
}

static unsigned wait_for(unsigned mask)
{
    for (int i=0;i<2000000;i++) {
        unsigned v=status();
        if (v&mask) return v;
    }
    fprintf(stderr,"Timeout mask=%04x status=%04x PC=%04x level=%x\n",
            mask,rd(1),rd(3),rd(4)>>2);
    exit(1);
}

static void emit(char kind)
{
    int b=rd(2)&255;
    wr(4,0);
    putchar(kind);
    putchar(b);
    fflush(stdout);
}

int main(void)
{
    setup();
    if (setgroups(0,NULL) || setgid(65534) || setuid(65534)) {
        perror("drop privileges"); return 1;
    }
    signal(SIGPIPE,SIG_IGN);
    setbuf(stdin,NULL);
    if (rd(0)!=0x3705) { fprintf(stderr,"Wrong SMI image\n"); return 1; }
    wr(0,1);
    usleep(1000);
    wr(0,0);
    wait_for(128);
    fprintf(stderr,"3705 ready PC=%04x\n",rd(3));
    struct pollfd p={0,POLLIN,0};
    for (;;) {
        if ((status()&0xa00)==0xa00) emit('T');
        int n=poll(&p,1,1);
        if (n<0 || ferror(stdout)) return 1;
        if (!n) continue;
        unsigned char h[8];
        if (fread(h,1,8,stdin)!=8) return 0;
        unsigned cmd=h[0], count=h[6]*256+h[7];
        wait_for(128);
        wr(1,count);
        wr(2,cmd);
        if (cmd==1 || cmd==5 || cmd==9) {
            for (unsigned i=0;i<count;i++) {
                int c=getchar();
                if (c==EOF) return 1;
                wait_for(256);
                wr(3,c);
            }
        }
        int sense=cmd==4;
        for (;;) {
            unsigned v=wait_for(512);
            if (v&2048) emit('T');
            else if ((v&1024)||sense) { emit('D'); sense=0; }
            else { emit('S'); break; }
        }
    }
}
