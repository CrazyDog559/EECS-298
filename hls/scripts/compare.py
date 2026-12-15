#!/usr/bin/env python3
"""Generated-vs-hand-tuned comparison tables and figures.

    python3 scripts/compare.py results/baseline_vitis_2025.2.csv [results/generated_vitis_2025.2.csv]

Both inputs use the columns written by collect_vitis_results.py (block, unroll, latency_worst,
DSP, BRAM_18K, LUT, FF, ...). Run with only the baseline CSV to get baseline-only figures; add the
generated CSV once the CUDA2HLS designs have been synthesized and the same script also writes
results/comparison.csv (generated / hand-tuned ratios) and adds the generated series to every plot.

Outputs (next to the first CSV, in a figures/ folder):
  figures/latency_vs_unroll.png   latency in cycles at each unroll factor, one panel per kernel
  figures/latency_vs_dsp.png      latency against DSP slices used: the area/speed trade-off
  comparison.csv                  only when a generated CSV is given
"""
import csv
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.ticker import FuncFormatter  # noqa: E402

BLOCKS = ("matmul", "conv2d")
TITLES = {"matmul": "matmul (16×16)", "conv2d": "conv2d (3→8 ch, 32×32, 3×3)"}
CLOCK_MHZ = 200

# Reference palette, categorical slots 1 and 2, light mode. Fixed order: hand-tuned is always
# slot 1, generated is always slot 2, so a figure without the generated series never repaints.
SERIES = {
    "Hand-tuned HLS": {"color": "#257de0", "marker": "o", "short": "hand-tuned"},
    "Generated (CUDA2HLS)": {"color": "#f47230", "marker": "s", "short": "generated"},
}
TEXT = "#1f1f1f"
TEXT_2 = "#6b6b6b"
GRID = "#e6e6e6"
RATIO_FIELDS = ("latency_worst", "DSP", "BRAM_18K", "LUT", "FF")


def load(path):
    rows = {}
    with open(path, newline="") as handle:
        for row in csv.DictReader(handle):
            if row["block"] in BLOCKS and row.get("latency_worst"):
                rows[(row["block"], int(row["unroll"]))] = row
    return rows


def style(ax):
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        ax.spines[side].set_color(GRID)
    ax.tick_params(colors=TEXT_2, labelsize=9, length=0, pad=6)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)


def thousands(x, _):
    return f"{x / 1000:,.0f}k" if x >= 10000 else f"{x:,.0f}"


def series_points(rows, block):
    pts = sorted((u, r) for (b, u), r in rows.items() if b == block)
    return [u for u, _ in pts], [r for _, r in pts]


def plot_latency_vs_unroll(datasets, out):
    fig, axes = plt.subplots(1, len(BLOCKS), figsize=(10, 4), constrained_layout=True)
    for ax, block in zip(axes, BLOCKS):
        style(ax)
        for name, rows in datasets.items():
            xs, rs = series_points(rows, block)
            if not xs:
                continue
            ys = [int(r["latency_worst"]) for r in rs]
            spec = SERIES[name]
            ax.plot(xs, ys, color=spec["color"], linewidth=2, marker=spec["marker"], markersize=8,
                    markeredgecolor="white", markeredgewidth=2, label=name, zorder=3)
            # Baseline-only figure: direct label on the last point with the x1 -> x8 speedup.
            # With two series the gap between the lines is the story (ratios in comparison.csv).
            if len(ys) > 1 and len(datasets) == 1:
                ax.annotate(f"{ys[0] / ys[-1]:.2f}× faster at ×{xs[-1]}", (xs[-1], ys[-1]),
                            textcoords="offset points", xytext=(4, -18), ha="right", va="top",
                            fontsize=8.5, color=TEXT)
        ax.set_xscale("log", base=2)
        ax.set_xticks([1, 2, 4, 8], ["×1", "×2", "×4", "×8"])
        ax.set_ylim(0, ax.get_ylim()[1] * 1.08)
        ax.yaxis.set_major_formatter(FuncFormatter(thousands))
        ax.set_title(TITLES[block], loc="left", fontsize=11, color=TEXT, fontweight="bold")
        ax.set_xlabel("Unroll factor (inner loop)", fontsize=9, color=TEXT_2)
    axes[0].set_ylabel(f"Latency (cycles @ {CLOCK_MHZ} MHz)", fontsize=9, color=TEXT_2)
    if len(datasets) > 1:
        axes[0].legend(frameon=False, fontsize=9, labelcolor=TEXT, loc="upper right")
    fig.suptitle("Latency vs. unroll factor — Vitis HLS 2025.2, Kria K26 (xck26), synthesis estimate",
                 x=0.01, ha="left", fontsize=10, color=TEXT_2)
    fig.savefig(out, dpi=200, facecolor="white")
    plt.close(fig)


