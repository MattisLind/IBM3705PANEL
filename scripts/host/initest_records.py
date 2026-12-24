"""Locate captured YES payloads in SSPLIB. Never supply CPU or DMA inputs."""
from pathlib import Path
import sys


def records(member):
    path = Path('build/diagnostics/media/SSPLIB.ifl3705'+member)
    index = Path(str(path)+'.blocks')
    if not path.is_file() or not index.is_file():
        sys.exit(f'Missing distribution records for {path}')
    data = path.read_bytes()
    pos = 0
    pieces = []
    for line in index.read_text().splitlines():
        c,h,r,n = map(int,line.split())
        if n>256:
            pieces.append((pos,n,(c,h,r)))
        pos += n
    if pos!=len(data):
        sys.exit(f'Incomplete distribution records for {path}')
    return b''.join(data[p:p+n] for p,n,_ in pieces), pieces


def match(payload, data, pieces):
    start = data.find(payload)
    if start<0:
        return []
    if data.find(payload,start+1)>=0:
        return ['ambiguous']
    spans = []
    for offset,n,ckd in pieces:
        left = max(start,0)
        right = min(start+len(payload),n)
        if right>left:
            spans.append(f'{offset+left}-{offset+right-1} CKD {ckd}')
        start -= n
    return spans


def report(bus):
    sources = {m:records(m) for m in 'de'}
    pos = 818
    while pos<len(bus):
        op = bus[pos]
        size = int.from_bytes(bus[pos+6:pos+8],'big')
        pos += 8
        if op==3:
            continue
        if op not in (1,9) or not size or pos+size>len(bus):
            sys.exit(f'Unexpected Write at {pos-8}')
        payload = bus[pos:pos+size]
        found = {m:match(payload,*src) for m,src in sources.items()}
        print('Write',pos,size,{m:v for m,v in found.items() if v} or 'unknown')
        pos += size


if __name__=='__main__':
    root = Path('build/initest-replay')
    report(b''.join((root/name).read_bytes() for name in ('bus','next','write','chain','second',sys.argv[1] if len(sys.argv)>1 else 'more')))
