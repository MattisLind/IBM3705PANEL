"""Trace the elaborated backplane or execution wiring between numbered sheet ports."""
import argparse
import csv
import difflib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path
from typing import NamedTuple

ALD = Path("docs/ald")
BUILD = Path("build/ald")
SAMPLER = "ald_check_sampler"
SHEET = re.compile(r"[a-z]{2}[0-9]{3}")


class Pin(NamedTuple):
    sheet: str
    instance: str
    pin: str
    pdf: str


def drawing(name):
    if name == SAMPLER:
        return ""
    header = (ALD / (name + ".v")).read_text().splitlines()[0]
    match = re.search(r"Volume (III|IIa?).*?(?:page|p\.) (\d+)", header)
    if not match:
        raise ValueError(f"{name} has no volume/page in the header")
    return " p".join(match.groups())


def elaborate(top, diagnostic=False):
    BUILD.mkdir(parents=True, exist_ok=True)
    sources = sorted(p for p in ALD.glob("*.v") if not p.name.endswith("_tb.v"))
    subprocess.run(["verilator", "--json-only", "--top-module", top, "--Mdir", BUILD,
                    "-Wno-PINMISSING", "-Wno-ASCRANGE", "-Wno-TIMESCALEMOD",
                    "-Wno-LATCH", "-Wno-UNOPTFLAT",
                    *(["-GENABLE_OUT78=1"] if diagnostic else []), *sources], check=True)
    return json.loads((BUILD / f"V{top}.tree.json").read_text())


def integer(node):
    # Verilator normalizes sized literals to hexadecimal. Reject x/z ties.
    return int(node["name"].split("'h")[1], 16)


