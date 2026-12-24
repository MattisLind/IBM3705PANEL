"""Cross-check the post-load R5 channel assignment before exporting it."""
from pathlib import Path
import re
from packets import streams_for

root=Path('build/host/ncp')
for name in ('channel.pcap','r5.log','trace_A.log'):
    if not (root/name).is_file():
        raise SystemExit(f'Missing assignment prerequisite {root/name}')
bus,reply,tag_in,tag_out=streams_for(root,(root/'r5.log').read_text(),tags=True)
log=(root/'trace_A.log').read_text().split('Channel Command: 31,',1)[1]
record=re.search(r'Record length: 16  \(hex\)\s+((?:[0-9A-F]{2}\s+){22})',log)
if not record or bytes.fromhex(record[1])!=bus[83782:83804]:
    raise SystemExit('Assignment Write differs from R5 record')
for pos,op,fields in [(83766,49,'60000001'),(83774,9,'60400016'),(83804,3,'40400001'),
                      (83812,50,'60400001'),(83820,2,'60400fb0')]:
    if bus[pos]!=op or bus[pos+4:pos+8]!=bytes.fromhex(fields):
        raise SystemExit(f'Assignment CCW mismatch at {pos}')
if reply[328:332]!=bytes.fromhex('0c4c0c0c') or 'INCWAR 5850, CW 9139 3792' not in log:
    raise SystemExit('Assignment reply or CW mismatch')
print('R5 tag bytes in full capture',len(tag_in),len(tag_out))
Path('build/assignment.bus').write_bytes(bus[83774:83828])
Path('build/assignment.reply').write_bytes(reply[328:332])
if (len(bus)<84231 or len(reply)<887 or tag_in or tag_out[:6]!=bytes([128])*6
        or bus[84162]!=49 or reply[837]!=13 or bus[84223]!=0x51 or reply[886]!=13):
    raise SystemExit('Missing activation traffic')
Path('build/activation.bus').write_bytes(bus[83774:84231])
Path('build/activation.reply').write_bytes(reply[328:887])
Path('build/activation.tag').write_bytes(tag_out[:6])

if len(bus)<84450 or bus[84408]!=49 or len(reply)<1113 or tag_out[:10]!=bytes([128])*10:
    raise SystemExit('Missing continuation traffic')
Path('build/continuation.bus').write_bytes(bus[83774:84450])
Path('build/continuation.reply').write_bytes(reply[328:1113])
Path('build/continuation.tag').write_bytes(tag_out[:10])
