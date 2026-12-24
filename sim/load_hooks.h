// Standalone R5 CPU oracle only. Schedule a completed channel record on
// release, then synchronize on the first input observing the new request.
static FILE *logfile, *bus, *words;
static int io,value,nw,writes[8],steps;
static unsigned records, polls, tracing;

static void next_record(void){
    unsigned at,cw,h,l,n=0,op=0;
    do {
        if(fscanf(words,"%x%x%x%x",&at,&cw,&h,&l)!=4) abort();
        if(!n){
            fseek(bus,at-8,SEEK_SET);
            op=getc(bus);
            fseek(bus,at-2,SEEK_SET);
            n=getc(bus)*256;
            n+=getc(bus);
        }
        unsigned a=((h&3)<<16)|l,c=(h>>2)&1023,z=c<n?c:n;
        if(Eregs_Out[0x50]!=cw || GetMem(cw)*256+GetMem(cw+1)!=h ||
           GetMem(cw+2)*256+GetMem(cw+3)!=l || a+z>131072 ||
           fread(M+a,1,z,bus)!=z) abort();
        n-=z;
        Eregs_Out[0x50]=cw+4;
        Eregs_Inp[0x52]=c-z;
        Eregs_Inp[0x59]=a+z;
    } while(n);
    records++;
    Eregs_Out[0x55]&=~0x2000;
    Eregs_Inp[0x55]=op==9?0x160:op==5?0x121:0x100;
    Eregs_Inp[0x5c]=op==9?0x220:op==5?0x21:0x4020;
    Eregs_Inp[0x5a]=op<<8;
    Eregs_Inp[0x77]|=8;
    CA1_IS_req_L3=ON;
}

static void record_step(void){
    if(++steps>750000) abort();
    if(records && io==0x177 && value==8) tracing=1;
    if(tracing){
        fprintf(logfile,"%x %x %x %x %x",saved_PC,opcode,lvl,CL_C[Grp],CL_Z[Grp]);
        for(int r=0;r<8;r++) fprintf(logfile," %x",GR[r][Grp]);
        fprintf(logfile," %x %x %x",io,value,nw);
        for(int j=0;j<nw;j++) fprintf(logfile," %x",writes[j]);
        fprintf(logfile,"\n");
    }
    if(io==0x257 && (value&128)){
        Eregs_Inp[0x55]|=0x800;
        Eregs_Inp[0x77]|=8;
        CA1_IS_req_L3=ON;
    }
    if(saved_PC==0x174 && ++polls==2){
        Eregs_Inp[0x55]=0x100;
        Eregs_Inp[0x5c]=1;
        Eregs_Out[0x55]=0x2000;
        Eregs_Inp[0x77]|=8;
        CA1_IS_req_L3=ON;
    }
    if(polls>=2 && io==0x257 && (value&16)){
        tracing=0;
        if(records==161){
            if(lvl!=3 || Eregs_Out[0x54]!=0x8400) abort();
            exit(0);
        }
        if(!(Eregs_Out[0x55]&0x2000)) abort();
        next_record();
    }
    io=value=nw=0;
}
