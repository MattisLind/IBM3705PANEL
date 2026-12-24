"""Read-only search for IBM IFT names in a disposable guest's CCKD tracks."""
import bz2
from collections import Counter
from pathlib import Path
import re
import struct
import sys
import zlib


def tracks(path):
    data = path.read_bytes()
    if data[:8] != b'CKD_C370' or data[515] & 2:
        raise ValueError(f'Expected little-endian compressed CKD image at {path}')
    for k in range(struct.unpack_from('<I',data,516)[0]):
        table, = struct.unpack_from('<I',data,1024+4*k)
        if not table:
            continue
        for j in range(256):
            pos,size = struct.unpack_from('<IH',data,table+8*j)
            if pos:
                raw = data[pos:pos+size]
                yield (bytes,zlib.decompress,bz2.decompress)[raw[0]](raw[5:])


def inventory(root):
    volumes = sorted((root/'dasd').glob('*'))
    if not volumes:
        sys.exit(f'No guest volumes under {root}/dasd')
    names = ['OLTLIB','OLTSEP','OLTEP','T3705A','X3705','IFL3705']
    pattern = re.compile(b'|'.join(n.encode('cp037') for n in names))
    for volume in volumes:
        hits = Counter()
        count = 0
        for track in tracks(volume):
            count += 1
            for match in pattern.finditer(track):
                key = match.group().decode('cp037')
                if key in ('X3705','IFL3705'):
                    key = track[match.start():match.start()+8].decode('cp037')
                    if not re.fullmatch('[A-Z0-9]{8}',key):
                        key = match.group().decode('cp037')
                hits[key] += 1
        print(volume.name,count,'tracks',dict(hits))


if __name__=='__main__':
    if len(sys.argv)!=2:
        sys.exit('usage: ift_inventory.py build/host/rtl-<disposable run>')
    inventory(Path(sys.argv[1]))
