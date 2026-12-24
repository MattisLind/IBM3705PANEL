static FILE *logfile;
static int io,value,nw,writes[8],steps;
static void record_step(void){
 int k=0;
 while(k<55 && (opcode&optable[k].opmask)!=optable[k].opcode) k++;
 fprintf(logfile,"%05x %04x %.3s %x %x %x %x",saved_PC,opcode,k<55?optable[k].mnem:"???",lvl,Grp,CL_C[Grp],CL_Z[Grp]);
 for(int r=0;r<8;r++) fprintf(logfile," %05x",GR[r][Grp]);
 fprintf(logfile," %x %x %x",io,value,nw);
 for(int j=0;j<nw;j++) fprintf(logfile," %x",writes[j]);
 fprintf(logfile,"\n");
 if(io==0x257 && (value&128)){Eregs_Inp[0x55]|=0x800; Eregs_Out[0x55]|=0x3000; Eregs_Inp[0x77]|=8; CA1_IS_req_L3=ON;}
 io=value=nw=0;
 if(++steps==1000) exit(3);
 static int polls;
 if(saved_PC==0x174 && ++polls==2){
    if(!getenv("CA_EVENT")) exit(0);
    Eregs_Inp[0x77]|=8;
    CA1_IS_req_L3=ON;
 }
 if(polls==2 && saved_PC==0x172) exit(0);
}
