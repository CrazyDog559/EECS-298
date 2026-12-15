#!/usr/bin/env python3
"""Write the co-simulation and sweep CSVs: collect_sweeps.py <build folder> <results folder>

Reads <build>/<block>/baseline (from make cosim) and <build>/sweeps (from make sweep), and writes
cosim.csv, clock_sweep.csv, unroll_sweep.csv and converter_axpy_unroll.csv. A missing run leaves
its cells empty, so gaps show in the CSV.
"""
import csv
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

BLOCKS = ("axpy", "matmul", "conv2d")
FACTORS = (1, 2, 4, 8)
PERIODS = ("10", "5", "3.33", "2.5")
RESOURCES = ("BRAM_18K", "DSP", "FF", "LUT")
INNER_LOOP = {"axpy": "AXPY_LOOP", "matmul": "COL", "conv2d": "PIXEL_X"}


def text(root, path):
    node = root.find(path)
    return node.text.strip() if node is not None and node.text else ""


def synth(project, block):
    """Top-level synthesis figures, or {} if the report is missing."""
    report = project / "baseline/syn/report" / f"{block}_csynth.xml"
    if not report.exists():
        return {}
    root = ET.parse(report).getroot()
    latency = "PerformanceEstimates/SummaryOfOverallLatency"
    row = {
        "estimated_ns": text(root, "PerformanceEstimates/SummaryOfTimingAnalysis/EstimatedClockPeriod"),
        "latency_best": text(root, f"{latency}/Best-caseLatency"),
        "latency_worst": text(root, f"{latency}/Worst-caseLatency"),
    }
    row.update({r: text(root, f"AreaEstimates/Resources/{r}") for r in RESOURCES})
    return row


def loop_latency(project, block, loop):
    """Worst-case latency of one pipelined loop module, from its own report."""
    report = project / "baseline/syn/report" / f"{block}_Pipeline_{loop}_csynth.xml"
    if not report.exists():
        return ""
    return text(ET.parse(report).getroot(), "PerformanceEstimates/SummaryOfOverallLatency/Worst-caseLatency")


def cosim(project, block):
    report = project / "baseline/sim/report" / f"{block}_cosim.rpt"
    if report.exists():
        for line in report.read_text().splitlines():
            cells = [c.strip() for c in line.split("|")]
            if len(cells) > 6 and cells[1] == "Verilog":
                return {"cosim_status": cells[2], "cosim_min": cells[3], "cosim_avg": cells[4], "cosim_max": cells[5]}
    return {"cosim_status": "", "cosim_min": "", "cosim_avg": "", "cosim_max": ""}


def pipelining(log, loop):
    """Achieved II and depth of a loop, from the Vitis log of its synthesis."""
    if not log.exists():
        return "", ""
    found = re.findall(r"Final II = (\d+), Depth = (\d+), loop '([^']+)'", log.read_text())
    hits = [(ii, depth) for ii, depth, name in found if name == loop]
    return hits[-1] if hits else ("", "")


def passed(log, name):
    return "yes" if log.exists() and f"{name}: PASS" in log.read_text() else "no"


def write(path, fields, rows):
    with path.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fields)
        writer.writeheader()
        writer.writerows(rows)
    print(f"wrote {len(rows)} rows to {path}")


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    build, results = Path(sys.argv[1]), Path(sys.argv[2])
    sweeps = build / "sweeps"
    results.mkdir(parents=True, exist_ok=True)

    write(results / "cosim.csv", ("block", "cosim_status", "cosim_min", "cosim_avg", "cosim_max"),
          [{"block": b, **cosim(build / b, b)} for b in BLOCKS])

    clock = []
    for p in PERIODS:
        for b in BLOCKS:
            clock.append({"target_ns": p, "block": b, **synth(sweeps / f"clock_{p}" / b, b)})
    write(results / "clock_sweep.csv",
          ("target_ns", "block", "estimated_ns", "latency_best", "latency_worst", *RESOURCES), clock)

    unroll = []
    for b in BLOCKS:
        for u in FACTORS:
            name = f"unroll_{b}_x{u}"
            project = sweeps / name / b
            ii, depth = pipelining(sweeps / "logs" / f"{name}_cosim.log", INNER_LOOP[b])
            unroll.append({"block": b, "unroll": u, "csim_pass": passed(sweeps / "logs" / f"{name}_csim.log", b),
                           "inner_ii": ii, "inner_depth": depth, **synth(project, b), **cosim(project, b)})
    write(results / "unroll_sweep.csv",
          ("block", "unroll", "csim_pass", "inner_ii", "inner_depth", "estimated_ns", "latency_best", "latency_worst",
           *RESOURCES, "cosim_status", "cosim_min", "cosim_avg", "cosim_max"), unroll)

    experiment = []
    for u in FACTORS:
        name = f"unroll_axpy_unroll_x{u}"
        project = sweeps / name / "axpy_unroll"
        experiment.append({"unroll": u, "csim_pass": passed(sweeps / "logs" / f"{name}_csim.log", "axpy_unroll"),
                           **synth(project, "axpy_unroll"),
                           **{f"{loop.lower()}_cycles": loop_latency(project, "axpy_unroll", loop)
                              for loop in ("LOAD", "COMPUTE", "STORE")}})
    write(results / "converter_axpy_unroll.csv",
          ("unroll", "csim_pass", "estimated_ns", "latency_best", "latency_worst", "load_cycles", "compute_cycles",
           "store_cycles", *RESOURCES), experiment)


if __name__ == "__main__":
    main()
