#!/usr/bin/env python3
"""Collect Vitis HLS synthesis reports into one CSV: extract_reports.py <build_dir> <output_csv>"""
import csv
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

RESOURCES = ("BRAM_18K", "DSP", "FF", "LUT", "URAM")
FIELDS = (
    "block", "part", "target_ns", "estimated_ns",
    "latency_best", "latency_worst", "interval_min", "interval_max",
    *RESOURCES,
)


def text(root, path):
    node = root.find(path)
    return node.text.strip() if node is not None and node.text else ""


def resource(root, name):
    # Older releases report DSP as DSP48E.
    return text(root, f"AreaEstimates/Resources/{name}") or (
        text(root, "AreaEstimates/Resources/DSP48E") if name == "DSP" else ""
    )


def parse(report):
    root = ET.parse(report).getroot()
    latency = "PerformanceEstimates/SummaryOfOverallLatency"
    row = {
        "block": report.parent.parent.parent.parent.name,
        "part": text(root, "UserAssignments/Part"),
        "target_ns": text(root, "UserAssignments/TargetClockPeriod"),
        "estimated_ns": text(root, "PerformanceEstimates/SummaryOfTimingAnalysis/EstimatedClockPeriod"),
        "latency_best": text(root, f"{latency}/Best-caseLatency"),
        "latency_worst": text(root, f"{latency}/Worst-caseLatency"),
        "interval_min": text(root, f"{latency}/Interval-min"),
        "interval_max": text(root, f"{latency}/Interval-max"),
    }
    row.update({name: resource(root, name) for name in RESOURCES})
    return row


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    build, output = Path(sys.argv[1]), Path(sys.argv[2])

    # <block>/baseline/syn/report/<block>_csynth.xml is the top-level report for that block.
    reports = sorted(
        path for path in build.glob("*/baseline/syn/report/*_csynth.xml")
        if path.name == f"{path.parts[-5]}_csynth.xml"
    )
    if not reports:
        sys.exit(f"no synthesis reports under {build}; run 'make csynth' first")

    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, FIELDS)
        writer.writeheader()
        writer.writerows(parse(report) for report in reports)
    print(f"wrote {len(reports)} blocks to {output}")


if __name__ == "__main__":
    main()
