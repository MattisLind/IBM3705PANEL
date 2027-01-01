"""Compare the Phase 6 ALD and RTL runs at retirement and machine-cycle boundaries."""
import argparse
import csv
from itertools import zip_longest
from pathlib import Path

ROOT = Path('build/ald/compare')
STATE = [f'R{i}' for i in range(8)] + ['C', 'Z']
ALD = {'100': 'I1', '010': 'I2', '001': 'I3'}
RTL = {'3': 'I1', '4': 'I2', '5': 'I3'}

# Physical timing is different. Match A and C calls to the first and
# second accepted synchronous bus beats in one IBM cycle. The stalled
# fixture adds exactly one wait clock before each accepted beat.
def call_slots(row, stall):
    stride = 2 if stall else 1
    slots = []
    for edge, expected in [('read_edge', 1), ('write_edge', 2)]:
        when = int(row[edge])
        if when == 0:
            slots.append('0000')
        elif when == expected * stride:
            slots.append('f000' if expected == 1 else '00f0')
        else:
            slots.append(f'bad-edge-{when}')
    return '/'.join(slots)


def read_csv(path):
    with path.open() as f:
        return list(csv.DictReader(f))


def instructions(rows, kinds):
    """Keep actual retirement boundaries so extra I cycles cannot skew later comparisons."""
    result = []
    current = []
    for line, row in enumerate(rows, 2):
        if row['cycle'] not in kinds or row['retire'] not in ('0', '1'):
            raise ValueError(f'unknown cycle or retirement on line {line}')
        current.append(row)
        if row['retire'] == '1':
            result.append(current)
            current = []
    if current or not result:
        raise ValueError('empty or incomplete instruction trace')
    return result


def compare(suite, ald, rtl, stall=False):
    differences = []
    for n, (left, right) in enumerate(zip_longest(ald, rtl), 1):
        if not left or not right:
            raise ValueError(f'{suite} #{n} retirement count differs ({len(ald)} vs {len(rtl)})')
        pc, op = left[0]['SAR'], left[0]['OP']

        def check(field, a, r):
            if a != r:
                differences.append((suite, n, pc, op, field, a, r))

        check('PC', pc, right[0]['PC'])
        check('OP', op, right[0]['OP'])
        check('cycles', '/'.join(ALD[x['cycle']] for x in left),
              '/'.join(RTL[x['cycle']] for x in right))
        for a, r in zip_longest(left, right):
            if not a or not r:
                if a:
                    check(ALD[a['cycle']]+'.access', a['SAR']+':'+a['read'], 'absent')
                else:
                    check(RTL[r['cycle']]+'.access', 'absent', r['addr']+':'+r['before'])
                continue
            prefix = ALD[a['cycle']] + '.'
            # The RTL pins carry a byte address aligned to a complete word.
            check(prefix+'address', f"{int(a['SAR'], 16) & ~1:05x}", r['addr'])
            check(prefix+'before', a['read'], r['before'])
            check(prefix+'after', a['write'] if a['store']=='1' else a['read'], r['after'])
            left_bus = 'read+11' if a['store']=='1' else 'read'
            right_bus = '+'.join(x for x in ('read' if r['read']=='1' else '',
                                              r['be'] if r['be']!='00' else '') if x)
            check(prefix+'bus', left_bus, right_bus)
            check(prefix+'calls', a['read_phases']+'/'+a['write_phases'], call_slots(r, stall))
            beats = 1 + int(a['store'])
            check(prefix+'waits', str(beats if stall else 0), r['waits'])
            if a['store']=='1':
                check(prefix+'wd', a['write'], r['wd'])
            if a is not left[0]:
                check(prefix+'OP', a['OP'], r['OP'])
                check(prefix+'PC', pc, r['PC'])
        for field in STATE:
            check(field, left[-1][field], right[-1][field])
    return differences


def describe(delta):
    suite, n, pc, op, field, a, r = delta
    return f'{suite} #{n} PC={pc} OP={op} {field} ALD={a} RTL={r}'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--strict', action='store_true', help='strict comparison (now the default)')
    parser.add_argument('--stall', action='store_true', help='expect one wait per RTL transfer')
    parser.add_argument('suites', nargs='+')
    args = parser.parse_args()
    variant = 'stall' if args.stall else 'rtl'
    prefix = 'stall-' if args.stall else ''
    deltas = []
    summary = []
    counts = [0, 0, 0]
    for suite in args.suites:
        a = read_csv(ROOT / f'{suite}.ald.csv')
        r = read_csv(ROOT / f'{suite}.{variant}.csv')
        ald, rtl = instructions(a, ALD), instructions(r, RTL)
        limit = int((ROOT / f'{suite}.initial').read_text().splitlines()[0])
        if len(ald) != limit:
            raise ValueError(f'{suite} expected {limit} retirements, observed {len(ald)}')
        found = compare(suite, ald, rtl, args.stall)
        deltas.extend(found)
        counts = [x+y for x, y in zip(counts, [limit, len(a), len(r)])]
        summary.append(f'{suite:10} {limit:2} instructions  cycles {len(a):2}/{len(r):2}  '
                       + ('first difference ' + describe(found[0]) if found else 'match'))
    summary.append('Total {} instructions, {} ALD cycles, {} RTL cycles'.format(*counts))
    if deltas:
        summary.append('First divergence ' + describe(deltas[0]))
    summary.extend(describe(d) for d in deltas)
    with (ROOT / (prefix + 'differences.csv')).open('w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['suite','instruction','PC','OP','field','ALD','RTL'])
        w.writerows(deltas)
    failed = bool(deltas)
    if failed:
        summary.append('FAIL differential comparison')
    else:
        summary.append('PASS traces agree')
    report = '\n'.join(summary) + '\n'
    (ROOT / (prefix + 'report.txt')).write_text(report)
    print(report, end='')
    return int(failed)


if __name__ == '__main__':
    raise SystemExit(main())
