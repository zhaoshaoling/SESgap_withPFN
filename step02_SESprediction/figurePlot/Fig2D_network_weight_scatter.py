"""Plot centered network weights and S–A ranks using the archived spin results."""
import os
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap, Normalize
import numpy as np
import pandas as pd
from scipy import stats
from scipy.io import loadmat

ROOT = Path(os.environ.get("BRAINENV_FIGURE_ROOT", Path(__file__).resolve().parents[3] / "figurePlot"))
DATA = ROOT / "data/2D_SumofWeight/s021_SumofWeight_perm/top25"
OUT = Path(__file__).resolve().parent / "output"
PANELS = {"ADI": "Neighborhood Disadvantage", "INR": "Family Income",
          "Edu": "Parental Education"}
PALETTE = LinearSegmentedColormap.from_list("sa_rank", ["#FFC533", "#D9A15E", "#B67D86", "#873491"])


def centered(values):
    return values - values.mean()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    fig, axes = plt.subplots(1, 3, figsize=(10, 3.3), layout="constrained")
    summaries = []
    for ax, (ses, title) in zip(axes, PANELS.items()):
        for group, marker, color, linestyle, label in (
            ("low", "^", "#477AA7", "-", "Lowest quartile"),
            ("high", "o", "#B44C49", "--", "Highest quartile"),
        ):
            source = pd.read_csv(DATA / f"medianWeight_AbsSum_SAaxis_{ses}_results_{group}.csv")
            ranks = source["SArank"].to_numpy()
            weights = source["medianWeightSum"].to_numpy()
            if len(ranks) != 17 or not np.isfinite(ranks).all() or not np.isfinite(weights).all():
                raise ValueError(f"Expected 17 finite network rows for {ses}/{group}")
            spin = loadmat(DATA / f"{ses}_results_{group}_SumofWeight_R_perm10k_total.mat")
            rho = stats.spearmanr(ranks, weights).statistic
            if not np.isclose(rho, spin["R_actual"].item()):
                raise ValueError(f"Spin data and observed data disagree for {ses}/{group}")
            p = spin["perm_PValue"].item()
            x, y = centered(ranks) / 10, centered(weights)
            ax.scatter(x, y, c=ranks, cmap=PALETTE, norm=Normalize(7775, 51378),
                       marker=marker, s=30, edgecolors="white", linewidths=.3, zorder=3)
            fit = stats.linregress(x, y)
            grid = np.array([x.min(), x.max()])
            ax.plot(grid, fit.intercept + fit.slope * grid, linestyle=linestyle,
                    color=color, label=label)
            p_label = "< .01" if p < .01 else f"= {p:.2f}"
            ax.text(.04 if group == "high" else .97, .97 if group == "high" else .07,
                    f"{label}: r = {rho:.2f}\np spin {p_label}", transform=ax.transAxes,
                    fontsize=8, va="top" if group == "high" else "bottom",
                    ha="left" if group == "high" else "right")
            summaries.append({"SES": ses, "Group": group, "Spearman_r": rho, "Spin_p": p})
        ax.axhline(0, color="#BBBBBB", linewidth=.6, zorder=0)
        ax.axvline(0, color="#BBBBBB", linewidth=.6, zorder=0)
        ax.set(title=title, xlabel="Average S–A rank (centered, ÷10)",
               ylabel="Sum of weights (centered)", ylim=(-10, 10))
        ax.spines[["top", "right"]].set_visible(False)
    axes[-1].legend(frameon=False, loc="upper center", bbox_to_anchor=(.5, 1.30), ncol=2)
    fig.savefig(OUT / "Fig2D_network_weight_scatter.pdf", bbox_inches="tight", pad_inches=.12)
    plt.close(fig)
    pd.DataFrame(summaries).to_csv(OUT / "Fig2D_network_weight_scatter_statistics.csv", index=False)


if __name__ == "__main__":
    main()
