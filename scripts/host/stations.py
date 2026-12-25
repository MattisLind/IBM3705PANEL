"""Extract bounded test vectors from the two isolated R5 station captures."""
from pathlib import Path
import hashlib
import sys
from packets import packets


def extract(mode):
    terminal = mode=='enter'
    profile,port,start,end,reply,limit,digest = (
        ('enter',47496,84399,84539,959,1054,'27af30c8ee811e392ac523c2c3931a35d0c06ee0b9b87b61074e2f2fbef7fb1d')
        if terminal else
        ('detail',38416,84455,84616,1029,1137,'99cb088f23092c64aea3ebe9e0746f4fb37eb2cd7ec58b785ad7bfc4420f97a0'))
    path=Path('build/pu20')/profile/'all.pcap'
    if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest()!=digest:
        sys.exit(f'Missing or changed R5 capture {path}')
    streams={}
    with path.open('rb') as f:
        for a,b,seq,data in packets(f):
            if not data:
                continue
            buf,base=streams.setdefault((a,b),(bytearray(),seq))
            if seq-base!=len(buf):
                sys.exit('Unexpected packet order')
            buf.extend(data)
    command=streams[port,37051][0][start:end]
    status=streams[37051,port][0][reply:limit]
    if terminal:
        # The connected path uses two additional line retries.
        status[26:28]=bytes.fromhex('41a2')
        status[78:80]=bytes.fromhex('41fe')
        Path('build/screen.req').write_bytes(streams[37520,49696][0][462:532])
    else:
        status[32:34]=status[81:83]=bytes.fromhex('3e0a')
    Path(f'build/{mode}.bus').write_bytes(command)
    Path(f'build/{mode}.reply').write_bytes(status)


def tso20():
    """Extract pre-authentication traffic from the private R5 Query run."""
    root = Path('build/tso20-IUaoBmdC')
    path = root/'all.pcap'
    if hashlib.sha256(path.read_bytes()).hexdigest() != '97f48f166a67cbc5d2df41af378f4eb106cc36cff208197dbe6325ded98eb99e':
        raise ValueError('changed TSO reference')
    bus, reply, screen = bytearray(), bytearray(), bytearray()
    turns = []
    with path.open('rb') as f:
        for a,b,_,data in packets(f):
            if not data:
                continue
            if (a,b)==(41258,37051):
                bus.extend(data)
            elif (a,b)==(37051,41258):
                reply.extend(data)
            elif a==32741:
                screen.extend(data)
            elif a==37520:
                if not turns or turns[-1][1]:
                    turns.append([bytearray(),bytearray()])
                turns[-1][0].extend(data)
            elif b==37520:
                turns[-1][1].extend(data)
    # Start on CLEAR. Collapse repeated idle RR pairs between events.
    unique = []
    for req,rsp in turns:
        if not unique and rsp[2:3]!=b'\x54':
            continue
        if not unique or (req,rsp)!=unique[-1]:
            unique.append((req,rsp))
    def pack(data):
        return bytes([len(data)])+data
    # The first capture sends SDT before the SSCP screen. Both PIs
    # occupy the same turnaround, opposite to the Query run.
    first = Path('build/tso20-8Vp6xj6x/all.pcap')
    if hashlib.sha256(first.read_bytes()).hexdigest() != '453dcb64f2144ccf68d6dfef71ce1383e7ff4e466bd012b2a9deed3db89cda08':
        raise ValueError('changed initial TSO reference')
    streams = {}
    with first.open('rb') as f:
        for a,b,_,data in packets(f):
            streams.setdefault((a,b),bytearray()).extend(data)
    initial = streams[35250,37051]
    reports = streams[37051,35250]
    unique[16]=(streams[37520,40272][831:898],streams[40272,37520][810:841])
    wire = b''.join(pack(q)+pack(r[1:-3]) for q,r in unique[:25])
    # Follow the first reference through Query, then use the second
    # guest's Query Reply and prompt. Both have the same ACTLU prefix.
    commands = initial[84399:85102]+bus[85110:]
    result = reports[959:1571]+reply[1572:]
    # The healthy LOAD path advances the NCP buffer pool by four
    # 92-byte entries through UNBIND and the NOTIFY/BIND chain.
    for start in (960,1007,1095,1142,1189,1236,1283,1344):
        ptr = start-959+25
        result[ptr:ptr+2]=(int.from_bytes(result[ptr:ptr+2],'big')+0x170).to_bytes(2,'big')
    # VTAM alternates Read selections. The Query followed 32 here.
    commands[703],commands[798]=0x52,0x32
    # Buffer addresses in powered connected replay. Chain members share
    # a report pointer. Match every other byte of each original PIU.
    for offset,ptr in ((460,0x481a),(503,0x481a),(549,0x48d2),
                       (595,0x492e),(638,0x498a),(848,0x4a9e)):
        result[offset:offset+2]=ptr.to_bytes(2,'big')
    Path('build/tso20.bus').write_bytes(commands)
    Path('build/tso20.reply').write_bytes(result)
    Path('build/tso20.turns').write_bytes(wire)
    Path('build/tso20.terminal').write_bytes(screen[21:])



if __name__=='__main__':
    if sys.argv[1:]==['tso20']:
        tso20()
    elif sys.argv[1:] in (['enter'],['bsc23']):
        extract(sys.argv[1])
    else:
        sys.exit('usage: stations.py enter|bsc23|tso20')