class Wiring:
    def __init__(self, tree, top):
        self.top = top
        self.instances = Counter()
        self.modules = {m["name"]: m for m in tree["modulesp"]}
        self.types = {t["addr"]: t for table in tree["miscsp"]
                      for t in table.get("typesp", [])}
        self.drivers = {}
        self.sources = set()
        self.loads = {}
        self.errors = []

    def indices(self, node):
        bounds = self.types[node["dtypep"]].get("range")
        if not bounds:
            return [""]
        left, right = map(int, bounds.split(":"))
        step = 1 if left >= right else -1
        return [f"[{i}]" for i in range(right, left + step, step)]

    def bits(self, node, scope):
        """LSB first, matching Verilator's normalized select offsets."""
        kind = node["type"]
        if kind == "VARREF":
            return [scope + node["name"] + i for i in self.indices(node)]
        if kind == "CONST":
            value = integer(node)
            return [str((value >> i) & 1) for i in range(len(self.indices(node)))]
        if kind == "SEL":
            start = integer(node["lsbp"][0])
            return self.bits(node["fromp"][0], scope)[start:start + node["widthConst"]]
        lhs = self.bits(node["lhsp"][0], scope) if node.get("lhsp") else []
        if kind == "CONCAT":
            return self.bits(node["rhsp"][0], scope) + lhs
        if kind == "EXTEND":
            return lhs + ["0"] * (len(self.indices(node)) - len(lhs))
        if kind == "OR":
            rhs = self.bits(node["rhsp"][0], scope)
            if len(lhs) != len(rhs):
                raise ValueError(f"OR width mismatch in {scope}")
            return [("OR", [a, b]) for a, b in zip(lhs, rhs)]
        if kind == "NOT":
            return [("NOT", [x]) for x in lhs]
        if kind in ("REDOR", "REDXOR"):
            return [(kind, lhs)]
        raise ValueError(f"unsupported wiring expression {kind} in {scope}")

    def connect(self, targets, sources):
        if len(targets) != len(sources):
            raise ValueError(f"width mismatch on {targets}")
        for net, source in zip(targets, sources):
            if net in self.drivers:
                self.errors.append(f"multiple drivers on {net}: {self.drivers[net]} and {source}")
            self.drivers[net] = source

    def statements(self, stmts):
        for stmt in stmts:
            if stmt["type"] == "GENBLOCK":
                yield from self.statements(stmt["itemsp"])
            else:
                yield stmt

    def visit(self, module, instance="", pins=None):
        """Keep sheets opaque. Expand the ports and assignments of wiring modules."""
        name = module["origName"]
        leaf = SHEET.fullmatch(name) or name == SAMPLER
        if leaf:
            self.instances[name] += 1
            if self.instances[name] > 1:
                self.errors.append(f"duplicate instance of {name} at {instance}")
        scope = instance + "." if instance else ""
        page = drawing(name) if leaf else ""
        for stmt in (module["stmtsp"] if leaf else self.statements(module["stmtsp"])):
            kind = stmt["type"]
            if kind == "VAR":
                direction = stmt["direction"]
                if direction == "NONE":
                    continue
                if direction not in ("INPUT", "OUTPUT"):
                    raise ValueError(f"unsupported port direction {direction}")
                port = stmt["name"]
                indices = self.indices(stmt)
                nets = [scope + port + i for i in indices]
                inputs = direction == "INPUT"
                if leaf or name == self.top:
                    endpoints = [Pin(name, instance, port + i, page) for i in indices]
                    if inputs == bool(leaf):
                        self.loads.update(zip(endpoints, nets))
                    else:
                        self.sources.update(endpoints)
                        self.connect(nets, endpoints)
                if pins is not None:
                    if port not in pins:
                        if inputs:
                            self.errors.append(f"unconnected input {scope}{port}")
                        continue
                    if inputs:
                        self.connect(nets, pins[port])
                    else:
                        self.connect(pins[port], nets)
            elif leaf:
                continue
            elif kind == "CELL":
                bindings = {p["name"]: self.bits(p["exprp"][0], scope)
                            for p in stmt["pinsp"] if p.get("exprp")}
                self.visit(self.modules[stmt["modName"]], scope + stmt["name"], bindings)
            # Verilator represents constant assignments in a generate
            # branch as INITIAL. Only accept simple constant drivers.
            elif kind == "INITIAL" and all(a["type"] == "ASSIGN" and
                                          a["rhsp"][0]["type"] == "CONST"
                                          for a in stmt["stmtsp"]):
                for assign in stmt["stmtsp"]:
                    self.connect(self.bits(assign["lhsp"][0], scope),
                                 self.bits(assign["rhsp"][0], scope))
            elif kind == "ALWAYS" and stmt["keyword"] == "cont_assign":
                for assign in stmt["stmtsp"]:
                    self.connect(self.bits(assign["lhsp"][0], scope),
                                 self.bits(assign["rhsp"][0], scope))
            else:
                raise ValueError(f"unsupported wiring statement {kind} in {name}")

    def trace(self, expr, path=(), operations=()):
        if isinstance(expr, Pin):
            yield expr, path, operations
        elif isinstance(expr, tuple):
            op, operands = expr
            for operand in operands:
                yield from self.trace(operand, path, (op,) + operations)
        elif expr in ("0", "1"):
            yield Pin("tie", "", expr, ""), path, operations
        elif expr in path or expr not in self.drivers:
            problem = "alias loop" if expr in path else "undriven"
            self.errors.append(f"{problem} {expr} feeding {path[0] if path else expr}")
        else:
            yield from self.trace(self.drivers[expr], path + (expr,), operations)

    def rows(self, margins):
        self.visit(self.modules[self.top])
        missing = set(margins)
        unused = self.sources.copy()
        for load, net in sorted(self.loads.items()):
            for source, path, ops in self.trace(net):
                unused.discard(source)
                status = "tie" if source.sheet == "tie" else "provisional"
                # Remove the two endpoint pin names from the alias chain.
                aliases = path[1:] if source.sheet == "tie" else path[1:-1]
                key = (source.sheet, source.pin, load.sheet, load.pin)
                polarity = "" if status == "tie" else "unresolved"
                label = ""
                if key in margins:
                    if ops or key not in missing:
                        self.errors.append(f"expected a unique direct margin connection {key}")
                    missing.discard(key)
                    status = "verified"
                    polarity = margins[key]["polarity"]
                    label = margins[key]["signal"]
                yield (*source, *load, " > ".join(reversed(aliases)),
                       " > ".join(ops) or "direct", label, polarity, status)
        for key in sorted(missing):
            self.errors.append(f"missing margin connection {key}")
        for source in sorted(unused):
            yield (*source, "", "", "", "", "", "", "", "", "unused")


def read_margins(path):
    margins = {}
    with path.open(newline="") as src:
        for record in csv.DictReader(src):
            key = tuple(record[col] for col in ("source_sheet", "source_pin",
                                                 "destination_sheet", "destination_pin"))
            if key in margins or record["polarity"] not in ("+", "-"):
                raise ValueError(f"invalid or duplicate margin {record}")
            margins[key] = record
    return margins


