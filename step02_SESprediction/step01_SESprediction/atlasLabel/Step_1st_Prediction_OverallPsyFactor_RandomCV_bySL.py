#coding: utf-8
import scipy.io as sio
import numpy as np
import pandas as pd
import os
import sys
sys.path.append('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step01_PLSprediction/atlasLabel/MSHBM');

import PLSr1_CZ_Random_CategoryFeatures_partialCorr

outputFolder = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step01_PLSprediction/atlasLabel/MSHBM/final_MSHBM';

if not os.path.exists(outputFolder):
    os.makedirs(outputFolder);

# ========== 定义要遍历的配置 ==========
ses_list = ['INR', 'Edu', 'ADI']
group_list = ['high', 'low']
threshold = '25'

# SES指标对应的预测变量
dimention_map = {
    'INR': 'adjIncome',
    'Edu': 'meanParentEdu',
    'ADI': 'reshist_addr1_adi_perc'
}
# ========================================

# ========== 外层循环 ==========
for ses_name in ses_list:
    for group_type in group_list:
        dimention = dimention_map[ses_name]
        file_prefix = ses_name
        
        print(f"\n处理: {ses_name} - {group_type}{threshold}")
        
        # Import data
        # 1. atlas loading
        datapath = f'/ibmgpfs/cuizaixu_lab/xuhaoshu/WM_prediction/shaoling/NMF_NeuronCui/BMCMed/step00_getSubjData/s07_getAtlasFeature4Predict/atlasLabel_fs5/MSHBM_actual/AtlasLabel_{file_prefix}_{group_type}{threshold}_General.mat';
        #data_files_all = np.loadtxt(datapath,delimiter=",")
        #data_files_all = np.float16(data_files_all) 
        #SubjectsData = data_files_all

        # 2. subject label: 
        labelpath = f'/ibmgpfs/cuizaixu_lab/xuhaoshu/WM_prediction/shaoling/NMF_NeuronCui/BMCMed/step00_getSubjData/s07_getAtlasFeature4Predict/atlasLabel_fs5/MSHBM_actual/topoLabel/demo_subgroup/{threshold}/topoLabel_{file_prefix}_{group_type}{threshold}_General_matched.csv';
        label_files_all = pd.read_csv(labelpath)
        #dimention = 'adjIncome' 
        #dimention = 'meanParentEdu' 
        #dimention = 'reshist_addr1_adi_perc'

        label = label_files_all[dimention]
        y_label = np.array(label)
        OverallPsyFactor = y_label

        # 3. covariates  
        covariatespath = f'/ibmgpfs/cuizaixu_lab/xuhaoshu/WM_prediction/shaoling/NMF_NeuronCui/BMCMed/step00_getSubjData/s07_getAtlasFeature4Predict/atlasLabel_fs5/MSHBM_actual/topoLabel/demo_subgroup/{threshold}/covariates_{file_prefix}_{group_type}{threshold}_General_matched.csv';
        Covariates = pd.read_csv(covariatespath, header=0)
        Covariates = Covariates.values
        #Covariates = Covariates[:, 1:] # age, sex, FD, site
        Covariates = Covariates[:, 1:].astype(float)

        # Range of parameters
        ComponentNumber_Range = np.arange(10) + 1;
        FoldQuantity = 2;
        Parallel_Quantity = 1;
        CVtimes = 101

        # ========== 修改：为每个SES和组创建独立的输出路径 ==========
        AtlasLoading_Folder = outputFolder + f'/{ses_name}/{group_type}{threshold}/PLSr1/AtlasLoading';
        #ResultantFolder = AtlasLoading_Folder + '/SES_CategoryFeatures_partialCorr_RandomCV';
        ResultantFolder = AtlasLoading_Folder + '/SES_CategoryFeatures_partialCorr_RandomCV_Permutation';
        # 创建输出目录
        if not os.path.exists(ResultantFolder):
            os.makedirs(ResultantFolder)
            print(f"创建输出目录: {ResultantFolder}")

        # Predict
        #PLSr1_CZ_Random_CategoryFeatures_partialCorr.PLSr1_KFold_RandomCV_MultiTimes(datapath, OverallPsyFactor, Covariates, FoldQuantity, ComponentNumber_Range, CVtimes, ResultantFolder, Parallel_Quantity, 0)

        # Permutation
        PLSr1_CZ_Random_CategoryFeatures_partialCorr.PLSr1_KFold_RandomCV_MultiTimes(datapath, OverallPsyFactor, Covariates, FoldQuantity, ComponentNumber_Range, 1000, ResultantFolder, Parallel_Quantity, 1)
# ========== 循环结束 ==========
