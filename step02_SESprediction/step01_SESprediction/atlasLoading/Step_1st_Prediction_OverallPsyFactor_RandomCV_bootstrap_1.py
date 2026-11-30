# coding: utf-8
"""Run one disjoint random-25% subgroup split for the accuracy-difference null."""

import os
import argparse
import numpy as np
import pandas as pd
import h5py

# 0. paths and parameters: edit here if needed

import PLSr1_CZ_Random_RegressCovariates_1 as PLSr1

# Full-sample input files
FULL_MAT = "/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step00_getSubjData/s07_getAtlasFeature4Predict/atlasLoading_fs5/INR/AtlasLoading_baseline_General.mat"
FULL_LABEL_CSV = "/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step00_getSubjData/s07_getAtlasFeature4Predict/topoLabel/topoLabel_INR_baseline_General.csv"
FULL_COV_CSV = "/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step00_getSubjData/s07_getAtlasFeature4Predict/topoLabel/covariates_INR_baseline_General.csv"

# Output root
OUTPUT_ROOT = "/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step01_PLSprediction/atlasLoading/INR/results_random25_bootstrap"

# Name of SES variable to predict
SES_VAR = "adjIncome"   # or "ses_z_correct", "reshist_addr1_adi_perc"

# HDF5 variable name inside the .mat file, same as your PLS function expects
MAT_VAR_NAME = "AtlasLoading_All_RemoveZeros"

# Random split settings
N_PERM = 1000
GROUP_RATIO = 0.25
BASE_SEED = 20260429

# PLS settings; CVtimes=1 means each fake subgroup is predicted once.
ComponentNumber_Range = np.arange(10) + 1
FoldQuantity = 2
Parallel_Quantity = 1
CVtimes = 1

# Recommended: True creates tiny HDF5 virtual .mat files instead of duplicating huge brain matrices.
# If your cluster HDF5 does not support VDS, set False, but it will consume very large disk space.
USE_VIRTUAL_MAT = False

# 1. helper functions

def get_mat_subject_count(mat_path, var_name):
    """Return number of subjects assuming original dataset is stored as feature x subject."""
    with h5py.File(mat_path, "r") as f:
        dset = f[var_name]
        n_features, n_subjects = dset.shape
        dtype = dset.dtype
    return n_subjects, n_features, dtype

def make_virtual_mat_subset(source_mat, out_mat, indices, var_name=MAT_VAR_NAME):
    """
    Create an HDF5 virtual dataset .mat file.
    Original PLS function reads f[var][()].T, so we store dataset as features x selected_subjects.
    This avoids writing huge duplicated matrices for 1000 permutations.
    """
    indices = np.asarray(indices, dtype=np.int64)

    with h5py.File(source_mat, "r") as src:
        source_dset = src[var_name]
        n_features, n_subjects = source_dset.shape
        dtype = source_dset.dtype

    layout = h5py.VirtualLayout(shape=(n_features, len(indices)), dtype=dtype)
    vsource = h5py.VirtualSource(source_mat, var_name, shape=(n_features, n_subjects))

    for out_col, src_col in enumerate(indices):
        layout[:, out_col] = vsource[:, int(src_col)]

    if os.path.exists(out_mat):
        os.remove(out_mat)

    with h5py.File(out_mat, "w", libver="latest") as f:
        f.create_virtual_dataset(var_name, layout)

def make_real_mat_subset(source_mat, out_mat, indices, var_name=MAT_VAR_NAME):
    """
    Fallback: physically copy selected brain matrix.
    Warning: this may require very large disk space.
    """
    indices = np.asarray(indices, dtype=np.int64)
    with h5py.File(source_mat, "r") as src:
        data_sub = src[var_name][:, indices]

    if os.path.exists(out_mat):
        os.remove(out_mat)

    with h5py.File(out_mat, "w") as f:
        f.create_dataset(var_name, data=data_sub, compression="gzip")

def write_subgroup_files(group_dir, indices, label_df, cov_df):
    """Write subgroup mat, topoLabel, covariates, and sampled indices."""
    os.makedirs(group_dir, exist_ok=True)

    out_label = os.path.join(group_dir, "topoLabel.csv")
    out_cov = os.path.join(group_dir, "covariates.csv")
    out_mat = os.path.join(group_dir, "AtlasLoading_All_RemoveZeros.mat")
    out_idx = os.path.join(group_dir, "sampled_indices.npy")

    label_sub = label_df.iloc[indices].reset_index(drop=True)
    cov_sub = cov_df.iloc[indices].reset_index(drop=True)

    label_sub.to_csv(out_label, index=False)
    cov_sub.to_csv(out_cov, index=False)
    np.save(out_idx, np.asarray(indices, dtype=np.int64))

    if USE_VIRTUAL_MAT:
        make_virtual_mat_subset(FULL_MAT, out_mat, indices)
    else:
        make_real_mat_subset(FULL_MAT, out_mat, indices)

    return out_mat, out_label, out_cov

