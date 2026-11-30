%% set path
clear;
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/gifti-master'));
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/cifti-matlab-master'));
projectDir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
currentDir = [projectDir '/step02_afterPrediction/s02_get_featureWeight/s021_sum_of_weight'];
outDir = [currentDir '/top25'];

predictionDir = [projectDir '/step01_PLSprediction/atlasLoading'];
target_string_total = {'INR'; 'Edu'; 'ADI'};

%% get gradient and atlas label data
atlas10k_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/step000_dataTransform';
load([atlas10k_dir '/groupAtlas_label_10k.mat']);
networkLabel = groupAtlas_label_10k;

sapce10k_dir = [projectDir '/step02_afterPrediction/s02_get_featureWeight/s022_contributionWeight'];
L_cortex = gifti([sapce10k_dir '/SensorimotorAssociation_Axis_LH.fsaverage5.func.gii']);
R_cortex = gifti([sapce10k_dir '/SensorimotorAssociation_Axis_RH.fsaverage5.func.gii']);
L_cortex_1stGradient = L_cortex.cdata;
R_cortex_1stGradient = R_cortex.cdata;
gradient=[L_cortex_1stGradient;R_cortex_1stGradient];

%% compute gradient in each network   
networkGradient=[];
for i =1:17
    eachNetworkGradient = nanmean(gradient(networkLabel==i));
    networkGradient(i)= eachNetworkGradient;
end

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string}
    results_string = {'results_high','results_low'};

    for i_dir = 1:2
        resultFolder = [predictionDir '/' target_string '/' results_string{i_dir}];
        PredictionFolder = [resultFolder '/PLSr1/AtlasLoading'];
        VisualizeFolder = [PredictionFolder '/WeightVisualize_OverallSES_RandomCV'];
        load([VisualizeFolder '/sum_of_AbsWeights_' target_string '_' results_string{i_dir} '.mat']); 
        sum_of_weight = network17_weightSum;

        [R_actual,P] = corr(networkGradient',sum_of_weight','Type','Spearman')
        BD1 = networkGradient'; BD2 = sum_of_weight';
        % VariableNames 
        result_table=table(BD1, BD2, 'VariableNames', {'SArank','medianWeightSum'});
        writetable(result_table,[outDir '/medianWeight_AbsSum_SAaxis_' target_string '_' results_string{i_dir} '.csv']);
    end
end