def plot_latency_vs_dsp(datasets, out):
    fig, axes = plt.subplots(1, len(BLOCKS), figsize=(10, 4), constrained_layout=True)
    for ax, block in zip(axes, BLOCKS):
        style(ax)
        for name, rows in datasets.items():
            xs_u, rs = series_points(rows, block)
            if not rs:
                continue
            dsp = [int(r["DSP"]) for r in rs]
            lat = [int(r["latency_worst"]) for r in rs]
            spec = SERIES[name]
            ax.plot(dsp, lat, color=spec["color"], linewidth=2, marker=spec["marker"], markersize=8,
                    markeredgecolor="white", markeredgewidth=2, label=name, zorder=3)
            for u, d, l in zip(xs_u, dsp, lat):
                ax.annotate(f"×{u}", (d, l), textcoords="offset points", xytext=(6, 6),
                            fontsize=8.5, color=TEXT_2)
        ax.set_ylim(0, ax.get_ylim()[1] * 1.1)
        ax.set_xlim(0, ax.get_xlim()[1] * 1.08)
        ax.yaxis.set_major_formatter(FuncFormatter(thousands))
        ax.set_title(TITLES[block], loc="left", fontsize=11, color=TEXT, fontweight="bold")
        ax.set_xlabel("DSP slices used (K26 has 1,248)", fontsize=9, color=TEXT_2)
    axes[0].set_ylabel(f"Latency (cycles @ {CLOCK_MHZ} MHz)", fontsize=9, color=TEXT_2)
    if len(datasets) > 1:
        axes[0].legend(frameon=False, fontsize=9, labelcolor=TEXT, loc="upper right")
    fig.suptitle("Area/speed trade-off: each point is one unroll factor",
                 x=0.01, ha="left", fontsize=10, color=TEXT_2)
    fig.savefig(out, dpi=200, facecolor="white")
    plt.close(fig)


def write_comparison(base, gen, out):
    fields = ["block", "unroll"]
    for f in RATIO_FIELDS:
        fields += [f"{f}_handtuned", f"{f}_generated", f"{f}_ratio"]
    rows = []
    for key in sorted(set(base) & set(gen), key=lambda k: (BLOCKS.index(k[0]), k[1])):
        row = {"block": key[0], "unroll": key[1]}
        for f in RATIO_FIELDS:
            b, g = base[key].get(f, ""), gen[key].get(f, "")
            row[f"{f}_handtuned"], row[f"{f}_generated"] = b, g
            row[f"{f}_ratio"] = f"{float(g) / float(b):.2f}" if b and g and float(b) else ""
        rows.append(row)
    with open(out, "w", newline="") as handle:
        writer = csv.DictWriter(handle, fields)
        writer.writeheader()
        writer.writerows(rows)
    print(f"wrote {len(rows)} rows to {out}")


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    base_path = Path(sys.argv[1])
    datasets = {"Hand-tuned HLS": load(base_path)}
    if len(sys.argv) == 3:
        datasets["Generated (CUDA2HLS)"] = load(sys.argv[2])
    figures = base_path.parent / "figures"
    figures.mkdir(exist_ok=True)
    plot_latency_vs_unroll(datasets, figures / "latency_vs_unroll.png")
    plot_latency_vs_dsp(datasets, figures / "latency_vs_dsp.png")
    print(f"wrote figures to {figures}")
    if len(datasets) == 2:
        write_comparison(datasets["Hand-tuned HLS"], datasets["Generated (CUDA2HLS)"],
                         base_path.parent / "comparison.csv")


if __name__ == "__main__":
    main()
