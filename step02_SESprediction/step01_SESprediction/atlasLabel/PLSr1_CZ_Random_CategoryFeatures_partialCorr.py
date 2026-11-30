# -*- coding: utf-8 -*-
import os
import scipy.io as sio
import numpy as np
import pandas as pd
import time
import h5py
from sklearn import linear_model
from sklearn import preprocessing
from sklearn import cross_decomposition
from joblib import Parallel, delayed
import statsmodels.formula.api as sm
import pingouin as pg
from datetime import datetime
CodesPath = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed/step01_PLSprediction/atlasLabel/MSHBM';
 
def PLSr1_KFold_RandomCV_MultiTimes(Subjects_Data_Mat_Path, Subjects_Score, Covariates, Fold_Quantity, ComponentNumber_Range, CVRepeatTimes, ResultantFolder, Parallel_Quantity, Permutation_Flag, RandIndex_File_List=''):

    #if not os.path.exists(ResultantFolder):
      #  os.makedirs(ResultantFolder);
    #Subjects_Data_Mat = {'Subjects_Data': Subjects_Data}
    #Subjects_Data_Mat_Path = ResultantFolder + '/Subjects_Data.mat'
    #sio.savemat(Subjects_Data_Mat_Path, Subjects_Data_Mat);

    Finish_File = [];
    Corr_MTimes = np.zeros(CVRepeatTimes);
    MAE_MTimes = np.zeros(CVRepeatTimes);
    for i in np.arange(CVRepeatTimes):
        ResultantFolder_TimeI = ResultantFolder + '/Time_' + str(i)
        if not os.path.exists(ResultantFolder_TimeI):
            os.makedirs(ResultantFolder_TimeI);
        if not os.path.exists(ResultantFolder_TimeI + '/Res_NFold.mat'):
            
            if RandIndex_File_List != '':
                RandIndex_File = RandIndex_File_List[i]
            else:
                RandIndex_File = '';

            Configuration_Mat = {'Subjects_Data_Mat_Path': Subjects_Data_Mat_Path,   'Subjects_Score': Subjects_Score, 'Covariates': Covariates, 'Fold_Quantity': Fold_Quantity, 'ComponentNumber_Range': ComponentNumber_Range, 'CVRepeatTimes': CVRepeatTimes, 'ResultantFolder_TimeI': ResultantFolder_TimeI, 'Parallel_Quantity': Parallel_Quantity, 'Permutation_Flag': Permutation_Flag, 'RandIndex_File': RandIndex_File};
            sio.savemat(ResultantFolder_TimeI + '/Configuration.mat', Configuration_Mat);

            system_cmd = 'python3 -c ' + '\'import sys;\
                sys.path.append("' + CodesPath + '");\
                from PLSr1_CZ_Random_CategoryFeatures_partialCorr import PLSr1_KFold_RandomCV_MultiTimes_Sub; \
                import os;\
                import scipy.io as sio;\
                Configuration = sio.loadmat("' + ResultantFolder_TimeI + '/Configuration.mat");\
                Subjects_Data_Mat_Path = Configuration["Subjects_Data_Mat_Path"];\
                Subjects_Score = Configuration["Subjects_Score"];\
                Covariates = Configuration["Covariates"];\
                Fold_Quantity = Configuration["Fold_Quantity"];\
                ComponentNumber_Range = Configuration["ComponentNumber_Range"];\
                ResultantFolder_TimeI = Configuration["ResultantFolder_TimeI"];\
                Permutation_Flag = Configuration["Permutation_Flag"];\
                RandIndex_File = Configuration["RandIndex_File"];\
                Parallel_Quantity = Configuration["Parallel_Quantity"];\
                PLSr1_KFold_RandomCV_MultiTimes_Sub(Subjects_Data_Mat_Path[0], Subjects_Score[0], Covariates, Fold_Quantity[0][0], ComponentNumber_Range[0], 20, ResultantFolder_TimeI[0], Parallel_Quantity[0][0], Permutation_Flag[0][0], RandIndex_File)\' ';
            system_cmd = system_cmd + ' > "' + ResultantFolder_TimeI + '/Time_' + str(i) + '.log" 2>&1\n'
            Finish_File.append(ResultantFolder_TimeI + '/Res_NFold.mat');
            script = open(ResultantFolder_TimeI + '/script.sh', 'w');      
            # # Submit jobs
            script.write('#!/bin/bash\n');
            script.write('#SBATCH --job-name=pls' + str(i) + '\n');
            #script.write('#SBATCH --job-name=permR' + str(i) + '\n');
            script.write('#SBATCH --nodes=1\n');
            script.write('#SBATCH --ntasks=1\n');
            script.write('#SBATCH --cpus-per-task=2\n');
            script.write('#SBATCH --mem-per-cpu=5G\n');
            script.write('#SBATCH -p q_cn\n');
            script.write('#SBATCH -q high\n');
            script.write('#SBATCH -o ' + ResultantFolder_TimeI + '/job.%j.out\n');
            script.write('#SBATCH -e ' + ResultantFolder_TimeI + '/job.%j.error.txt\n\n');
            script.write(system_cmd);
            script.close();
            os.system('chmod +x ' + ResultantFolder_TimeI + '/script.sh');
            os.system('sbatch ' + ResultantFolder_TimeI + '/script.sh');
            # # Submit jobs
            # Option = ' -V -o "' + ResultantFolder_TimeI + '/RandomCV_' + str(i) + '.o" -e "' + ResultantFolder_TimeI + '/RandomCV_' + str(i) + '.e" ';
            # #os.system('chmod +x ' + ResultantFolder_TimeI + '/script.sh');
            # os.system(' -l h_vmem=10G,s_vmem=10G -q ' + Queue + ' -N RandomCV_' + str(i) + Option + ResultantFolder_TimeI + '/script.sh')  
            # #os.system('qsub -l h_vmem=10G ' + ResultantFolder_TimeI + '/script.sh')          

