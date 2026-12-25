"""Recheck the powered 3271 terminal branches, including the independent 3274."""
from pathlib import Path
import re
import sys

from bsc23 import decode
from live import check_console
from tso20 import screens


def verify(root):
    check_console(root/'console.log', 'activate', tenth=True, connected=True,
                  pu_read=True, contact=True, actpu=True, lus=True, cluster=True)
    stream = (root/'terminal.bin').read_bytes()
    tso=(root/'tso23.terminal').exists()
    if tso:
        from tso23 import ROOT, KEYS
        if (root/'keys').read_bytes()!=b''.join(KEYS):
            raise ValueError('unexpected keyboard records')
        reference=ROOT
        release='TSO 023 released 85710'
    else:
        reference=Path('build/bsc23-7ly32ggQ')
        release='terminal released 84862'
    if stream != (reference/'terminal.bin').read_bytes():
        raise ValueError('different TN3270 presentation')
    cursor, fields, text = list(screens(stream))[-1]
    expected=((80,{1919:64,0:200,25:64},' IKJ56700A ENTER USERID -'.ljust(1920))
              if tso else (0,{239:96,360:64},' '*240+'INPUT NOT RECOGNIZED'.ljust(1680)))
    if (cursor,fields,text)!=expected:
        raise ValueError('unexpected field map or text')
    trace = (root/'simulation.log').read_text()
    serial = trace.split('BSC done ')
    records = (root/'bsc-wire').read_text().splitlines()
    if len(serial)!=1+len(records) or len(records)!=(40 if tso else 10) or release not in trace:
        raise ValueError('incomplete BSC capture')
    for section, record in zip(serial,records):
        tx, *rx = map(bytes.fromhex,record.split())
        actual = bytes(int(x,16) for x in re.findall(r'^BSC byte ([0-9a-f]+)$',section,re.M))
        if actual!=tx:
            raise ValueError('different serial and bridge data')
        print(decode(tx), *(decode(data) for data in rx))
    concurrent = trace.split('BSC done ',1)[1]
    rr = re.findall(r'^SDLC tx (\w+)$',concurrent,re.M)
    ticks = concurrent.count('L3 9a12 OUT 77 40')
    turns = [line.split() for line in (root/'station-wire').read_text().splitlines()]
    if (not ticks or not rr or set(rr)!={'7ec171470f7e'} or
            [pair[0] for pair in turns]!=re.findall(r'^SDLC tx (\w+)$',trace,re.M) or
            any(pair!=[frame,frame] for frame,pair in zip(rr,turns[-len(rr):]))):
        raise ValueError('missing concurrent SDLC or timer service')
    print(len(rr),'concurrent RR exchanges and',ticks,'timer services')


if __name__=='__main__':
    verify(Path(sys.argv[1]))
