"""Pi 3B GPIO0..23 to XC6SLX9 TQG144, Xilinx Platform Cable USB II."""
import random
import subprocess
import collections
import time

import usb.core
import usb.util

# Input cells in BCM order from xc6slx9_tqg144.bsd. Output and active-low
# enable precede the input by one and two cells respectively.
CELLS = [254,257,248,251,374,335,293,290,137,134,161,158,
         167,164,173,170,179,176,209,206,215,212,329,338]
MASK = (1 << 24) - 1
RELEASE = (1 << 612) - 1


def control(request, index=0):
    cable.ctrl_transfer(0x40, 0xb0, request, index, b'', timeout=1500)


def shift(path, bits=0, value=0):
    # Four TCK slots per USB word. Keep the final slot count off multiples of 4.
    clocks = [(int(tms), 0, False) for tms in path]
    if bits:
        clocks.extend((i == bits-1, (value >> i) & 1, True) for i in range(bits))
        clocks.extend([(1, 0, False), (0, 0, False)])
    count = len(clocks) + (len(clocks) % 4 == 0)
    data = bytearray(2 * ((count + 3) // 4))
    for i, (tms, tdi, capture) in enumerate(clocks):
        offset = 2 * (i // 4)
        data[offset] |= (tdi | tms << 4) << (i % 4)
        data[offset+1] |= (1 | capture << 4) << (i % 4)
    control(0xa6, count)
    if cable.write(2, data) != len(data):
        raise IOError("short cable write")
    if bits:
        size = 2 * ((bits+15)//16)
        raw = bytes(cable.read(0x86, size))
        if len(raw) != size:
            raise IOError("short cable read")
        aligned = bits // 32 * 4
        tail = int.from_bytes(raw[aligned:], 'little') >> (-bits % 16)
        return int.from_bytes(raw[:aligned], 'little') | tail << (aligned * 8)


def gpio(*args):
    return subprocess.check_output(['pinctrl', *args], text=True)


def sample(vector=RELEASE):
    captured = shift('100', 612, vector)
    # Calibrated against isolated EXTEST drives on this cable.
    return sum(((captured >> (cell-1)) & 1) << i for i, cell in enumerate(CELLS))


def run():
    if any(': ip ' not in line for line in gpio('get', '0-23').splitlines()):
        raise RuntimeError('Expected GPIO0..23 in input mode')
    control(0x28, 0x11)
    control(0x18)
    control(0xa6, 2)
    cable.write(2, bytes(2))
    control(0x28, 0x12)
    shift('1111110')
    device = shift('100', 32)
    print(f'ID {device:08x}')
    if device != 0x24001093:
        raise RuntimeError('Unexpected chain')
    shift('1100', 6, 1)  # SAMPLE/PRELOAD
    sample()
    shift('1100', 6, 15)  # EXTEST, all pads released
    gpio('set', '0-23', 'ip', 'pn')
    try:
        exercise()
    finally:
        gpio('set', '0-23', 'ip', 'pn')
        sample()


def levels():
    return sum(int(x) << j for j, x in enumerate(gpio('lev', '0-23').split()))


def drive_pi(value):
    for bit, mode in enumerate(('dl', 'dh')):
        pins = [str(i) for i in range(24) if (value >> i) & 1 == bit]
        if pins:
            gpio('set', ','.join(pins), 'op', mode)


def vector_for(value, enabled):
    vector = RELEASE
    for i, cell in enumerate(CELLS):
        if enabled & (1 << i):
            vector ^= 1 << (cell-2)
            if not value & (1 << i):
                vector ^= 1 << (cell-1)
    return vector


def exercise():
    errors = collections.Counter()
    for source in ('Pi', 'FPGA'):
        for i in range(24):
            for high in (0, 1):
                if source == 'Pi':
                    gpio('set', str(i), 'op', 'dh' if high else 'dl')
                else:
                    sample(vector_for(high << i, 1 << i))
                time.sleep(.05)
                pins = levels()
                scan = sample()
                if any(((v >> i) & 1) != high for v in (pins, scan)):
                    print(source, i, high, f'Pi={pins:06x} FPGA={scan:06x}')
                    errors[source, i] += 1
                gpio('set', str(i), 'ip', 'pn')
    captures = []
    for mode in ('dl', 'dh', 'dl', 'dh'):
        gpio('set', '23', 'op', mode)
        time.sleep(.1)
        captures.append(shift('100', 612, RELEASE))
    gpio('set', '23', 'ip', 'pn')
    changed = (captures[0] ^ captures[1]) & (captures[2] ^ captures[3])
    print('GPIO23 repeatable raw scan changes:', [i for i in range(612) if changed >> i & 1])
    rng = random.Random(3705)
    patterns = [0, MASK, 0xaaaaaa, 0x555555, 0xcccccc, 0x333333]
    patterns += [base ^ (1 << i) for base in (0, MASK) for i in range(24)]
    patterns += [rng.getrandbits(24) for _ in range(32)]
    for source in ('Pi', 'FPGA-pu', 'FPGA-pd'):
        failures = collections.Counter()
        if source != 'Pi':
            gpio('set', '0-23', 'ip', source[-2:])
        for index, value in enumerate(patterns):
            vector = RELEASE
            if source == 'Pi':
                drive_pi(value)
            else:
                vector = vector_for(value, MASK)
                sample(vector)
            for delay in (.005, .25 if index < 6 else .035):
                time.sleep(delay)
                failures['Pi', levels() ^ value] += 1
                failures['FPGA', sample(vector) ^ value] += 1
        gpio('set', '0-23', 'ip', 'pn')
        sample()
        print(source, len(patterns), 'patterns, XOR masks', failures.most_common(8))
        if any(mask for _, mask in failures):
            errors[source, 'patterns'] += 1
    if errors:
        raise SystemExit(f'FAIL: {errors}')
    print('PASS')


if __name__ == '__main__':
    cable = usb.core.find(idVendor=0x03fd, idProduct=8)
    usb.util.claim_interface(cable, 0)
    try:
        run()
    finally:
        gpio('set', '0-23', 'ip', 'pn')
        shift('1111110')
        control(0x10)
        usb.util.dispose_resources(cable)
