#!/usr/bin/env python3
"""Turn a results/vitis_<version>/ folder (from run_baseline_win.tcl) into one CSV.

    python3 scripts/collect_vitis_results.py results/vitis_2025.2 results/baseline_vitis_2025.2.csv

One row per run (<block>_x<unroll>): synthesis estimate, achieved II of the block's inner loop,
resources (and % of the K26), and co-simulation result. Columns line up with unroll_sweep.csv so
the 2025.2 and 2023.1 baselines can be compared directly.
"""
import csv
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

INNER_LOOP = {"axpy": "AXPY_LOOP", "matmul": "COL", "conv2d": "PIXEL_X"}
RESOURCES = ("BRAM_18K", "DSP", "FF", "LUT", "URAM")
FIELDS = (
    "block", "unroll", "csim_pass", "inner_ii", "inner_depth", "target_ns", "estimated_ns",
    "latency_best", "latency_worst", "interval_min",
    *RESOURCES, *(f"{r}_pct" for r in RESOURCES),
    "cosim_status", "cosim_min", "cosim_avg", "cosim_max",
)


def text(root, path):
    node = root.find(path)
    return node.text.strip() if node is not None and node.text else ""


def synth(run_dir, block):
    report = run_dir / f"{block}_csynth.xml"
    if not report.exists():
        return {}
    root = ET.parse(report).getroot()
    lat = "PerformanceEstimates/SummaryOfOverallLatency"
    row = {
        "target_ns": text(root, "UserAssignments/TargetClockPeriod"),
        "estimated_ns": text(root, "PerformanceEstimates/SummaryOfTimingAnalysis/EstimatedClockPeriod"),
        "latency_best": text(root, f"{lat}/Best-caseLatency"),
        "latency_worst": text(root, f"{lat}/Worst-caseLatency"),
        "interval_min": text(root, f"{lat}/Interval-min"),
    }
    for r in RESOURCES:
        used = text(root, f"AreaEstimates/Resources/{r}")
        avail = text(root, f"AreaEstimates/AvailableResources/{r}")
        row[r] = used
        row[f"{r}_pct"] = f"{100 * int(used) / int(avail):.2f}" if used and avail and int(avail) else ""
    return row


def inner_loop(run_dir, block):
    report = run_dir / f"{block}_Pipeline_{INNER_LOOP[block]}_csynth.xml"
    if not report.exists():
        return {"inner_ii": "", "inner_depth": ""}
    root = ET.parse(report).getroot()
    ii = depth = ""
    for node in root.iter():
        if node.tag == "PipelineII" and not ii:
            ii = (node.text or "").strip()
        if node.tag == "PipelineDepth" and not depth:
            depth = (node.text or "").strip()
    return {"inner_ii": ii, "inner_depth": depth}


def cosim(run_dir, block):
    report = run_dir / f"{block}_cosim.rpt"
    empty = {"cosim_status": "", "cosim_min": "", "cosim_avg": "", "cosim_max": ""}
    if not report.exists():
        return empty
    for line in report.read_text(errors="replace").splitlines():
        cells = [c.strip() for c in line.split("|")]
        if len(cells) > 6 and cells[1] == "Verilog":
            vals = [("" if c in ("NA", "x") else c) for c in cells[3:6]]
            return {"cosim_status": cells[2], "cosim_min": vals[0], "cosim_avg": vals[1], "cosim_max": vals[2]}
    return empty


def csim_pass(run_dir, block):
    log = run_dir / f"{block}_csim.log"
    return "yes" if log.exists() and f"{block}: PASS" in log.read_text(errors="replace") else "no"


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    results, output = Path(sys.argv[1]), Path(sys.argv[2])
    rows = []
    for run_dir in sorted(p for p in results.iterdir() if p.is_dir()):
        m = re.fullmatch(r"(axpy|matmul|conv2d)_x(\d+)", run_dir.name)
        if not m:
            continue
        block, unroll = m.group(1), int(m.group(2))
        row = {"block": block, "unroll": unroll, "csim_pass": csim_pass(run_dir, block)}
        row.update(inner_loop(run_dir, block))
        row.update(synth(run_dir, block))
        row.update(cosim(run_dir, block))
        rows.append(row)
    order = {"axpy": 0, "matmul": 1, "conv2d": 2}
    rows.sort(key=lambda r: (order[r["block"]], r["unroll"]))
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, FIELDS)
        writer.writeheader()
        writer.writerows(rows)
    print(f"wrote {len(rows)} rows to {output}")


if __name__ == "__main__":
    main()
