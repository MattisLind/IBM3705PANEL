"""Verify the guest CSW and ordered duplex transcript before exporting replay input."""
from pathlib import Path
import re
import sys


def extract(root, complete=False, service=False, second=False):
    for name in ('console.log','wire'):
        if not (root/name).is_file():
            sys.exit(f'Missing YES capture {root/name}')
    out = Path('build/initest-replay')
    bus = bytearray()
    reply = bytearray()
    limits = [10,18,26,26,34,42,42,818,826,1346,1354]
    previous = 0
    for line in (root/'wire').read_text().splitlines():
        stamp, direction, payload = line.split()
        now = int(stamp)
        data = bytes.fromhex(payload)
        if now < previous or not data:
            sys.exit('Invalid wire record')
        if direction=='bus-in':
            bus.extend(data)
        elif direction=='bus-out':
            if len(data)!=1 or len(reply)>=len(limits) or len(bus)!=limits[len(reply)]:
                sys.exit('Unexpected reply boundary')
            if len(reply) in (3,6) and now-previous<90000000:
                sys.exit('Sense pacing missing')
            reply.extend(data)
        else:
            sys.exit('Unexpected tag or wire direction')
        previous = now
    if reply!=bytes.fromhex('0c0c020c0c020c0c' + ('0c0c0c' if second else '0c0c' if service else '0c' if complete else '')):
        sys.exit('Missing normal IPL reply')
    prefix = (out/'bus').read_bytes()
    if (bus[:2]!=prefix[:2] or bus[50:818]!=prefix[50:] or
            any(bus[i]!=prefix[i] or bus[i+4:i+8]!=prefix[i+4:i+8] for i in range(2,50,8))):
        sys.exit('Different INITEST prefix')
    log = (root/'console.log').read_text(errors='replace')
    if bus[818]!=3 or bus[822:826]!=bytes.fromhex('20400001') or (not complete and len(bus)!=826):
        sys.exit('Expected chained 03 after IPL')
    check_log(log, complete, service, second)
    if complete:
        if second:
            if len(bus)!=1874 or bus[1354]!=1 or bus[1358:1362]!=bytes.fromhex('60000200'):
                sys.exit('Expected second Write')
            block=bus[1354:]
            del bus[1354:]
        if service:
            if len(bus)!=1354 or bus[1346]!=3 or bus[1350:]!=bytes.fromhex('20400001'):
                sys.exit('Expected chained 03 after Write')
            chain=bus[1346:]
            del bus[1346:]
        stream=bus+chain+block if second else bus
        if len(bus)!=1346 or bus[826]!=1 or bus[830:834]!=bytes.fromhex('60000200'):
            sys.exit('Expected Write 01 count 0200')
        writes = re.findall(r'1:0660:WRITE : +([0-9]+): ([0-9A-F ]+)',log)
        for start,size in [(50,768),(834,512)]+([(1362,512)] if second else []):
            for offset in range(0,size,16):
                if not writes:
                    sys.exit('Missing Write dump')
                index, row = writes.pop(0)
                if int(index)!=offset or bytes.fromhex(row)!=stream[start+offset:start+offset+16]:
                    sys.exit('Console and wire Write data disagree')
        if writes:
            sys.exit('Unexpected Write data')
        if second: (out/'second').write_bytes(block)
        if service: (out/'chain').write_bytes(chain)
        (out/'write').write_bytes(bus[826:])
        print('Verified chained 03, CSW 0C00 residual 0000 and 512-byte Write')
        return
    (out/'next').write_bytes(bus[818:])


def check_log(log, complete, service, second):
    events = re.findall(r'1:0660: (?:CCW=.., CCW count=....|Release Lock OK|Sending CCW ..|write adpt\(\d+\) completed. Bytes sent: \d+)|0:0660 CHAN: stat .{4}, count .{4}',log)
    actual = [e.split(': ')[-1] for e in events]
    expected = ['CCW=05, CCW count=0300','Sending CCW 05','8','768','Release Lock OK',
                'stat 0C00, count 0000','CCW=03, CCW count=0001','Sending CCW 03','8']
    if complete:
        expected.extend(['Release Lock OK','stat 0C00, count 0000','stat 0C00, count 0000',
                         'CCW=01, CCW count=0200','Sending CCW 01','8','512'])
        if not re.search(r'HHC01316I 0:0660 CHAN: stat 0C00, count 0000, ccw [0-9A-F]{6}\s+'
                         r'HHC01315I 0:0660 CHAN: ccw 01[0-9A-F]{6} 60000200',log):
            sys.exit('Missing guest CSW before Write')
    if service:
        expected.extend(['Release Lock OK','stat 0C00, count 0000','CCW=03, CCW count=0001','Sending CCW 03','8'])
    if second:
        expected.extend(['Release Lock OK','stat 0C00, count 0000','stat 0C00, count 0000',
                         'CCW=01, CCW count=0200','Sending CCW 01','8','512'])
    if actual[-len(expected):]!=expected:
        sys.exit(f'Unexpected Hercules IPL sequence {actual[-len(expected):]}')


if __name__=='__main__':
    mode=sys.argv[2] if len(sys.argv)>2 else ''
    extract(Path(sys.argv[1]), bool(mode), mode in ('service','second'), mode=='second')
