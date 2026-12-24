"""Extract the selected channel prefix and synchronized retirements into ignored build/."""
from pathlib import Path
import sys, re
from packets import streams_for

mode = sys.argv[1]
profile = 'ncp' if mode in ('break','write','write2','write3','load') else mode
root = Path('build/host') / profile
for name in ('channel.pcap','after-05.bin','trace.log','trace_A.log','r5.log'):
    if not (root/name).is_file():
        sys.exit(f'Missing {root/name}. Supply a local {profile} R5 reference capture.')
bus,reply = streams_for(root,(root/'r5.log').read_text())
assert bus[:2] == bytes.fromhex('0660')
end = 2
expected = bytearray()
for op in ([3,3,4,3,4,5] if profile=='ncp' else [5]):
    header = bus[end:end+8]
    assert len(header)==8 and header[0]==op
    end += 8
    count = int.from_bytes(header[6:],'big')
    if mode=='load':
        flags={2:0x2000,10:0x3000,18:0x6000,26:0x2040,34:0x6000,42:0x6040}
        if int.from_bytes(header[4:6],'big')!=flags[end-8]:
            sys.exit(f'Initial CCW flags mismatch at {end-8}')
    if op==5:
        assert header[4:]==bytes.fromhex('60400108' if profile=='ncp' else '0000000e')
        module = bus[end:end+count]
        end += count
        assert len(module)==count
        if profile=='ncp':
            assert module[:8]==bytes.fromhex('01000108ba000412')
        else:
            assert module==bytes.fromhex('a803000e11c8800c51445774a803')
    else:
        assert count==1
        if op==4:
            expected.append(2)
    expected.append(12)
def load_manifest(bus,reply,trace,end,prefix):
    """Match every load record against both the R5 dump and its CW fetches."""
    expected=bytearray(prefix)
    records=iter(re.findall(r'Record length: ([0-9A-Fa-f]+).*?\s+((?:[0-9A-F]{2}\s+)+)',trace))
    words=iter(re.findall(r'INCWAR (\w+), CW (\w+) (\w+)',trace))
    manifest=[]
    def record(offset,n,segments):
        size,data=next(records,("0",""))
        if int(size,16)!=n or bytes.fromhex(data)!=bus[offset:offset+n]:
            raise ValueError(f'R5 payload mismatch at {offset}')
        for address,high,low in segments:
            cw=tuple(int(x,16) for x in next(words,()))
            if cw!=(address,high,low):
                raise ValueError(f'R5 CW mismatch at {offset}')
            manifest.append('%x %x %x %x' % (offset,*cw))
    record(50,264,[(0x1fa,0x8ff8,0x400)])
    def header(op,fields):
        nonlocal end
        h=bus[end:end+8]
        if len(h)!=8 or h[0]!=op or h[4:]!=bytes.fromhex(fields):
            raise ValueError(f'Expected {op:02X} {fields} at bus offset {end}')
        end+=8
    for i in range(-1,159):
        header(3,'20400001')
        expected.append(12)
        if i==-1:
            op,n,cws=9,376,[(0x40c,0x8801,0xfe88)]
        elif i==158:
            op,n,cws=1,4,[(0x400,0x8010,0x408)]
        else:
            op,n=(9,128) if i==157 else (1,512)
            cws=[(0x400,0x8800+(i>>7),(512*i)&65535)]
            if i==2:
                cws=[(0x400,0x90a1,0xffd8),(0x404,0x8760,0x428)]
        header(op,f'6000{n:04x}')
        record(end,n,cws)
        end+=n
        expected.append(0x8c if i==158 else 12)
    header(0x31,'60000001')
    assert end==83774 and len(expected)==328 and not list(words) and not list(records)
    if not reply.startswith(expected):
        bad=next(i for i,x in enumerate(expected) if reply[i:i+1]!=bytes([x]))
        raise ValueError(f'Channel status mismatch at reply {bad}')
    return end,expected,manifest


