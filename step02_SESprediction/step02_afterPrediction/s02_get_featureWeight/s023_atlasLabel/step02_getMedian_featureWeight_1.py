#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import pandas as pd
import glob
import numpy as np
import os
from functools import reduce

atlas_label = ['NMF', 'MSHBM']
pred_label = ['INR', 'Edu', 'ADI']
subgroup_label = ['high25', 'low25']

base_path = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step02_afterPrediction/s02_get_featureWeight/s023_atlasLabel/featureWeight_files'
output_path = base_path

for atlas in atlas_label:
    for pred in pred_label:
        for subgroup in subgroup_label:
            
            folder_path = os.path.join(base_path, atlas, pred, subgroup)

            pattern = os.path.join(folder_path, '*partial_corr*.csv')

            filelist = sorted(glob.glob(pattern))
            
            if len(filelist) == 0:
                print(f"Warning: {folder_path} has no input files, skipping")
                continue
            
            print(f"\nProcessing: {atlas}/{pred}/{subgroup} - found {len(filelist)} files")
            

            all_dfs = []
            for i, filename in enumerate(filelist):
                df = pd.read_csv(filename)
                df = df[['feature_names', 'coef']]
                df['coef'] = abs(df['coef'].values / np.sqrt(np.sum(df['coef'].values ** 2)))
                df = df.rename(columns={'coef': f'coef_fold{i}'})
                all_dfs.append(df)
            

            model_weight = reduce(
                lambda left, right: pd.merge(left, right, on='feature_names', how='left'),
                all_dfs
            )
            

            temp = model_weight['feature_names'].str.split('_', expand=True)
            temp.columns = ['vertex', 'label']
            temp1 = temp['vertex'].str.split('x', expand=True)
            model_weight['vertex'] = temp1.iloc[:, 1]
            
            vertex_num = model_weight['vertex'].unique()
            

            coef_cols = [f'coef_fold{i}' for i in range(len(filelist))]
            model_weight['weigt_median'] = model_weight[coef_cols].median(axis=1)
            

            weight_vertex_all = []
            for i in range(len(vertex_num)):
                weight_index = model_weight[model_weight['vertex'] == vertex_num[i]]
                weight_vertex = weight_index['weigt_median'].sum()
                weight_vertex_all.append(weight_vertex)
            
            weight_vertex_all = np.array(weight_vertex_all)
            weight_vertex_all = pd.DataFrame(weight_vertex_all)
            

            output_filename = f'PLSweightMedian_{atlas}_{pred}_{subgroup}.csv'
            output_filepath = os.path.join(output_path, output_filename)
            weight_vertex_all.to_csv(output_filepath, index=False)
            
            print(f"  ✓ Saved: {output_filename}")
            print(f"    Output dimensions: {weight_vertex_all.shape}")
            print(f"    Output path: {output_filepath}")

print("\n========== Processing complete==========")
