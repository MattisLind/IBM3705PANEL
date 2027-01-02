"""Passive comparison of native LOAD fetches and external I/O with R5."""
import csv
from pathlib import Path

BUILD = Path("build")
ALD = BUILD / "ald"


def read_reference():
    steps = (BUILD / "steps").read_text().splitlines()
    event = (BUILD / "event").read_text().splitlines()
    if len(steps) != 479 or len(event) != 485 or event[:479] != steps:
        raise SystemExit("Expected the pinned R5 polling and event traces. Run make reference.")
    rows = [line.split() for line in event]
    # sim/hooks.h injects an interrupt after executing 00174 twice.
    if [n for n, r in enumerate(rows, 1) if r[0] == "00174"] != [472, 479]:
        raise SystemExit("Unexpected R5 polling sequence")
    if rows[-1][7] != "00176":
        raise SystemExit("R5 did not branch to 00176")
    return rows


def read_runs(name):
    runs = {"1": [], "2": []}
    with (ALD / name).open(newline="") as src:
        for row in csv.DictReader(src):
            runs[row["run"]].append(row)
    return runs


def compare(label, expected, actual):
    for n, (ref, got) in enumerate(zip(expected, actual), 1):
        if ref != got:
            raise SystemExit(f"{label} row {n} expected {ref}, observed {got}")
    if len(expected) != len(actual):
        raise SystemExit(f"{label} expected {len(expected)} rows, observed {len(actual)}")


def check_mode(event, delayed):
    suffix = "-delayed" if delayed else ""
    fetches = read_runs(f"native-ipl{suffix}.csv")
    ports = read_runs(f"native-io{suffix}.csv")
    # Immediate CA2 accepts on the first poll. The event trace includes two
    # extra complete seven-instruction polls before the successful one.
    reference = event if delayed else event[:465] + event[479:]
    expected = [(r[0], r[1]) for r in reference]
    expected_io = [(r[0], r[15], int(r[16], 16)) for r in reference if r[15] != "0"]
    for run, trace in fetches.items():
        label = f"{'delayed' if delayed else 'immediate'} LOAD {run}"
        n = len(expected)
        if len(trace) <= n:
            raise SystemExit(f"{label} missing interrupt target")
        compare(label + " numbering", list(range(1, len(trace) + 1)), [int(r["fetch"]) for r in trace])
        actual = [(r["pc"], r["op"]) for r in trace]
        compare(label + " PC/OP", expected, actual[:n])
        if trace[n]["pc"] != event[-1][7]:
            raise SystemExit(f"{label} incorrect next PC {trace[n]['pc']}")
        # R5 encodes input as 1pp and output as 2pp. Stop at the next fetch,
        # since the reference ends before executing the branch target.
        io = [(r["pc"], ("2" if r["write"] == "1" else "1") + r["port"], int(r["value"], 16))
              for r in ports[run] if int(r["ns"]) < int(trace[n]["ns"])]
        compare(label + " external I/O", expected_io, io)
        print(f"PASS {label}, {n} R5 PC/OP pairs, {len(io)} external transfers, next PC 00176")
        if run == "1":
            cold = actual
        else:
            compare(label + " vs cold PC/OP", cold, actual)


if __name__ == "__main__":
    event = read_reference()
    check_mode(event, False)
    check_mode(event, True)
