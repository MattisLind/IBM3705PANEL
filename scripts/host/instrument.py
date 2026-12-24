"""Log the first post-poll instructions without tracing an infinite spin loop."""
from pathlib import Path
p=Path("I3705/i3705_cpu.c")
s=p.read_text()
pos=s.index('}  // end while (reason')
p.write_text(s[:pos]+'''
   static int logging=0, lines=0;
   if(saved_PC==0x176) logging=1;
   if(logging && (saved_PC<0x194 || saved_PC>=0x1a0 || (Eregs_Inp[0x77]&8)) && lines<128) {
      ++lines;
      fprintf(trace,"PC %05X op %04X level %d next %05X R1 %05X R3 %05X R5 %05X R7 %05X IN77 %04X OUT57 %04X OUT54 %04X\\n",
         saved_PC,opcode,lvl,GR[0][Grp],GR[1][Grp],GR[3][Grp],GR[5][Grp],GR[7][Grp],
         Eregs_Inp[0x77],Eregs_Out[0x57],Eregs_Out[0x54]);
      fflush(trace);
   }
''' +s[pos:])
p=Path("I3705/i3705_chan_T2.c")
s=p.read_text().replace('Adbg_reg = 0x00;', 'Adbg_reg = 0x01;')
idx=s.index('iob->bufferl = iob->bufferl - wdcnttmp;')
p.write_text(s[:idx]+'''
                  if(ccw.code==5) {
                     FILE *image=fopen("after-05.bin","wb");
                     fwrite(M,1,262144,image);
                     fclose(image);
                  }
                  '''+s[idx:])
