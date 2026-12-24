"""Continue the checked YES prefix with complete inbound commands only."""
from pathlib import Path
import re
import sys

out = Path('build/initest-replay')


def extract(root):
    for name in ('console.log','wire'):
        if not (root/name).is_file():
            sys.exit(f'Missing YES capture {root/name}')
    bus = bytearray()
    replies = []
    previous = 0
    for line in (root/'wire').read_text().splitlines():
        stamp, direction, payload = line.split()
        now = int(stamp)
        data = bytes.fromhex(payload)
        if now < previous or not data:
            sys.exit('invalid wire record')
        if direction == 'bus-in':
            bus.extend(data)
        elif direction == 'bus-out':
            if len(replies) in (3,6) and now-previous < 90000000:
                sys.exit('Sense pacing missing')
            replies.append((len(bus),data))
        else:
            sys.exit('unexpected tag traffic')
        previous = now
    prefix = b''.join((out/name).read_bytes() for name in ('bus','next','write','chain','second'))
    for i in [*range(2,50,8),818,826,1346,1354]:
        bus[i+1:i+4] = prefix[i+1:i+4]
    if bus[:1874]!=prefix or len(bus)<=1874:
        sys.exit('different YES prefix or missing continuation')
    expected = [(n,bytes([2 if i in (2,5) else 12]))
                for i,n in enumerate([10,18,26,26,34,42,42,818,826,1346,1354,1874])]
    log = (root/'console.log').read_text(errors='replace')
    events = re.findall(r'1:0660: (?:CCW=.., CCW count=....|Release Lock OK|Sending CCW ..|write adpt\(\d+\) completed. Bytes sent: \d+)|0:0660 CHAN: stat .{4}, count .{4}',log)
    actual = [e.split(': ')[-1] for e in events]
    complete = replies[-1:] == [(len(bus),b"\x0c")]
    want = []
    pos = 42
    payloads = bytearray()
    while pos<len(bus):
        op = bus[pos]
        count = int.from_bytes(bus[pos+6:pos+8],'big')
        if pos+8>len(bus) or (pos>42 and (op not in (1,3,9) or
                bus[pos+4:pos+6]!=(b'\x60\0' if op!=3 else b'\x20\x40') or
                (count!=1 if op==3 else count!=((208 if pos<3162 else 264 if pos<16642 else 376) if op==9 else 512)))):
            sys.exit(f'invalid header at {pos}')
        want.extend([f'CCW={op:02X}, CCW count={count:04X}',f'Sending CCW {op:02X}','8'])
        pos += 8
        if op!=3:
            want.append(str(count))
            payloads.extend(bus[pos:pos+count])
            pos += count
        if pos>len(bus):
            sys.exit('truncated Write')
        if pos==len(bus) and not complete:
            break
        if pos>1874:
            expected.append((pos,b'\x0c'))
        want.extend(['Release Lock OK','stat 0C00, count 0000'])
        if op==3:
            want.append('stat 0C00, count 0000')
    if replies!=expected or actual[-len(want):]!=want:
        sys.exit('unexpected reply, release or CSW')
    dumps = re.findall(r'1:0660:WRITE : +[0-9]+: ([0-9A-F ]+)',log)
    if bytes.fromhex(''.join(dumps))!=payloads:
        sys.exit('console payload mismatch')
    (out/('handoff' if len(bus)>16642 else 'extended' if len(bus)>3682 else 'section-e' if len(bus)>3162 else 'more')).write_bytes(bus[1874:])
    (out/'limit').write_text(str(len(expected)+int(not complete)))
    print('Verified YES capture through',len(bus),'bytes and',len(expected),'responses')
    return bytes(bus)


if __name__=='__main__':
    bus = extract(Path(sys.argv[1]))
    if sys.argv[2:]==['handoff']:
        if len(bus)!=17026 or bus[16642]!=9 or bus[16650:]!=Path('build/load.bus').read_bytes()[330:706]:
            sys.exit('YES control program Write Break differs from NO load')
        print('376 control program bytes match the NO load')
