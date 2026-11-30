"""Plot 101 random-CV correlations for baseline p-factor quartile groups.

Run with /opt/anaconda3/bin/python Fig2A_prediction_accuracy_quartiles.py
Use --ses ADI (or Edu, INR) to export just one SES panel.
"""
import argparse
import os
from pathlib import Path

os.environ.setdefault("MPLCONFIGDIR", "/tmp/fig2a_matplotlib")
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import MultipleLocator, FormatStrFormatter
import numpy as np
from scipy.io import loadmat

PROJECT = Path(os.environ.get("BRAINENV_FIGURE_ROOT", Path(__file__).resolve().parents[3] / "figurePlot"))
DEFAULT_INPUT = PROJECT / "data/2A_AccHist/Corr_OverallSES_Actual/atlasLoading25"
DEFAULT_OUTPUT = Path(__file__).resolve().parent / "output"
# Lightest red/blue bands in the supplied palette.
COLORS = {"high": "#F3C1BA", "low": "#A9C3DC"}
VARIABLE = "Corr_OverallSES_Actual"
FILENAME = "2Fold_RandomCV_Corr_MAE_Actual.mat"
# Shared limits make the three SES panels directly comparable.
XLIM = (0.10, 0.32)


def read_correlations(input_dir, ses, group):
    path = input_dir / ses / group / FILENAME
    values = np.asarray(loadmat(path)[VARIABLE], dtype=float).reshape(-1)
    if values.size != 101 or not np.isfinite(values).all():
        raise ValueError(f"{path}: expected 101 finite correlations")
    if np.any(np.abs(values) > 1):
        raise ValueError(f"{path}: correlations outside [-1, 1]")
    if values.min() < XLIM[0] or values.max() > XLIM[1]:
        raise ValueError(f"{path}: adjust XLIM to show every observation")
    return values


def plot_panel(ax, data, ses):
    for position, group in [(2, "high"), (1, "low")]:
        ax.boxplot(
            data[group], positions=[position], vert=False, widths=0.43,
            patch_artist=True, whis=1.5, showcaps=False,
            boxprops={"facecolor": COLORS[group], "edgecolor": "#333333", "linewidth": 0.8},
            medianprops={"color": "#333333", "linewidth": 1.2},
            whiskerprops={"color": "#555555", "linewidth": 0.8},
            flierprops={"marker": "o", "markersize": 4.2, "markerfacecolor": "none",
                        "markeredgecolor": "#333333", "markeredgewidth": 0.8},
        )
    ax.set_yticks([2, 1], ["Highest\nquartile", "Lowest\nquartile"])
    ax.set_ylim(0.4, 2.6)
    ax.set_xlim(*XLIM)
    ax.set_xlabel("Prediction Accuracy (r)", labelpad=4)
    ax.set_title({"ADI": "Neighborhood Disadvantage", "INR": "Family Income",
                  "Edu": "Parental Education"}[ses], fontsize=11, pad=7)
    ax.xaxis.set_major_locator(MultipleLocator(0.05))
    ax.xaxis.set_minor_locator(MultipleLocator(0.025))
    ax.xaxis.set_major_formatter(FormatStrFormatter("%.2f"))
    ax.grid(axis="x", which="both", color="#D5D5D5", linewidth=0.65)
    ax.set_axisbelow(True)
    ax.tick_params(axis="y", length=0, pad=7)
    ax.tick_params(axis="x", labelsize=9, width=0.6, length=3)
    for name in ("top", "right", "left"):
        ax.spines[name].set_visible(False)
    ax.spines["bottom"].set_color("#777777")
    ax.spines["bottom"].set_linewidth(0.65)


def save_formats(fig, output_dir, stem):
    for suffix in ("pdf",):
        fig.savefig(output_dir / f"{stem}.{suffix}", dpi=600,
                    bbox_inches="tight", facecolor="white")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input-dir", type=Path, default=DEFAULT_INPUT)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--ses", nargs="+", choices=["ADI", "Edu", "INR"],
                        default=["ADI", "INR", "Edu"])
    args = parser.parse_args()
    data = {ses: {group: read_correlations(args.input_dir, ses, group)
                  for group in ("high", "low")} for ses in args.ses}
    args.output_dir.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({"font.family": "Arial", "font.size": 10,
                         "pdf.fonttype": 42, "ps.fonttype": 42, "svg.fonttype": "none"})
    for ses in args.ses:
        fig, ax = plt.subplots(figsize=(3.5, 1.75), layout="constrained")
        plot_panel(ax, data[ses], ses)
        save_formats(fig, args.output_dir, f"Fig2B_upper_prediction_accuracy_{ses}")
        plt.close(fig)
    if len(args.ses) > 1:
        fig, axes = plt.subplots(1, len(args.ses), figsize=(3.5 * len(args.ses), 1.75),
                                 layout="constrained", squeeze=False)
        for ax, ses in zip(axes[0], args.ses):
            plot_panel(ax, data[ses], ses)
        save_formats(fig, args.output_dir, "Fig2B_upper_prediction_accuracy")
        plt.close(fig)
    print(f"Saved PDF plots to {args.output_dir}")


if __name__ == "__main__":
    main()
