"""Audit R5 BSC records from dump.py. Require complete packet records."""
from pathlib import Path
import sys


def crc(data):
    reg = 0
    for byte in data:
        reg ^= byte
        for _ in range(8):
            reg = (reg >> 1) ^ (0xa001 if reg & 1 else 0)
    return reg.to_bytes(2,'little')


def decode(frame):
    frame = frame.lstrip(b'\xaa')
    if not frame.startswith(b'22') or frame[-1:] != b'\xff':
        raise ValueError('missing SYN or PAD')
    body = frame[2:-1]
    controls = {'37':'EOT','40407f7f2d':'general poll','404040402d':'specific poll',
                '606040402d':'select','1070':'ACK0','1061':'ACK1','107c':'RVI',
                '3d':'NAK','106b':'WACK'}
    if body.hex() in controls:
        return controls[body.hex()]
    if len(body)<5 or body[0] not in (1,2) or body[-3] not in (3,38):
        raise ValueError('unknown BSC record '+frame.hex())
    if crc(body[1:-2]) != body[-2:]:
        raise ValueError('BSC block check '+frame.hex())
    return ('SOH' if body[0]==1 else 'STX')+' '+body[1:-3].hex()


class TransparentMonitor:
    """Unselected EBCDIC 3271, GA23-0060-0 p. 5-3. Times in ms."""

    def __init__(self):
        self.deadline = None
        self.dle = False

    def feed(self, byte, now):
        """Return True when the byte is hidden from normal address recognition."""
        if self.deadline is not None and now >= self.deadline:
            self.deadline = None
            self.dle = False
        active = self.deadline is not None
        if self.dle:
            self.dle = False
            if active:
                if byte == 0x32:  # DLE SYN
                    self.deadline = now + 3000
                elif byte in (0x1f, 0x03, 0x26, 0x2d):  # ITB ETX ETB ENQ
                    self.deadline = None
            elif byte == 0x02:
                self.deadline = now + 3000
                return True
        elif byte == 0x10:
            self.dle = True
        return active or self.dle


def test_monitor():
    for end in (0x1f, 0x03, 0x26, 0x2d):
        monitor = TransparentMonitor()
        # Embedded EOT, selection, escaped DLE and bare ETX are data.
        for byte in bytes.fromhex('1002 37 606040402d 1010 03'):
            assert monitor.feed(byte, 0)
        assert monitor.feed(0x10, 2900)
        assert monitor.feed(0x32, 2901)
        assert monitor.feed(0x10, 4000)
        assert monitor.feed(end, 4001)
        assert not monitor.feed(0x60, 4002)
    monitor = TransparentMonitor()
    for byte in (0x10, 0x02):
        assert monitor.feed(byte, 0)
    assert monitor.feed(0x32, 2999)  # Bare SYN cannot maintain sync.
    assert not monitor.feed(0x60, 3000)


def test():
    test_monitor()
    assert crc(b'123456789') == bytes.fromhex('3dbb')
    good = bytes.fromhex('323202404003')
    good += crc(good[3:])+b'\xff'
    assert decode(good)=='STX 4040'
    for bad in (good[1:],good[:-1],good[:3]+b'X'+good[4:],good[:4]+good[-1:]):
        try:
            decode(bad)
        except ValueError:
            continue
        raise AssertionError('accepted malformed frame')


def extract():
    from packets import packets
    from hashlib import sha256
    root = Path('build/bsc23-7ly32ggQ')
    path = root/'all.pcap'
    if sha256(path.read_bytes()).hexdigest()!='4ed944af518df78ff28e298637c0779b5f78c28fabf7ad8ba1252b97b01c973c':
        raise ValueError('changed Enter capture')
    streams = {}
    with path.open('rb') as f:
        for a,b,_,data in packets(f):
            streams.setdefault((a,b),bytearray()).extend(data)
    bus = streams[53496,37051][84616:84730]
    reply = streams[37051,53496][1137:1245]
    # NCP report address on the connected branch, three 92-byte slots later.
    if reply[84:86]!=bytes.fromhex('3dae'):
        raise ValueError('report pointer')
    reply[84:86]=bytes.fromhex('3f1e')
    rx = streams[47042,37523][8:20]
    tx = streams[37523,47042][53:98]
    if decode(rx)!='STX 40407d4040' or not decode(tx).startswith('STX 27'):
        raise ValueError('BSC text')
    screen=streams[32711,37276][21:]
    if screen!=(root/'terminal.bin').read_bytes() or tx[4:-4]+b'\xff\xef'!=screen[39:]:
        raise ValueError('3271 screen')
    for ext,data in [('bus',bus),('reply',reply),('rx',rx),('tx',tx),('terminal',screen)]:
        Path('build/key23.'+ext).write_bytes(data)

if __name__=='__main__':
    test()
    for path in sys.argv[1:]:
        if path=='extract':
            extract()
            continue
        for row in Path(path).read_text().splitlines():
            time,src,dst,offset,data = row.split()
            if '37523' in (src,dst):
                print(time,'>' if src=='37523' else '<',offset,decode(bytes.fromhex(data)))
