"""ADI two-fold actual/predicted scores as group-specific hexagonal count plots."""
import os
import csv
from pathlib import Path
os.environ.setdefault("MPLCONFIGDIR", "/tmp/fig2a_matplotlib")
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap, Normalize
import numpy as np
from scipy.io import loadmat
from scipy import stats

ROOT = Path(os.environ.get("BRAINENV_FIGURE_ROOT", Path(__file__).resolve().parents[3] / "figurePlot"))
DATA = ROOT / "data/2A_medianPred/atlasLoading/ADI"
OUT = Path(__file__).resolve().parent / "output"
GROUPS = [("low", "Time_87", "#A9C3DC", "#477AA7"),
          ("high", "Time_13", "#F3C1BA", "#B44C49")]


def main():
    data = {}
    for group, time, _, _ in GROUPS:
        folds = []
        for fold in (0, 1):
            mat = loadmat(DATA / f"results_{group}" / time / f"Fold_{fold}_Score.mat")
            x = np.asarray(mat["Test_Score"], dtype=float).ravel()
            y = np.asarray(mat["Predict_Score"], dtype=float).ravel()
            if x.size != y.size or not np.isfinite(x).all() or not np.isfinite(y).all():
                raise ValueError("Expected aligned finite actual/predicted scores")
            folds.append((x, y))
        data[group] = tuple(np.concatenate([fold[i] for fold in folds]) for i in (0, 1))
    y_all = np.concatenate([y for x, y in data.values()])
    margin = np.ptp(y_all) * .05
    extent = (0, 100, y_all.min()-margin, y_all.max()+margin)
    plt.rcParams.update({"font.family":"Arial", "font.size":10,
                         "pdf.fonttype":42, "svg.fonttype":"none"})
    fig, ax = plt.subplots(figsize=(4.6, 4.7), layout="constrained")
    axes = [ax, ax]
    hexes, summaries = [], []
    for ax, (group, _, light, dark) in zip(axes, GROUPS):
        x, y = data[group]
        if x.min() < 0 or x.max() > 100:
            raise ValueError("Actual ADI outside plotting limits")
        # Lightly tinted low-count bins keep the palette readable on white.
        start_color = "#E5EDF5" if group == "low" else "#F8E4E0"
        cmap = LinearSegmentedColormap.from_list(group, [start_color, light, dark])
        h = ax.hexbin(x, y, gridsize=(35, 22), extent=extent, mincnt=1, cmap=cmap,
                      linewidths=.18, edgecolors="none", alpha=.80)
        hexes.append(h)
        fit = stats.linregress(x, y)
        grid = np.linspace(0,100,200)
        prediction = fit.intercept + fit.slope * grid
        residual_sd = np.sqrt(np.sum((y-fit.intercept-fit.slope*x)**2)/(len(x)-2))
        se = residual_sd * np.sqrt(1/len(x)+(grid-x.mean())**2/np.sum((x-x.mean())**2))
        ci = stats.t.ppf(.975,len(x)-2)*se
        ax.fill_between(grid,prediction-ci,prediction+ci,color=dark,alpha=.18,zorder=3)
        ax.plot(grid,prediction,color=dark,lw=1.5,zorder=4, label=f"{group.title()} p factor")
        ax.text(.03, .97 if group == "low" else .90,
                f"{group.title()} p factor: r = {fit.rvalue:.2f}",
                ha="left", va="top", transform=ax.transAxes, fontsize=9, color=dark)
        ax.set(xlim=extent[:2],ylim=extent[2:],xlabel="Actual Area Deprivation Index")
        ax.set_xticks([0,25,50,75,100])
        ax.grid(axis="y",color="#DDDDDD",linewidth=.6)
        ax.set_axisbelow(True)
        ax.spines[["top","right"]].set_visible(False)
        summaries.append(dict(Group=group,N=len(x),Pearson_r=fit.rvalue,
                              P_two_sided=fit.pvalue,Slope=fit.slope,Intercept=fit.intercept))
    # Use the same count range across both groups.
    max_count=max(float(h.get_array().max()) for h in hexes)
    for h in hexes:
        h.set_norm(Normalize(vmin=1,vmax=max_count))
    # Match axes height/width to the hexagonal lattice geometry.
    ax.set_box_aspect(1.1)
    for h, location, label in zip(
            hexes, ("left", "right"), ("Low count", "High count")):
        bar = fig.colorbar(h, ax=ax, location=location, fraction=.045,
                           pad=.12 if location == "left" else .04, shrink=.80)
        bar.set_label(label, fontsize=9)
        bar.ax.tick_params(labelsize=8)
    ax.legend(frameon=False, loc="upper center", bbox_to_anchor=(.5,1.12),
              ncol=2, fontsize=9)
    ax.set_title("ADI", fontsize=11, pad=30)
    axes[0].set_ylabel("Predicted Area Deprivation Index")
    OUT.mkdir(parents=True,exist_ok=True)
    for ext in ("pdf",):
        fig.savefig(OUT/f"Fig2A_ADI_predictions.{ext}",dpi=600,bbox_inches="tight")
    plt.close(fig)
    with (OUT/"Fig2A_ADI_predictions_statistics.csv").open("w",newline="") as f:
        writer=csv.DictWriter(f,fieldnames=list(summaries[0]))
        writer.writeheader()
        writer.writerows(summaries)
    print(summaries)


if __name__ == "__main__":
    main()
