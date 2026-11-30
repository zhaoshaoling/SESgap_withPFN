"""Run atlas-loading prediction for one SES, tail and threshold."""
import argparse
from pathlib import Path

import numpy as np
import pandas as pd

from PLSr1_CZ_Random_RegressCovariates_1 import PLSr1_KFold_RandomCV_MultiTimes

PROJECT = Path("/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed")
SES_FIELDS = {"INR": "adjIncome", "Edu": "meanParentEdu", "ADI": "reshist_addr1_adi_perc"}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ses", choices=SES_FIELDS, default="INR")
    parser.add_argument("--tail", choices=("low", "high"), default="high")
    parser.add_argument("--percent", type=int, choices=(20, 25, 30), default=20)
    parser.add_argument("--permutation", action="store_true")
    args = parser.parse_args()

    data = PROJECT / "step00_getSubjData/s07_getAtlasFeature4Predict"
    group = f"{args.tail}{args.percent}_General"
    labels_dir = data / "topoLabel/demo_subgroup" / str(args.percent)
    labels = pd.read_csv(labels_dir / f"topoLabel_{args.ses}_{group}.csv")
    covariates = pd.read_csv(labels_dir / f"covariates_{args.ses}_{group}.csv")
    if not labels["subject_id"].equals(covariates["subject_id"]):
        raise ValueError("Labels and covariates must have identical subject order")
    fields = ["age", "sex", "motion", "site_id"]
    matrix = data / "atlasLoading_fs5" / args.ses / f"AtlasLoading_{group}.mat"

    name = "SES_All_RegressCovariates_RandomCV"
    if args.permutation:
        name += "_Permutation"
    analysis = PROJECT / "step01_PLSprediction" / f"atlasLoading{args.percent}"
    result = analysis / args.ses / f"results_{args.tail}" / "PLSr1/AtlasLoading" / name
    PLSr1_KFold_RandomCV_MultiTimes(
        str(matrix), labels[SES_FIELDS[args.ses]].to_numpy(),
        covariates[fields].to_numpy(dtype=float), 2, np.arange(1, 11),
        1000 if args.permutation else 101, str(result), 1, int(args.permutation),
    )

if __name__ == "__main__":
    main()
