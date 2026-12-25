"""Inspect bounded IBM-3278-2 records from the unauthenticated lab."""
from pathlib import Path
import sys


def screens(stream):
    # Pinned i3274 omits IAC doubling in precisely this WSF Query.
    stream = stream.replace(bytes.fromhex('f3000501ff02ffef'),
                            bytes.fromhex('f3000501ffff02ffef'))
    buf = bytearray(1920)
    fields = {}
    cursor = 0
    data = iter(stream)
    record = bytearray()
    for b in data:
        if b != 255:
            record.append(b)
            continue
        escape = next(data, None)
        if escape == 255:
            record.append(255)
            continue
        if escape != 239 or len(record) < 2:
            raise ValueError('bad TN3270 record')
        if record == bytes.fromhex('f3000501ff02'):
            record.clear()
            continue
        cmd, wcc = record[:2]
        if cmd in (0xf5, 0x7e):
            buf[:] = bytes(1920)
            fields.clear()
            cursor = 0
        elif cmd != 0xf1:
            raise ValueError(hex(cmd))
        pos = cursor
        orders = iter(record[2:])
        for byte in orders:
            if byte in (0x11,0x3c):
                a, b = next(orders), next(orders)
                target = (a & 63)*64+(b & 63) if a & 192 else a*256+b
                if target >= len(buf):
                    raise ValueError('SBA')
                if byte == 0x3c:
                    fill = next(orders)
                    if fill:
                        raise ValueError('unsupported RA fill')
                    for _ in range((target-pos)%1920 or 1920):
                        fields.pop(pos,None)
                        buf[pos]=fill
                        pos=(pos+1)%1920
                pos=target
                continue
            if byte == 0x13:
                cursor = pos
                continue
            if byte == 0x1d:
                fields[pos] = next(orders)
                byte = 0
            elif byte and byte < 64:
                raise ValueError(f'unsupported order {byte:02x}')
            else:
                fields.pop(pos, None)
            buf[pos] = byte
            pos = (pos+1) % len(buf)
        yield cursor, fields.copy(), buf.replace(b'\0', b'@').decode('cp037')
        record.clear()
    if record:
        raise ValueError('truncated record')


if __name__ == '__main__':
    for cursor, fields, screen in screens(Path(sys.argv[1]).read_bytes()):
        print('cursor', cursor, 'fields', fields)
        for i in range(0,1920,80):
            if screen[i:i+80].strip():
                print(i//80, screen[i:i+80].rstrip())


CLEAR = bytes.fromhex('6dffef')
SYSREQ = (bytes.fromhex('016c6102') +
          'LOGON APPLID(TSO) LOGMODE(MHP3278E)'.encode('cp037') +
          bytes.fromhex('ffef'))
QUERY = bytes.fromhex('f3000501ff02ffef')
# s3270 3.6ga9, model 3278-2, non-TN3270E. Already Telnet framed.
QUERY_REPLY = bytes.fromhex(
    '88000e81808081848586878895a1a60017818101000050001801000a02e50002'
    '006f090c07800008818400078000001b81858200090c000000000700100002b9'
    '00250110f103c3013600168186000800f4f100f200f300f400f500f600f70000'
    '0f81870500f0f1f1f2f2f4f4f8f800078188000102000c819500001000100001'
    '01001281a1000000000000000006a7f3f2f7f0001181a600000b010000500018'
    '00500018ffef')


def reference():
    """Unauthenticated R5 run only. Never accept arbitrary terminal input."""
    import re
    import time
    from terminal20 import connect
    with connect() as sock, open('terminal.bin','xb') as log:
        deadline = time.monotonic()+110
        while not re.search(rb'IST093I +T16A20A1 +ACTIVE', Path('console.log').read_bytes()):
            if time.monotonic()>deadline:
                raise TimeoutError('ACTLU')
            time.sleep(.1)
        time.sleep(2)
        sock.sendall(CLEAR)
        time.sleep(3)
        sock.sendall(SYSREQ)
        sock.settimeout(35)
        data = bytearray()
        while len(data)<136:
            chunk = sock.recv(136-len(data))
            if not chunk:
                raise EOFError('short terminal session')
            log.write(chunk)
            log.flush()
            previous = len(data)
            data.extend(chunk)
            if previous < 92 <= len(data):
                if data[84:92]!=QUERY:
                    raise ValueError('unexpected Query')
                sock.sendall(QUERY_REPLY)
        cursor,fields,screen = list(screens(data))[-1]
        if cursor!=80 or fields.get(25)!=64 or 'IKJ56700A ENTER USERID' not in screen:
            raise ValueError('missing TSO prompt')
        time.sleep(45)