def PLSr1_KFold_RandomCV_MultiTimes_Sub(Subjects_Data_Mat_Path, Subjects_Score, Covariates, Fold_Quantity, ComponentNumber_Range, CVRepeatTimes, ResultantFolder, Parallel_Quantity, Permutation_Flag, RandIndex_File=''):

    #data = sio.loadmat(Subjects_Data_Mat_Path);
    #Subjects_Data = data['atlasLabel_subgroup'];
    variable_name = 'atlasLabel_subgroup'  # 你在 MATLAB 中保存的变量名
    with h5py.File(Subjects_Data_Mat_Path, 'r') as f:
    # 1. 读取数据
    # h5py 读取出来的是一个对象，需要加 [()] 才能变成 numpy 数组
        data = f[variable_name][()]
    # 2. 修正数据，进行转置，检查形状
    # 这里应该直接显示 (Nsubj, 18715)，与 MATLAB 中一致
        data = data.T
        print(f"Python中读取的大小: {data.shape}") 
    # 3. 赋值给最终变量
        Subjects_Data = data;
    print("数据读取并赋值完成")    

    PLSr1_KFold_RandomCV(Subjects_Data, Subjects_Score, Covariates, Fold_Quantity, ComponentNumber_Range, CVRepeatTimes, ResultantFolder, Parallel_Quantity, Permutation_Flag, RandIndex_File);

