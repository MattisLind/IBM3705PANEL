"""Bound the 3271 experiment to the three recorded pre-authentication keys."""
from hashlib import sha256
from pathlib import Path
from bsc23 import decode
from packets import packets
from tso20 import screens

ROOT = Path('build/bsc23-ahZCshZ9')
KEYS = [bytes.fromhex(s) for s in ('7d40c5d3d6c7d6d5ffef','6cffef','7dc2e511c260d3d6c7d6d5ffef')]


def extract():
    source = ROOT/'all.pcap'
    if sha256(source.read_bytes()).hexdigest() != 'ed0e181a9876a76444d2d47b3f64fe1bf5708906d270bda9af86e3fd6d7c1eec':
        raise ValueError('changed BSC reference')
    streams = {}
    base = {}
    turns = []
    with source.open('rb') as f:
        for a,b,seq,data in packets(f):
            if not data or not {a,b}.intersection((37051,37523,32711)):
                continue
            buf=streams.setdefault((a,b),bytearray())
            if seq-base.setdefault((a,b),seq)!=len(buf):
                raise ValueError('TCP discontinuity')
            buf.extend(data)
            if a==37523:
                decode(data)
                turns.append([b'\xaa'+data,b''])
            if b==37523:
                decode(data)
                if turns[-1][1]:
                    raise ValueError('duplicate controller frame')
                turns[-1][1]=data
    bus=streams[37618,37051][84616:85578]
    reply=streams[37051,37618][1137:1997]
    display=streams[32711,60642][21:]
    if streams[60642,32711][31:]!=b''.join(KEYS) or display!=(ROOT/'terminal.bin').read_bytes():
        raise ValueError('TN3270 stream')
    final=list(screens(display))[-1]
    if final!=(80,{1919:64,0:200,25:64},' IKJ56700A ENTER USERID -'.ljust(1920)):
        raise ValueError('unexpected prompt')
    outputs=[q[5:-4]+b'\xff\xef' for q,r in turns if q[3]==2]
    inputs=[r[5:-4]+b'\xff\xef' for q,r in turns if r[2:3]==b'\x02']
    if b''.join(outputs)!=display[39:] or inputs!=KEYS:
        raise ValueError('3271 translation')
    # Connected NCP pool addresses. Keep all other PIU and status bytes.
    for offset,old,new in POINTERS:
        if int.from_bytes(reply[offset:offset+2],'big')!=old:
            raise ValueError('unexpected report address')
        reply[offset:offset+2]=new.to_bytes(2,'big')
    def pack(data):
        return bytes([len(data)])+data
    idle=bytes.fromhex('aa323240407f7f2dff'),bytes.fromhex('323237ff')
    records=b''.join(pack(q)+pack(r) for q,r in turns if (q,r)!=idle and (q!=idle[0] or r))
    for ext,data in [('bus',bus),('reply',reply),('terminal',display),('turns',records)]:
        Path('build/tso23.'+ext).write_bytes(data)


POINTERS = [
    (89, 0x3dae, 0x3f1e),
    (300, 0x3f1e, 0x4426),
    (455, 0x4426, 0x44de),
    (508, 0x44de, 0x4596),
    (558, 0x4a9e, 0x49e6),
    (614, 0x4596, 0x464e),
    (667, 0x45f2, 0x46aa),
    (720, 0x464e, 0x4706),
    (770, 0x4cc6, 0x4c0e),
    (836, 0x46aa, 0x4762),
]
if __name__=='__main__':
    extract()
