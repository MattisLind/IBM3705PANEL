// Verify CA2 through its pins. Predictions concern two BBs only.
#include "Vca2.h"
#include <iostream>
#include <stdexcept>

static unsigned destination(unsigned flags) {
    if (!(flags & 0x2000)) return 0x5fc;
    return flags & 0x1000 ? 0x606 : 0x602;
}

int main() {
    Vca2 d;
    auto check = [&](bool ok, const char *why) {
        if (!ok || d.error) throw std::runtime_error(why);
    };
    auto tick = [&] {
        d.clk = 1; d.eval(); d.clk = 0; d.eval();
        check(true, "adapter error");
    };
    auto out = [&](unsigned port, unsigned value) {
        d.port_no = port; d.value = value; d.out = 1; tick(); d.out = 0;
    };
    auto read = [&](unsigned control, unsigned base) {
        d.port_no = 0x55; d.eval();
        check(d.control == control, "output control");
        const unsigned flags = base | (control & 0x3000);
        if (d.in_data != flags) std::cerr << std::hex << "expected " << flags << " got " << d.in_data << "\n";
        check(d.in_data == flags, "IN 55");
    };
    auto address = [&](unsigned port, unsigned expected) {
        d.port_no = port; d.eval();
        check(d.in_data == expected, "CW address readback");
    };
    auto reset = [&] {
        d.cmd_valid = d.out = d.data_valid = d.response_ready = d.ack = 0;
        d.clk = 0; d.load = 1; d.eval(); tick(); d.load = 0;
        read(0, 0x10);
        address(0x50, 0); address(0x51, 0);
        check(!d.dma && !d.irq && !d.incwar, "LOAD");
        out(0x57, 0x10c);
    };
    auto command = [&](unsigned code, unsigned count) {
        check(d.cmd_ready, "command ready");
        d.cmd = code; d.count = count; d.cmd_valid = 1; tick(); d.cmd_valid = 0;
    };
    auto fetch = [&](unsigned address, unsigned word) {
        check(d.dma && !d.be && d.addr == address, "CW fetch");
        d.rd = word; d.ack = 1; tick(); d.ack = 0;
    };
    auto transfer = [&](unsigned address) {
        check(d.data_ready, "data ready");
        d.data = address & 255; d.data_valid = 1; tick(); d.data_valid = 0;
        check(d.dma && d.be && d.addr == (address & ~1u), "data store");
        d.ack = 1; tick(); d.ack = 0;
    };
    std::cout << std::hex;
    for (unsigned bits : {0u, 0x1000u, 0x2000u, 0x3000u}) {
        reset();
        out(0x55, 0x3000);
        command(5, 768);
        check(d.irq && !d.dma, "IPL selection");
        read(0x3000, 0x101);
        out(0x50, 0x1fa);
        out(0x57, 0x18);
        fetch(0x1fa, 0x8ff8);
        read(0x1000, 0x101);
        fetch(0x1fc, 0x400);
        for (unsigned i = 0; i < 768; ++i) transfer(0x400 + i);
        check(d.irq && d.residual == 254 && d.incwar == 0x1fe, "IPL stop");
        read(0x1000, 0x121);
        out(0x50, 0x438);
        read(0x1000, 0x121);
        out(0x51, 0x450);
        address(0x50, 0x438); address(0x51, 0x450);
        read(0x1000, 0x121);
        // Leave the actual 3050 sequence intact. Start the other masks
        // from cleared latches so zero bits need not imply reset.
        if (bits != 0x3000) {
            out(0x56, 0x3000);
            read(0, 0x121);
        }
        out(0x55, bits | 0x50);
        for (int delay = 0; delay <= 64; ++delay) {
            if (delay) tick();
            check(!d.dma && d.irq && d.incwar == 0x438, "unexpected fetch");
            read(bits | 0x50, 0x121);
        }
        std::cout << "OUT55=" << d.control << " IN55[0..64]=" << d.in_data
                  << " path=" << destination(d.in_data) << '\n';
        out(0x56, 0x2000);
        read((bits & 0x1000) | 0x50, 0x121);
        out(0x56, 0x1000);
        read(0x50, 0x121);
        out(0x55, 0x3050);
        out(0x54, 0x43e);
        out(0x57, 0x3e);
        check(d.response_valid && d.response == 0xc, "release");
        read(0x3050, 0x101);
        d.response_ready = 1; tick();
        read(0x3050, 0);
    }
    reset();
    out(0x57, 0x88);
    out(0x55, 0x2000);
    out(0x55, 0x1000);
    read(0x3000, 0x801);
    out(0x55, 0);
    out(0x56, 0x1000);
    read(0x2000, 0x801);
    out(0x55, 0x1000);
    reset();
    out(0x50, 0x10438); out(0x51, 0x20450);
    address(0x50, 0x10438); address(0x51, 0x20450);
    read(0, 1);
    command(5, 1);
    read(0, 0x101);
    out(0x57, 0x18);
    read(0x2000, 0x101);
    check(d.dma, "implicit IPL arm");
    reset();
    out(0x50, 0x438);
    out(0x55, 0x3050);
    command(1, 2); tick();
    read(0x3050, 0x101);
    fetch(0x438, 0x9004);
    read(0x3050, 0x101);
    fetch(0x43a, 0x600);
    out(0x56, 0x1000);
    read(0x2050, 0x101);
    out(0x56, 0x2000);
    read(0x50, 0x101);
    transfer(0x600);
    read(0x50, 0x101);
    out(0x55, 0x3050);
    read(0x3050, 0x101);
    fetch(0x43c, 0x8004);
    read(0x1050, 0x101);
    out(0x56, 0x1000);
    read(0x50, 0x101);
    fetch(0x43e, 0x601);
    transfer(0x601);
    check(d.irq && !d.residual, "terminal CW");
    reset();
    // A held request consumes nothing. Terminal acknowledgement wins
    // over a concurrent inbound set and preserves the outbound set.
    out(0x50, 0x438);
    out(0x55, 0x2000);
    command(9, 1); tick();
    for (int i = 0; i < 4; ++i) {
        tick();
        check(d.dma && d.addr == 0x438, "stalled CW");
        read(0x2000, 0x141);
    }
    d.ack = 1; d.rd = 0x8004;
    out(0x55, 0x3000);
    read(0x1000, 0x141);
    d.load = 1;
    out(0x55, 0x3000);
    read(0, 0x10);
    check(!d.dma && !d.incwar, "LOAD during CW acknowledgement");
    std::cout << "CA2 chain, consumption and reset observations matched\n";
}