def PLSr1_KFold_RandomCV(Subjects_Data, Subjects_Score, Covariates, Fold_Quantity, ComponentNumber_Range, CVRepeatTimes_ForInner, ResultantFolder, Parallel_Quantity, Permutation_Flag, RandIndex_File=''):

    Subjects_Quantity = len(Subjects_Score)
    print(f"Subjects_Quantity: {Subjects_Quantity}")
    # ===== 添加数据形状检查 =====
    print(f"Subjects_Data 形状: {Subjects_Data.shape}")
    print(f"Subjects_Score 形状: {Subjects_Score.shape}")
    
    if Subjects_Data.ndim == 1:
        Subjects_Data = Subjects_Data.reshape(-1, 1)
        print("Subjects_Data 已从1D reshape为2D")

    if not os.path.exists(ResultantFolder):
        os.makedirs(ResultantFolder)
    Subjects_Quantity = len(Subjects_Score)
    EachFold_Size = int(np.fix(np.divide(Subjects_Quantity, Fold_Quantity)))
    Remain = np.mod(Subjects_Quantity, Fold_Quantity)
    if len(RandIndex_File) == 0:
        RandIndex = np.arange(Subjects_Quantity)
        np.random.shuffle(RandIndex)
    else:
        tmpData = sio.loadmat(RandIndex_File[0])
        RandIndex = tmpData['RandIndex'][0];
    RandIndex_Mat = {'RandIndex': RandIndex}
    sio.savemat(ResultantFolder + '/RandIndex.mat', RandIndex_Mat);
    
    Fold_Corr = [];
    Fold_MAE = [];
    Fold_Weight = [];
    
    Features_Quantity = np.shape(Subjects_Data)[1]
    for j in np.arange(Fold_Quantity):
        Fold_J_Index = RandIndex[EachFold_Size * j + np.arange(EachFold_Size)]
        if Remain > j:
            Fold_J_Index = np.insert(Fold_J_Index, len(Fold_J_Index), RandIndex[EachFold_Size * Fold_Quantity + j])
        
        Subjects_Data_test = Subjects_Data[Fold_J_Index, :]
        Subjects_Score_test = Subjects_Score[Fold_J_Index]
        Covariates_test = Covariates[Fold_J_Index, :]
        
        Subjects_Data_train = np.delete(Subjects_Data, Fold_J_Index, axis=0)
        Subjects_Score_train = np.delete(Subjects_Score, Fold_J_Index) 
        Covariates_train = np.delete(Covariates, Fold_J_Index, axis=0)
        
        #Convert categorical features into one-zero
        enc = preprocessing.OneHotEncoder(sparse_output=False, handle_unknown='ignore')
        Subjects_Data_train = enc.fit_transform(Subjects_Data_train)
        Subjects_Data_test = enc.transform(Subjects_Data_test)
        print(f"编码后 Subjects_Data_test 形状: {Subjects_Data_test.shape}")

        if Permutation_Flag:
            # If do permutation, the training scores should be permuted, while the testing scores remain
            Subjects_Index_Random = np.arange(len(Subjects_Score_train))
            np.random.shuffle(Subjects_Index_Random)
            Subjects_Score_train = Subjects_Score_train[Subjects_Index_Random]
            if j == 0:
                PermutationIndex = {'Fold_0': Subjects_Index_Random}
            else:
                PermutationIndex['Fold_' + str(j)] = Subjects_Index_Random

        Optimal_ComponentNumber, Inner_Corr, Inner_MAE_inv = PLSr1_OptimalComponentNumber_KFold(Subjects_Data_train, Subjects_Score_train, Fold_Quantity, ComponentNumber_Range, CVRepeatTimes_ForInner, ResultantFolder, Parallel_Quantity)

        clf = cross_decomposition.PLSRegression(n_components = Optimal_ComponentNumber)
        clf.fit(Subjects_Data_train, Subjects_Score_train)
        print(f"Subjects_Data_test 形状: {Subjects_Data_test.shape}")
        print(f"Subjects_Data_test 维度: {Subjects_Data_test.ndim}")
        Fold_J_Score = clf.predict(Subjects_Data_test)
        #Fold_J_Score = np.transpose(Fold_J_Score)[0]
        print(f"Fold_J_Score 形状: {Fold_J_Score.shape}")

        ## construct covariates
        cov = {"predict": Fold_J_Score,
             "true": Subjects_Score_test,
             "age": Covariates_test[:, 0],
             "sex": Covariates_test[:, 1],
             "fd": Covariates_test[:, 2],
             "site": Covariates_test[:, 3]}

        data_temp = pd.DataFrame(cov)
        dummySite = pd.get_dummies(data_temp['site'])
        covNum = data_temp['site'].unique()
        if covNum.shape[0] == 22:
            # add 21 sites
            siteNum = ['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10', 'c11',
                                 'c12', 'c13', 'c14', 'c15', 'c16', 'c17', 'c18', 'c19', 'c20', 'c21', 'c22']
            covar=['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10', 'c11',
                                 'c12', 'c13', 'c14', 'c15', 'c16', 'c17', 'c18', 'c19', 'c20', 'c21', 'c22','age','sex','fd']
        else:
            siteNum = ['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10', 'c11',
                                 'c12', 'c13', 'c14', 'c15', 'c16', 'c17', 'c18', 'c19', 'c20', 'c21',]
            covar = ['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10', 'c11',
                     'c12', 'c13', 'c14', 'c15', 'c16', 'c17', 'c18', 'c19', 'c20', 'c21', 'age', 'sex', 'fd']

        dummySite.columns=siteNum
        data_cov = pd.concat((data_temp, dummySite), axis=1)
        
        ## partial correlation
        stat = pg.partial_corr(data=data_cov, x='true', y='predict',
                               covar=covar)
        PartR = np.array(stat['r'])[0]

        #Fold_J_Corr = np.corrcoef(Fold_J_Score, Subjects_Score_test)
        Fold_J_Corr = PartR
        #Fold_J_Corr = Fold_J_Corr[0,1]
        Fold_Corr.append(Fold_J_Corr)
        Fold_J_MAE = np.mean(np.abs(np.subtract(Fold_J_Score,Subjects_Score_test)))
        Fold_MAE.append(Fold_J_MAE)
        
        ## get one-hot feature weight
        Weight = clf.coef_ / np.sqrt(np.sum(clf.coef_ **2))          
        feature_weight_file = pd.DataFrame({'feature_names': enc.get_feature_names_out(),
                                             'coef': np.squeeze(clf.coef_)})
                                             
        feature_weight_file.to_csv(ResultantFolder + '/feature_weight_'  + 'partial_corr_' + str(round(PartR, 5)) + '_fold' +str(j) +'_' + str(datetime.now().strftime('%Y_%m_%d')) + '.csv')
        
        Fold_J_result = {'Index':Fold_J_Index, 'Test_Score':Subjects_Score_test, 'Predict_Score':Fold_J_Score, 'Corr':Fold_J_Corr, 'MAE':Fold_J_MAE, 'ComponentNumber':Optimal_ComponentNumber, 'Inner_Corr':Inner_Corr, 'Inner_MAE_inv':Inner_MAE_inv, 'w_Brain':Weight}
        Fold_J_FileName = 'Fold_' + str(j) + '_Score.mat'
        # 在 sio.savemat(ResultantFile, Fold_J_result) 之前添加
        print(f"=== 保存前检查 ===")
        print(f"Subjects_Score_test 形状: {Subjects_Score_test.shape}")
        print(f"Fold_J_Score 形状: {Fold_J_Score.shape}")
        print(f"Subjects_Score_test 前5个值: {Subjects_Score_test[:5]}")
        print(f"Fold_J_Score 前5个值: {Fold_J_Score[:5]}")
        print(f"Fold_J_Score 是否为标量: {np.isscalar(Fold_J_Score)}")

        ResultantFile = os.path.join(ResultantFolder, Fold_J_FileName)
        sio.savemat(ResultantFile, Fold_J_result)

    Fold_Corr = [0 if np.isnan(x) else x for x in Fold_Corr]
    Mean_Corr = np.mean(Fold_Corr)
    Mean_MAE = np.mean(Fold_MAE)
    Res_NFold = {'Mean_Corr':Mean_Corr, 'Mean_MAE':Mean_MAE};
    ResultantFile = os.path.join(ResultantFolder, 'Res_NFold.mat')
    sio.savemat(ResultantFile, Res_NFold)
    
    if Permutation_Flag:
        sio.savemat(ResultantFolder + '/PermutationIndex.mat', PermutationIndex)

    return (Mean_Corr, Mean_MAE)  

