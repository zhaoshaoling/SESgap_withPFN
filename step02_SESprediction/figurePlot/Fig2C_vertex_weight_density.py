"""Pooled light neutral-gray KDE background; separate raw-weight OLS fits with 95% mean CI, raw weights and display limits from original noncentered analysis.
OLS y ~ gradient * high: 1-df interaction F=t^2, nonrobust vertex-level inference.
Spin significance is supplied separately; it does not correct the interaction.
Display y range .003–.024; all valid vertices used for model fitting.
No shifts, rescaling of slopes, or forced-zero regression.
"""
import os
from pathlib import Path
os.environ.setdefault("MPLCONFIGDIR","/tmp/fig2a_matplotlib")
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
import numpy as np
import pandas as pd
import statsmodels.formula.api as smf
from scipy import stats
from scipy.io import loadmat
ROOT=Path(os.environ.get("BRAINENV_FIGURE_ROOT", Path(__file__).resolve().parents[3] / "figurePlot"))
DATA=ROOT/"data/2B2_contributionWeight/s022_contributionWeight/atlasLoading"
SPIN=ROOT/"data/2B2_contributionWeight/s022_contributionWeight_perm/top25"
OUT= Path(__file__).resolve().parent / "output"
COLORS={"low":("#A9C3DC","#477AA7"),"high":("#F3C1BA","#B44C49")}


def main():
    plt.rcParams.update({"font.family":"Arial","font.size":10,"pdf.fonttype":42,
                         "svg.fonttype":"none"})
    prepared={}
    records=[]
    for ses in ("ADI","INR","Edu"):
        groups=[]
        for group in ("low","high"):
            df=pd.read_csv(DATA/f"contributionWeight_{ses}_results_{group}_SAgradient10k.csv")
            assert len(df)==20484
            df=df.replace([np.inf,-np.inf],np.nan).dropna(subset=["gradient","contributionWeight"])
            df["high"]=int(group=="high")
            groups.append(df)
        df=pd.concat(groups,ignore_index=True)
        df["weight"]=df.contributionWeight
        model=smf.ols("weight ~ gradient * high",df).fit()
        test=model.f_test("gradient:high = 0")
        prepared[ses]=(df,model,float(test.fvalue),float(test.pvalue))
    ylim=(.003,.024)  # Original density script, CENTER_MODE="none" display range.
    fig,axes=plt.subplots(1,3,figsize=(10.8,4.9),sharex=True,sharey=True,layout="constrained")
    for ax,(ses,(df,model,F,p)) in zip(axes,prepared.items()):
        title={"INR":"Family income","Edu":"Parental education","ADI":"Neighborhood disadvantage"}[ses]

        gx,gy=np.meshgrid(np.linspace(0,60000,110),np.linspace(*ylim,110))
        kde=stats.gaussian_kde(np.vstack([df.gradient,df.weight]))
        density=kde(np.vstack([gx.ravel(),gy.ravel()])).reshape(gx.shape)
        gray=LinearSegmentedColormap.from_list("pooled_gray",["#FCFCFC","#EEEEEE","#DADADA"])
        ax.contourf(gx,gy,density,levels=np.linspace(density.max()*.04,density.max(),6),
                    cmap=gray,alpha=1,zorder=0)
        for group,flag in (("low",0),("high",1)):
            sub=df[df.high==flag]
            _,dark=COLORS[group]
            fit=stats.linregress(sub.gradient,sub.weight)
            x=np.linspace(0,60000,200)
            y=fit.intercept+fit.slope*x
            style="--" if group=="high" else "-"
            residual_sd=np.sqrt(np.sum((sub.weight-fit.intercept-fit.slope*sub.gradient)**2)/(len(sub)-2))
            se=residual_sd*np.sqrt(1/len(sub)+(x-sub.gradient.mean())**2/
                                  np.sum((sub.gradient-sub.gradient.mean())**2))
            ci=stats.t.ppf(.975,len(sub)-2)*se
            ax.fill_between(x,y-ci,y+ci,color=dark,alpha=.15,zorder=3)
            ax.plot(x,y,color=dark,lw=2.1,ls=style,zorder=5,
                    label="Highest quartile" if flag else "Lowest quartile")

            mat=loadmat(SPIN/f"contributionWeight_{ses}_results_{group}_SAgradient_R_perm_total.mat")
            rho=stats.spearmanr(sub.gradient,sub.weight).statistic
            spin_p=float(mat["perm_PValue"].item())
            p_label = "< .001" if spin_p < .001 else f"= {spin_p:.3f}"
            ax.text(.29, .71 if flag else .15, f"ρ = {rho:.2f}\np spin {p_label}",
                    transform=ax.transAxes, fontsize=8)
            records.append(dict(SES=ses,Group=group,N=len(sub),Slope=fit.slope,
                                Intercept=fit.intercept,Spearman_rho=rho,
                                Supplied_spin_p=spin_p,Interaction_F=F,
                                Interaction_df1=1,Interaction_df2=int(model.df_resid),
                                Interaction_p=p,Centering="none",Display_ymin=ylim[0],Display_ymax=ylim[1],
                                Vertices_outside_display=int(((sub.weight<ylim[0]) | (sub.weight>ylim[1])).sum()),
                                Inference="nonrobust OLS interaction"))
        ax.set_title(title,fontsize=12)
        ax.set(xlim=(0,60000),ylim=ylim,xlabel="S–A rank")
        ax.set_xticks([0,20000,40000,60000],["0","20k","40k","60k"])
        ax.set_box_aspect(1.1)
        ax.set_yticks([.005,.010,.015,.020])
        ax.spines[["top","right"]].set_visible(False)
        ax.grid(axis="y",color="#DDDDDD",lw=.5)
        ax.set_axisbelow(True)
        ps=f"{p:.2g}" if p<.001 else f"{p:.4f}"
        ax.text(.03,.96,f"Slope diff. p = {ps}",
                transform=ax.transAxes,va="top",fontsize=9)

        print(ses,F,p)
    handles,labels=axes[0].get_legend_handles_labels()
    fig.legend(handles,labels,loc="upper center",bbox_to_anchor=(.5,1.08),
               ncol=2,fontsize=10,frameon=False)
    axes[0].set_ylabel("Contribution weight")
    OUT.mkdir(parents=True, exist_ok=True)
    for ext in ("pdf",):
        fig.savefig(OUT/f"Fig2C_vertex_weight_density.{ext}",dpi=600,bbox_inches="tight")
    plt.close(fig)
    pd.DataFrame(records).to_csv(OUT/"Fig2C_vertex_weight_density_statistics.csv",index=False)
    for ses,(df,model,F,p) in prepared.items():
        (OUT/f"Fig2C_{ses}_interaction_model.txt").write_text(model.summary().as_text())


if __name__=="__main__":
    main()