if mode=='load':
    trace=(root/'trace_A.log').read_text().split('Channel Command: 31,')[0]
    try:
        boundary,statuses,manifest=load_manifest(bus,reply,trace,end,expected)
    except ValueError as error:
        sys.exit(str(error))
    # Mutations are in memory. Never change the pcap, adapter log or live disks.
    damaged=bytearray(bus)
    damaged[83090]^=1
    bad_status=bytearray(reply)
    bad_status[327]=12
    for name,data,status in (
            ('corrupt block',damaged,reply),
            ('missing block',bus[:83074]+bus[83602:],reply),
            ('duplicate block',bus[:83602]+bus[83074:],reply),
            ('reordered blocks',bus[:82546]+bus[83074:83602]+bus[82546:83074]+bus[83602:],reply),
            ('short record',bus[:83765],reply),
            ('wrong attention',bus,bad_status)):
        try:
            load_manifest(data,status,trace,end,expected)
        except ValueError:
            continue
        sys.exit(f'Accepted {name}')
    end,expected=boundary,statuses
    Path('build/load.cw').write_text('\n'.join(manifest)+'\n')
elif mode in ('break','write','write2','write3'):
    tail = [(3,'20400001'),(9,'60000178'),(3,'20400001'),(1,'60000200')]
    for _ in range({'break':0,'write':1,'write2':2,'write3':3}[mode]):
        tail += [(3,'20400001'),(1,'60000200')]
    for index,(op,fields) in enumerate(tail):
        header = bus[end:end+8]
        assert len(header)==8 and header[0]==op and header[4:]==bytes.fromhex(fields)
        end += 8
        if index==len(tail)-1:
            break  # boundary header only
        if op in (9,1):
            end += int.from_bytes(header[6:],'big')
        expected.append(12)
if not reply.startswith(expected):
    sys.exit('Channel status mismatch at reply '+str(next(i for i,x in enumerate(expected) if reply[i:i+1]!=bytes([x]))))
ram = (root/'after-05.bin').read_bytes()[0x400:0x400+count]
assert ram==module
with (root/'trace_A.log').open() as f:
    log = f.read(32768)
    assert 'INCWAR 01FA, CW 8FF8 0400' in log
    if mode in ('break','write','write2','write3','load'):
        assert 'INCWAR 040C, CW 8801 FE88' in log
    if mode in ('write','write2','write3'):
        first = log.index('INCWAR 0400, CW 8800 0000')
        second = log.index('INCWAR 0400, CW 8800 0200',first)
        if mode in ('write2','write3'):
            third = log.index('INCWAR 0400, CW 90A1 FFD8',second)
            split = log.index('INCWAR 0404, CW 8760 0428',third)
            if mode=='write3':
                assert 'INCWAR 0400, CW 8800 0600' in log[split:]
prefix = Path('build')/mode
prefix.with_suffix('.bus').write_bytes(bus[:end])
prefix.with_suffix('.ram').write_bytes(ram)
prefix.with_suffix('.reply').write_bytes(reply[:len(expected)])
with (root/'trace.log').open() as f, prefix.with_suffix('.steps').open('w') as out:
    for line in f:
        if not line.startswith('PC '):
            continue
        fields=line.split()
        pc=int(fields[1],16)
        if 0x194<=pc<0x1a0:
            continue  # asynchronous data wait
        print(*fields[1:18:2],file=out)
        if pc==(0x40c if mode=='smoke' else 0x464):
            break
    else:
        sys.exit('Incomplete R5 retirement trace')

if mode=='load':
    # Reuse the pinned, instrumented CPU built by make reference. Keep its
    # boot outputs and the additional scheduled trace separate from captures.
    import subprocess
    work=Path('build/load-r5')
    work.mkdir(exist_ok=True)
    source=Path('build/ref.c').read_text().replace('#include "../sim/hooks.h"',
                                                   '#include "../../sim/load_hooks.h"')
    # MLM vol 1 p105. R5 LOR tests a stale Rfld after decoding R1fld.
    a=source.index('case (0x00F8):')
    b=source.index('case (0x0040):',a)
    lor=source[a:b]
    assert lor.count('if (Rfld == 0)')==1
    source=source[:a]+lor.replace('if (Rfld == 0)','if (R1fld == 0)')+source[b:]
    main=Path('sim/main.h').read_text().replace('262144','131072').replace(' sim_instr();','''
 bus=fopen("../load.bus","rb");
 words=fopen("../load.cw","r");
 if(!bus || !words || !logfile) abort();
 sim_instr();
 abort();''')
    (work/'cpu.c').write_text(source.replace('#include "../sim/main.h"',main))
    subprocess.run('cc -Wno-parentheses -I ../r5 -I ../r5/I3705 cpu.c -o cpu'.split(),
                   cwd=work,check=True)
    subprocess.run(['./cpu'],cwd=work,timeout=30,check=True,env={})