def PLSr1_OptimalComponentNumber_KFold(Training_Data, Training_Score, Fold_Quantity, ComponentNumber_Range, CVRepeatTimes, ResultantFolder, Parallel_Quantity):
   
    if not os.path.exists(ResultantFolder):
        os.makedirs(ResultantFolder);
 
    Subjects_Quantity = len(Training_Score)
    Inner_EachFold_Size = int(np.fix(np.divide(Subjects_Quantity, Fold_Quantity)));
    Remain = np.mod(Subjects_Quantity, Fold_Quantity);    

    Inner_Corr_Mean = np.zeros((CVRepeatTimes, len(ComponentNumber_Range)))
    Inner_MAE_inv_Mean = np.zeros((CVRepeatTimes, len(ComponentNumber_Range)))
    ComponentNumber_Quantity = len(ComponentNumber_Range)
    
    for i in np.arange(CVRepeatTimes):
        
        RandIndex = np.arange(Subjects_Quantity)
        np.random.shuffle(RandIndex)

        Inner_Corr = np.zeros((Fold_Quantity, len(ComponentNumber_Range)))
        Inner_MAE_inv = np.zeros((Fold_Quantity, len(ComponentNumber_Range)))
        ComponentNumber_Quantity = len(ComponentNumber_Range)

        for k in np.arange(Fold_Quantity):

            Inner_Fold_K_Index = RandIndex[Inner_EachFold_Size * k + np.arange(Inner_EachFold_Size)]
            if Remain > k:
                Inner_Fold_K_Index = np.insert(Inner_Fold_K_Index, len(Inner_Fold_K_Index), RandIndex[Inner_EachFold_Size * Fold_Quantity + k])

            Inner_Fold_K_Data_test = Training_Data[Inner_Fold_K_Index, :]
            Inner_Fold_K_Score_test = Training_Score[Inner_Fold_K_Index]
            Inner_Fold_K_Data_train = np.delete(Training_Data, Inner_Fold_K_Index, axis = 0)
            Inner_Fold_K_Score_train = np.delete(Training_Score, Inner_Fold_K_Index);

            # 确保数据是2D
            if Inner_Fold_K_Data_train.ndim == 1:
                Inner_Fold_K_Data_train = Inner_Fold_K_Data_train.reshape(1, -1)
            if Inner_Fold_K_Data_test.ndim == 1:
                Inner_Fold_K_Data_test = Inner_Fold_K_Data_test.reshape(1, -1)
                
            Scale = preprocessing.MinMaxScaler()
            Inner_Fold_K_Data_train = Scale.fit_transform(Inner_Fold_K_Data_train);
            Inner_Fold_K_Data_test = Scale.transform(Inner_Fold_K_Data_test); 
   
            # 再次确认形状
            print(f"缩放后形状 - 训练: {Inner_Fold_K_Data_train.shape}, 测试: {Inner_Fold_K_Data_test.shape}")
   
            Parallel(n_jobs=Parallel_Quantity,backend="threading")(delayed(PLSr1_SubComponentNumber)(Inner_Fold_K_Data_train, Inner_Fold_K_Score_train, Inner_Fold_K_Data_test, Inner_Fold_K_Score_test, ComponentNumber_Range[l], l, ResultantFolder) for l in np.arange(len(ComponentNumber_Range)))        
        
            for l in np.arange(ComponentNumber_Quantity):
                print(l)
                ComponentNumber_l_Mat_Path = ResultantFolder + '/ComponentNumber_' + str(l) + '.mat';
                ComponentNumber_l_Mat = sio.loadmat(ComponentNumber_l_Mat_Path)
                Inner_Corr[k, l] = ComponentNumber_l_Mat['Corr'][0][0]
                Inner_MAE_inv[k, l] = ComponentNumber_l_Mat['MAE_inv']
                os.remove(ComponentNumber_l_Mat_Path)
            
            Inner_Corr = np.nan_to_num(Inner_Corr)
        Inner_Corr_Mean[i, :] = np.mean(Inner_Corr, axis = 0)
        Inner_MAE_inv_Mean[i, :] = np.mean(Inner_MAE_inv, axis = 0)
    Inner_Corr_CVMean = np.mean(Inner_Corr_Mean, axis = 0)
    Inner_MAE_inv_CVMean = np.mean(Inner_MAE_inv_Mean, axis = 0)
    Inner_Corr_CVMean = (Inner_Corr_CVMean - np.mean(Inner_Corr_CVMean)) / np.std(Inner_Corr_CVMean)
    Inner_MAE_inv_CVMean = (Inner_MAE_inv_CVMean - np.mean(Inner_MAE_inv_CVMean)) / np.std(Inner_MAE_inv_CVMean)
    Inner_Evaluation = Inner_Corr_CVMean + Inner_MAE_inv_CVMean
    
    Inner_Evaluation_Mat = {'Inner_Corr':Inner_Corr, 'Inner_MAE_inv':Inner_MAE_inv, 'Inner_Corr_CVMean': Inner_Corr_CVMean, 'Inner_MAE_inv_CVMean': Inner_MAE_inv_CVMean, 'Inner_Evaluation':Inner_Evaluation}
    sio.savemat(ResultantFolder + '/Inner_Evaluation.mat', Inner_Evaluation_Mat)
    
    Optimal_ComponentNumber_Index = np.argmax(Inner_Evaluation) 
    Optimal_ComponentNumber = ComponentNumber_Range[Optimal_ComponentNumber_Index]
    return (Optimal_ComponentNumber, Inner_Corr, Inner_MAE_inv)