def check_frame(rows):
    """Pin order from AM001/AM002, Volume II pp. 22–23, MSB first."""
    expected = []
    for port, sheet, pins, transfer in [
        ("frame_address", "am001", [161,165,146,148,150,125,127,129,153,155,157,132,134,136,102,104,106], "direct"),
        ("frame_call", "am001", [163], "direct"),
        ("frame_mem_reset", "am001", [167], "direct"),
        ("frame_store_new", "am001", [169], "direct"),
        ("write_data", "am002", [119,121,123,125,143,145,147,177,110,112,114,116,171,173,175,184], "NOT"),
        ("write_parity", "am002", [179,186], "direct"),
    ]:
        for i, pin in enumerate(reversed(pins)):
            bit = i + int(port == "frame_address")
            dest = f"{port}[{bit}]" if len(pins) > 1 else port
            expected.append((sheet, f"w{pin}", "ald_execute", dest, transfer))
    for bit in range(16):
        parity = 38 if bit >= 8 else 56
        data = parity + 2 + 2*(bit % 8)
        expected.append(("ald_execute", f"sense[{bit}]", "am002", f"w{data}", "NOT"))
    for bit, pin in enumerate((56, 38)):
        expected.append(("ald_execute", f"read_parity[{bit}]", "am002", f"w{pin}", "direct"))
    actual = [(r[0], r[2], r[4], r[6], r[9]) for r in rows
              if (r[4] == "ald_execute" and r[6].startswith(("frame_", "write_data", "write_parity")))
              or (r[0] == "ald_execute" and r[2].startswith(("sense[", "read_parity[")))]
    if sorted(actual) != sorted(expected):
        raise SystemExit(f"Frame boundary mismatch. Missing {Counter(expected)-Counter(actual)}, "
                         f"unexpected {Counter(actual)-Counter(expected)}")


def snapshot(name, rows, update):
    candidate = BUILD / name
    with candidate.open("w", newline="") as out:
        writer = csv.writer(out, lineterminator="\n")
        writer.writerow([f"{side}_{field}" for side in ("source", "destination")
                         for field in Pin._fields] + ["signal_path", "transfer", "signal", "polarity", "status"])
        writer.writerows(rows)
    snapshot = ALD / candidate.name
    if update:
        snapshot.write_bytes(candidate.read_bytes())
    elif candidate.read_text() != snapshot.read_text():
        diff = difflib.unified_diff(snapshot.read_text().splitlines(), candidate.read_text().splitlines(),
                                    str(snapshot), str(candidate), lineterm="", n=1)
        for i, line in enumerate(diff):
            if i == 30:
                break
            print(line)
        raise SystemExit(f"Wiring changed. Review {candidate} before updating the snapshot.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--update", action="store_true", help="replace the reviewed wiring snapshot")
    parser.add_argument("--execute", action="store_true", help="audit the standalone ALD CCU")
    args = parser.parse_args()
    top = "ald_execute" if args.execute else "ald_backplane"
    prefix = "execute-" if args.execute else ""
    wiring = Wiring(elaborate(top), top)
    rows = list(wiring.rows(read_margins(ALD / f"{prefix}margins.csv")))
    if wiring.errors:
        raise SystemExit("\n".join(wiring.errors))
    sheets = set(wiring.instances) - {SAMPLER}
    available = {p.stem for p in ALD.glob("*.v") if SHEET.fullmatch(p.stem)}
    (BUILD / f"{prefix}uninstantiated.txt").write_text("".join(f"{s}\n" for s in sorted(available - sheets)))
    print(f"{len(sheets)}/{len(available)} numbered sheets, {len(wiring.loads)} input/output bits")
    for status, count in sorted(Counter(row[-1] for row in rows).items()):
        print(f"{status}: {count}")
    if args.execute:
        check_frame(rows)
        # Keep a compact connector view, including ties and unused pins.
        frame = {"cm001", "cm003", "db101", "am001", "am002", "dp993", "dr993",
                 "ds001", "ds002", "ds003", "ds004", "ds005"}
        storage = [r for r in rows if r[0] in frame or r[4] in frame]
        # Audit OUT 78 separately. Only the diagnostic additions need a
        # second snapshot. Removing the disabled ties is checked as well.
        diag = Wiring(elaborate(top, diagnostic=True), top)
        diag_rows = list(diag.rows(read_margins(ALD / "execute-margins.csv")))
        if diag.errors:
            raise SystemExit("\n".join(diag.errors))
        check_frame(diag_rows)
        if set(diag.instances) != set(wiring.instances) | {"ck001", "ck002"}:
            raise SystemExit("Unexpected diagnostic sheet inventory")
        added = sorted(set(diag_rows) - set(rows))
        removed = sorted(set(rows) - set(diag_rows))
        snapshot("execute-diagnostic-added.csv", added, args.update)
        snapshot("execute-diagnostic-removed.csv", removed, args.update)
        snapshot("storage-connections.csv", storage, args.update)
        print(f"Frame routes: {len(storage)} rows. OUT 78 changes: +{len(added)} -{len(removed)}")
    snapshot(f"{prefix}connections.csv", rows, args.update)


if __name__ == "__main__":
    main()
