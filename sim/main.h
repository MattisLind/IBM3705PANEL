int8 icw_scf[512],icw_pdf[512],icw_lcd[512],icw_pcf[512],icw_sdf[512],icw_Rflags[512],icw_pdf_reg[512],icw_pcf_nxt[512],shwlib;
uint16_t Sdbg_reg,Adbg_reg;
struct IO3705 adapters[MAXCHAN], *iobs[MAXCHAN];
struct CP3705 panel,*cp3705=&panel;
int CAready=1,abar,abar_int;
pthread_mutex_t icw_lock=PTHREAD_MUTEX_INITIALIZER;
void Get_ICW(int x){abort();}
int32 sim_interval=2000000,sim_int_char;
uint32 sim_brk_types,sim_brk_dflt,sim_brk_summ;
uint32 sim_brk_test(t_addr a,uint32 b){abort();}
t_stat get_yn(char*a,t_stat b){abort();}
t_stat sim_process_event(void){abort();}
t_stat fprint_sym(FILE*a,t_addr b,t_value*c,UNIT*d,int32 e){abort();}
int main(void){
 for(int i=0;i<MAXCHAN;i++){iobs[i]=adapters+i; panel.ABswitch[i]=i?-1:0;}
 pthread_mutex_init(&r77_lock,NULL); pthread_mutex_init(&r7f_lock,NULL);
 cpu_unit.capac=262144;
 cpu_reset(&cpu_dev);
 Eregs_Inp[0x58]=8; Eregs_Inp[0x55]=16; Eregs_Inp[0x53]=512; Eregs_Inp[0x76]=1024;
 cpu_boot(0,&cpu_dev);
 FILE *f=fopen("ros.bin","wb"); fwrite(M,1,512,f); fclose(f);
 logfile=fopen(getenv("CA_EVENT")?"event":"steps","w");
 sim_instr();
 printf("steps=%d wait=%d level=%d\n",steps,wait_state,lvl);
 return !wait_state;
}