def PLSr1_SubComponentNumber(Training_Data, Training_Score, Testing_Data, Testing_Score, ComponentNumber, ComponentNumber_ID, ResultantFolder):
    # ===== 添加维度检查和修复 =====
    print(f"输入形状 - Training_Data: {Training_Data.shape}, Testing_Data: {Testing_Data.shape}")
    # 确保 Training_Data 和 Testing_Data 是 2D 数组
    if Training_Data.ndim == 1:
        Training_Data = Training_Data.reshape(1, -1)
        print("Training_Data 已从1D reshape为2D")
    if Testing_Data.ndim == 1:
        Testing_Data = Testing_Data.reshape(1, -1)
        print("Testing_Data 已从1D reshape为2D")
    # 确保特征数量一致
    if Training_Data.shape[1] != Testing_Data.shape[1]:
        print(f"警告：特征数不匹配！训练: {Training_Data.shape[1]}, 测试: {Testing_Data.shape[1]}")
        # 如果测试数据是转置的，尝试转置
        if Testing_Data.shape[1] == Training_Data.shape[0] and Testing_Data.shape[0] == Training_Data.shape[1]:
            Testing_Data = Testing_Data.T
            print("Testing_Data 已转置")
    
    # ===== 模型训练与预测 =====
    clf = cross_decomposition.PLSRegression(n_components=ComponentNumber)
    clf.fit(Training_Data, Training_Score)
    Predict_Score = clf.predict(Testing_Data)
    
    # ===== 处理预测结果 =====
    print(f"Predict_Score 原始形状: {Predict_Score.shape}")
    
    # 如果 Predict_Score 是空数组，报错并退出
    if Predict_Score.size == 0:
        raise ValueError(f"Predict_Score 为空！Testing_Data 形状: {Testing_Data.shape}")
    
    # 确保 Predict_Score 是一维数组
    if Predict_Score.ndim > 1:
        Predict_Score = Predict_Score.flatten()
    else:
        # 如果已经是1D但形状是 (1,)，直接取标量
        if Predict_Score.shape == (1,):
            Predict_Score = Predict_Score[0]
    
    print(f"Predict_Score 最终形状: {Predict_Score.shape}")
    print(f"Testing_Score 形状: {Testing_Score.shape}")
    
    # ===== 计算相关性 =====
    Corr = np.corrcoef(Predict_Score, Testing_Score)
    Corr = Corr[0,1]
    MAE_inv = np.divide(1, np.mean(np.abs(Predict_Score - Testing_Score)))
    
    result = {'Corr': Corr, 'MAE_inv':MAE_inv}
    ResultantFile = ResultantFolder + '/ComponentNumber_' + str(ComponentNumber_ID) + '.mat'
    sio.savemat(ResultantFile, result)
    

