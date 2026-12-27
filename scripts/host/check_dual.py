"""Audit captures from the separate 020 + 023 prototype documented in verification.md."""
from pathlib import Path
import re
import sys


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(trace, ibm):
    parts = trace.split('verified ACTLU Read 84587 exchanges 41')
    require(len(parts)==2, 'missing or repeated LU2 release')
    tail = parts[1]
    require('L3 399a OUT 45 c8' in tail, 'no BSC transmit request')
    records = tail.split('BSC done ')
    require(len(records)==4, 'expected EOT and two general polls')
    poll = bytes.fromhex('aa323240407f7f2dff')
    for section, expected in zip(records, (bytes.fromhex('aa323237ff'), poll, poll)):
        data = bytes(int(x,16) for x in re.findall(r'^BSC byte ([0-9a-f]+)$',section,re.M))
        require(data==expected, 'BSC serial data differs')
        require(section.count('BSC SDF mark')==int(ibm), 'initial SDF bit')
    clocks = [int(section.split()[0]) for section in records[1:]]
    require(clocks[0]<clocks[1]<clocks[2], 'BSC clock order')
    between = records[2]
    writes = re.findall(r'L2 (25b6|2654|268c|23e6) OUT (44|45) ([0-9a-f]+)',between)
    # B-420 consumes the first SYN in hardware. Preserve the earlier
    # prototype's two SYN services when explicitly auditing its captures.
    expected = [('25b6','44','4a32')]
    if not ibm:
        expected.append(('2654','44','4a32'))
    expected += [('2654','44','4a37'), ('268c','44','4aff'),
                 ('268c','44','4aff'), ('23e6','45','25c5')]
    require(writes==expected, 'BSC receive sequence differs')
    polls = re.findall(r'^SDLC tx (\w+)$',between,re.M)
    ticks = between.count('L3 9a12 OUT 77 40')
    require(len(polls)>1 and set(polls)=={'7ec171470f7e'} and ticks>1, 'no concurrent RR or timer')
    require(' status ' not in between, 'channel status during autonomous interval')
    print(f'{clocks} spacing {(clocks[2]-clocks[1])/25e6:.6f}s, {len(polls)} RR, {ticks} timer services')


def main(path, ibm):
    if path.is_file():
        runs = path.read_text().split('truncated transfer held, resetting')
        require(len(runs)==2, 'expected fast and delayed runs')
        for run in runs:
            verify(run, ibm)
        return
    from live import check_console
    check_console(path/'console.log', 'activate', tenth=True, connected=True, pu_read=True,
                  contact=True, actpu=True, lus=True, cluster=True, select23=True,
                  write23=True, noop23=True, select52=True, read02=True)
    trace = (path/'simulation.log').read_text()
    verify(trace, ibm)
    pairs = [line.split() for line in (path/'bsc-wire').read_text().splitlines()]
    require(pairs==[['aa323237ff']]+[['aa323240407f7f2dff','323237ff']]*2, '3271 transport')
    records = [line.split() for line in (path/'station-wire').read_text().splitlines()]
    require([a for a,b in records]==re.findall(r'^SDLC tx (\w+)$',trace,re.M), '3274 transmit')
    require(all(a==b=='7ec171470f7e' for a,b in records[41:]), '3274 RR response')


if __name__=='__main__':
    ibm = sys.argv[1:2]==['--ibm']
    if len(sys.argv)!=2+int(ibm):
        sys.exit('usage: check_dual.py [--ibm] offline-log-or-guest-directory')
    main(Path(sys.argv[-1]), ibm)
