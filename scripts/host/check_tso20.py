"""Offline checks for the pre-authentication, model 2 TSO experiment."""
from pathlib import Path
from packets import packets
from tso20 import CLEAR, SYSREQ, QUERY, QUERY_REPLY, screens


def check():
    client = bytearray()
    with Path('build/tso20-IUaoBmdC/all.pcap').open('rb') as capture:
        for a,b,_,data in packets(capture):
            if (a,b)==(46958,32741):
                client.extend(data)
    if client[31:]!=CLEAR+SYSREQ+QUERY_REPLY:
        raise ValueError('terminal input differs from R5')
    raw = Path('build/tso20.terminal').read_bytes()
    decoded = list(screens(raw))
    if len(decoded)!=4 or 'UNSUPPORTED FUNCTION' not in decoded[1][2]:
        raise ValueError('SSCP screen')
    cursor,fields,text = decoded[-1]
    if (cursor,fields)!=(80,{1919:64,0:200,25:64}) or text.strip()!='IKJ56700A ENTER USERID -':
        raise ValueError('TSO presentation space')
    if raw[84:92]!=QUERY or list(screens(raw.replace(QUERY,QUERY.replace(b'\xff\x02',b'\xff\xff\x02'))))!=decoded:
        raise ValueError('R5 Query encoding')
    for bad in (raw[:-1], raw[:84]+bytes.fromhex('f3000501ff03ffef'),
                bytes.fromhex('f5c2117f7fffef')):
        try:
            list(screens(bad))
        except ValueError:
            continue
        raise ValueError('accepted malformed terminal record')
    print('TSO reference and terminal checks passed')


if __name__=='__main__':
    check()
