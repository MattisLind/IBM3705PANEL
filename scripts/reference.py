from pathlib import Path
import subprocess as sp
import hashlib, re, os
root=Path('build/r5')
rev='73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4'
if not root.exists():
    sp.run(['git','clone','https://github.com/snhstq/IBM3705_R5',root],check=True)
    sp.run(['git','-C',root,'checkout',rev],check=True)
assert sp.check_output(['git','-C',root,'rev-parse','HEAD']).decode().strip()==rev
sp.run(['git','-C',root,'diff','--exit-code','HEAD'],check=True)
cpu=(root/'I3705/i3705_cpu.c').read_text()
sys=(root/'I3705/i3705_sys.c').read_text()
table=sys[sys.index('struct opdef optable'):].split('};')[0]+'};'
# Move GNU nested function to file scope for Clang.
crc=cpu[cpu.index('unsigned short calculateBSCCrcChar'):cpu.index('int32 i, j, w_byte')]
cpu=crc+cpu.replace(crc,'')
# Upstream GetMem falls through on a bad address. Trap instead of reading past RAM.
cpu=cpu.replace('if (addr > MEMSIZE) {','if (addr < 0 || addr >= MEMSIZE) { abort();')

cpu=cpu.replace('t_stat sim_instr (void) {',table+'\n#include "../sim/hooks.h"\nt_stat sim_instr (void) {')
cpu=cpu.replace('}  // end while (reason','record_step();\n}  // end while (reason')
cpu=cpu.replace('usleep(1000);                            // Get some rest...', 'return 0;')
cpu=cpu.replace('GR[Rfld][Grp] = Eregs_Inp[Efld];','io=0x100|Efld; value=Eregs_Inp[Efld]; GR[Rfld][Grp] = value;')
cpu=cpu.replace('Eregs_Out[Efld] = GR[Rfld][Grp];','io=0x200|Efld; value=GR[Rfld][Grp]; Eregs_Out[Efld] = value;')
cpu=cpu.replace('int32 PutMem(int32 addr, int32 data)\n{','int32 PutMem(int32 addr, int32 data)\n{\n if(logfile) writes[nw++]=(addr<<8)|(data&255);')
Path('build/ref.c').write_text(cpu+'\n#include "../sim/main.h"\n')
sp.run('cc -Wno-parentheses -I r5 -I r5/I3705 ref.c -o ref'.split(),cwd='build',check=True)
env=os.environ.copy()
env.pop('CA_EVENT',None)
sp.run(['./ref'],cwd='build',env=env,timeout=10,check=True)
rom=Path('build/ros.bin').read_bytes()
assert rom==bytes.fromhex(''.join(re.findall(r'\\x(..)',cpu.split('char maxiROS[]')[1].split('};')[0])))[:512]
assert hashlib.sha256(rom).hexdigest()=='77020b056235d680978a318771d873ef529362c42cb78efa3de84134f89422d0'
print('maxiROS SHA256',hashlib.sha256(rom).hexdigest())
Path('build/ros.hex').write_text(''.join(rom[i:i+2].hex()+'\n' for i in range(0,512,2)))
sp.run(['./ref'],cwd='build',env=dict(os.environ,CA_EVENT='1'),timeout=10,check=True)
steps=Path('build/steps').read_bytes()
assert hashlib.sha256(steps).hexdigest()=='d235801e49296b64050d33794f26a658b3f81aadd588c085bfa216400b9659af'
event=Path('build/event').read_bytes()
assert event.startswith(steps) and event.splitlines()[-1].split()[7]==b'00176'