def run_pls_for_group(group_dir, mat_path, label_csv, cov_csv):
    """Call unchanged PLS function for one fake subgroup."""
    label_df = pd.read_csv(label_csv)
    cov_df = pd.read_csv(cov_csv)

    y = label_df[SES_VAR].values
    cov = cov_df.values[:, 1:].astype(float)

    resultant_folder = os.path.join(group_dir, "SES_All_RegressCovariates_RandomCV")

    # The unchanged PLS function will create resultant_folder/Time_0/Res_NFold.mat
    PLSr1.PLSr1_KFold_RandomCV_MultiTimes(
        mat_path,
        y,
        cov,
        FoldQuantity,
        ComponentNumber_Range,
        CVtimes,
        resultant_folder,
        Parallel_Quantity,
        0
    )

def build_valid_indices(label_df, cov_df, n_subjects):
    """Only sample subjects with non-missing SES and complete covariates, and within matrix row count."""
    if not len(label_df) == len(cov_df) == n_subjects:
        raise ValueError("Labels, covariates and atlas rows must have the same length")
    if not label_df["subject_id"].equals(cov_df["subject_id"]):
        raise ValueError("Labels and covariates must have identical subject order")
    tmp_label = label_df
    tmp_cov = cov_df

    valid = tmp_label[SES_VAR].notna().values

    # Covariates used by the old script are cov_df.values[:, 1:]
    cov_values = tmp_cov.values[:, 1:]
    cov_numeric = pd.DataFrame(cov_values).apply(pd.to_numeric, errors="coerce")
    valid = valid & (~cov_numeric.isna().any(axis=1).values)

    return np.where(valid)[0]

# 2. main

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--perm-id", type=int, required=True, help="Permutation id, usually SLURM_ARRAY_TASK_ID: 0-999")
    args = parser.parse_args()

    perm_id = args.perm_id
    if perm_id < 0 or perm_id >= N_PERM:
        raise ValueError(f"perm-id must be between 0 and {N_PERM - 1}, got {perm_id}")

    os.makedirs(OUTPUT_ROOT, exist_ok=True)
    perm_dir = os.path.join(OUTPUT_ROOT, f"Time_{perm_id}")
    os.environ["PERM_ID"] = str(perm_id) ##
    high_dir = os.path.join(perm_dir, "fake_high")
    low_dir = os.path.join(perm_dir, "fake_low")
    os.makedirs(perm_dir, exist_ok=True)

    label_df = pd.read_csv(FULL_LABEL_CSV)
    cov_df = pd.read_csv(FULL_COV_CSV)

    n_subjects, n_features, dtype = get_mat_subject_count(FULL_MAT, MAT_VAR_NAME)
    valid_indices = build_valid_indices(label_df, cov_df, n_subjects)

    group_n = int(np.floor(len(valid_indices) * GROUP_RATIO))
    if group_n <= 1:
        raise RuntimeError("group_n is too small; check valid subjects and GROUP_RATIO")

    rng = np.random.default_rng(BASE_SEED + perm_id)
    shuffled = rng.permutation(valid_indices)

    fake_high_idx = np.sort(shuffled[:group_n])
    fake_low_idx = np.sort(shuffled[group_n:(2 * group_n)])

    # Save overall split info
    pd.DataFrame({
        "parameter": ["perm_id", "n_valid", "group_n", "ses_var", "base_seed"],
        "value": [perm_id, len(valid_indices), group_n, SES_VAR, BASE_SEED]
    }).to_csv(os.path.join(perm_dir, "split_info.csv"), index=False)

    # Generate subgroup files
    high_mat, high_label, high_cov = write_subgroup_files(high_dir, fake_high_idx, label_df, cov_df)
    low_mat, low_label, low_cov = write_subgroup_files(low_dir, fake_low_idx, label_df, cov_df)

    # Run unchanged PLS function; it will submit child jobs via sbatch.
    #run_pls_for_group(high_dir, high_mat, high_label, high_cov)
    #run_pls_for_group(low_dir, low_mat, low_label, low_cov)
    os.environ["PERM_ID"] = str(perm_id)

    os.environ["GROUP_NAME"] = "H"
    run_pls_for_group(high_dir, high_mat, high_label, high_cov)

    os.environ["GROUP_NAME"] = "L"
    run_pls_for_group(low_dir, low_mat, low_label, low_cov)

    print(f"Permutation {perm_id} submitted.")
    print(f"fake_high n={len(fake_high_idx)} -> {high_dir}")
    print(f"fake_low  n={len(fake_low_idx)} -> {low_dir}")

if __name__ == "__main__":
    main()
