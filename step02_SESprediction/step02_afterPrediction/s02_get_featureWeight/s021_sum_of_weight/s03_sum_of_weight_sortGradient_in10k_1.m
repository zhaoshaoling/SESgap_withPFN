%% set path
clear;
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/gifti-master'));
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/cifti-matlab-master'));

projectDir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
currentDir = [projectDir '/step02_afterPrediction/s02_get_featureWeight/s021_sum_of_weight'];
outDir = [currentDir '/top25'];

predictionDir = [projectDir '/step01_PLSprediction/atlasLoading'];
target_string_total = {'INR'; 'Edu'; 'ADI'};

%% get gradient data
atlas10k_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/step000_dataTransform';
load([atlas10k_dir '/groupAtlas_label_10k.mat']);
networkLabel = groupAtlas_label_10k;

sapce10k_dir = [projectDir '/step02_afterPrediction/s02_get_featureWeight/s022_contributionWeight'];
L_cortex = gifti([sapce10k_dir '/SensorimotorAssociation_Axis_LH.fsaverage5.func.gii']);
R_cortex = gifti([sapce10k_dir '/SensorimotorAssociation_Axis_RH.fsaverage5.func.gii']);
L_cortex_1stGradient = L_cortex.cdata;
R_cortex_1stGradient = R_cortex.cdata;
gradient=[L_cortex_1stGradient;R_cortex_1stGradient];

networkGradient=[];
for i =1:17
     eachNetworkGradient=nanmean(gradient(networkLabel==i));
    networkGradient(i,1)=eachNetworkGradient;
end

%% get spin test results for gradient map
load([sapce10k_dir '/SpinTest/SAgradient_withMedialWall_fs5_permTotal.mat']);
perm_gradient_total = SAgradient_withMedialWall_fs5_total;

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string}
    results_string = {'results_high','results_low'};
    
    for i_dir = 1:2

        weightT = readtable([outDir '/medianWeight_AbsSum_SAaxis_' target_string '_' results_string{i_dir} '.csv']); 
        sum_of_weight = weightT.medianWeightSum;
        [R_actual,P] = corr(networkGradient,sum_of_weight,'Type','Spearman')

        for permID = 1:1000
    %         permID
            perm_gradient = perm_gradient_total(permID, :);
            for i =1:17
                eachNetworkGradient = nanmean(perm_gradient(networkLabel==i));
                networkGradient_perm(i,1) = eachNetworkGradient;
            end
            networkGradient_perm_total(permID, :) = networkGradient_perm;
            [R_perm,P_perm] = corr(networkGradient_perm,sum_of_weight,'Type','Spearman');
            R_perm_total(permID) = R_perm;
        end

        perm_PValue = length(find(R_perm_total > R_actual)) / 1000
        save([outDir '/' target_string '_' results_string{i_dir} '_SumofWeight_R_perm10k_total.mat'],...
            'R_actual','R_perm_total','perm_PValue');

    end
end
