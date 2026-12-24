"""Check the channel capture, the transferred bytes and the R5 execution path."""
from pathlib import Path
import re
import sys
from packets import streams_for

mode=sys.argv[1]
root=Path("build/host")/mode
console=(root/"console.log").read_text(errors="replace")
r5=(root/"r5.log").read_text()
assert "Connected to device 0660" in r5
assert "Hercules shutdown complete" in console
assert "0 packets dropped by kernel" in (root/"capture.log").read_text()
bus,reply=streams_for(root,r5)
assert bus[:2]==bytes.fromhex('0660')
if mode=='ncp':
    assert (root/'loader.sha256').read_text().split()[0]=='07c1a2fec7d7853506eba4dcf816cf71ba5d72491013b4cbc0c94bca47aae9be'
    members=(root/'LINKLIB.members').read_text().lower().split()
    assert 'account' in members and 'ifloadrn' not in members
    assert 'SYS1.SSPLIB' in (root/'LNKLST00').read_text()
    assert 'NCPSSP,0,2,3350' in (root/'VATLST00').read_text()
    spool=(root/'prt/prt00e.txt').read_text(errors='replace')
    for step in ('STAGE1','CARDS'):
        assert f'IEF142I N16AGEN {step} - STEP WAS EXECUTED - COND CODE 0000' in spool
    codes=re.findall(r'IEF142I N16ALNK S(\d+) - STEP WAS EXECUTED - COND CODE (\d+)',spool)
    assert [int(i) for i,rc in codes]==list(range(1,18))
    assert all(rc in ('0000','0004') for i,rc in codes)
    # No outbound data for the initial test and sense commands.
    assert bus[2:50:8]==bytes.fromhex('03 03 04 03 04 05')
    assert reply.startswith(bytes.fromhex('0c 0c 02 0c 0c 02 0c 0c'))
    assert bus[46:50]==bytes.fromhex('60 40 01 08')
    module=bus[50:50+264]
    assert module[:8]==bytes.fromhex('01 00 01 08 ba 00 04 12')
    assert module==(root/'after-05.bin').read_bytes()[0x400:0x508]
    trace=(root/'trace.log').read_text()
    assert trace.index('PC 001EE op 1007 level 1 next 00404') < trace.index('PC 00404 op BA00 level 1 next 00412')
    assert re.search(r'IST270I +370X N16A +NOW LOADED WITH LOADMOD N16A',console)
    assert re.search(r'IST093I +N16A +ACTIVE',console)
    assert re.search(r'IST077I .*ERROR CT= 00000000 CUA= 660',console)
    print('SSP IFLOADRN verified, N16A active on 0660, 264 IPL bytes match RAM, entry 0404')
elif mode=='smoke':
    module=bytes.fromhex('A803000E11C8800C51445774A803')
    # The R5 device module leaves the CCW address uninitialized.
    assert bus[2]==5 and bus[6:10]==bytes.fromhex('0000000e')
    assert bus[10:]==module and reply==b'\x0c'
    assert (root/'after-05.bin').read_bytes()[0x400:0x40e]==module
    trace=(root/'trace.log').read_text()
    assert 'PC 001EE op 1007 level 1 next 00404' in trace
    assert 'PC 0040C op A803 level 1 next 0040C' in trace
    print('0660 Write IPL verified: 14 bytes at 0400, entry 0404, loop 040C, status 0C')
else:
    assert re.search(r'660 +3705 +O\b',console)
    assert re.search(r'244 +3350 +O +NCPSSP',console)
    assert bus[2]==3
    assert 'IST020I' in console and 'VTAM INITIALIZATION COMPLETE' in console
    assert len(bus[2:])%8==0
    commands=bus[2::8]
    print('MVS device 0660 commands:',commands.hex(' '),'status:',reply.hex(' '))
    assert 5 not in commands, 'Expected simulated TK4- loader baseline, inspect any new Write IPL'
    print('MVS IPL verified: 660 and NCPSSP online, CCW 03 captured')
    spool=(root/'prt/prt00e.txt').read_text(errors='replace')
    for step in ('STAGE1','CARDS'):
        assert f'IEF142I GEN3705 {step} - STEP WAS EXECUTED - COND CODE 0000' in spool
    deck=spool[spool.index("//NCPGEN0 JOB 1,'NCP SYSGEN'"):]
    deck=deck[:deck.index(' NAME N16A(R)\n/*')+len(' NAME N16A(R)\n/*')]
    assert re.findall(r'^//S(\d+) EXEC ',deck,re.M)==[str(i) for i in range(1,18)]
    (root/'n16a-stage1.listing').write_text(deck+'\n')
    print('N16A stage 1 verified: CWAX00 and IEBGENER RC 0000, S1 through S17')
