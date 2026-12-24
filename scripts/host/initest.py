"""Extract the first genuine INITEST IPL. Keep generated data under build/."""
from pathlib import Path
import re
import sys
from packets import streams_for

root = Path(sys.argv[1])
out = Path('build/initest-replay')
out.mkdir(exist_ok=True)
for name in ['r5.log','trace.log','channel.pcap','after-05.bin','console.log']:
    if not (root/name).is_file():
        sys.exit(f'Missing {root/name}. Supply the isolated INITEST=YES R5 capture.')
# SIMH at EOF can repeat its prompt indefinitely after a hard stop.
with (root/'r5.log').open() as f:
    log = f.read(4096)
bus, reply = streams_for(root,log)
if ('Simulation stopped IAR=004F2' not in log or
        'CCW=05, CCW count=0300' not in (root/'console.log').read_text(errors='replace')):
    sys.exit('Expected the R5 INITEST stop at 004F2')
if (bus[:2]!=bytes.fromhex('0660') or len(bus)<818 or
        bus[2:50:8]!=bytes([3,3,4,3,4,5]) or
        any(bus[i+6:i+8]!=bytes([0,1]) for i in range(2,42,8)) or
        bus[48:50]!=bytes([3,0]) or
        bus[50:818]!=(root/'after-05.bin').read_bytes()[1024:1792] or
        reply[:8]!=bytes.fromhex('0c0c020c0c020c0d')):
    sys.exit('Unexpected INITEST channel prefix or DMA image')
steps=[]
for line in (root/'trace.log').read_text().splitlines():
    if line.startswith('PC ') and int(line.split()[1],16)>=0x400:
        steps.append(' '.join(line.split()[1:16:2]))
if len(steps)!=75 or not steps[-1].startswith('005DC '):
    sys.exit('Expected 75 captured test retirements ending at 005DC')
stop=re.search(r'Lvl=1 Grp=0 \| ([0-9A-F ]+)\| C=(\d) Z=(\d)',log)
if not stop or len(stop[1].split())!=8:
    sys.exit('Missing R5 hard-stop registers')
(out/'steps').write_text('\n'.join(steps)+'\n'+' '.join(stop.groups())+'\n')
(out/'bus').write_bytes(bus[:818])
(out/'reply').write_bytes(reply[:8])
