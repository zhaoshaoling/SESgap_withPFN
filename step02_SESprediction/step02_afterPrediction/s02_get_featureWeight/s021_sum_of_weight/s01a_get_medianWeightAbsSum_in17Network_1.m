clear; 

addpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/PANDA_1.3.0_64');
workingDir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
prediction_dir     = [workingDir '/step01_PLSprediction/atlasLoading'];

target_string_total = {'INR'; 'Edu'; 'ADI'};

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string}
    results_string = {'results_high','results_low'};

    for i_dir = 1:2
        resultFolder = [prediction_dir '/' target_string '/' results_string{i_dir}];
        PredictionFolder = [resultFolder '/PLSr1/AtlasLoading'];
        Results_Cell = g_ls([PredictionFolder '/SES_All_RegressCovariates_RandomCV/Time_*/Fold_*_Score.mat']);
    
        for i = 1:length(Results_Cell)
            tmp = load(Results_Cell{i});
            w_Brain_OverallSES_AllModels(i, :) = tmp.w_Brain;

        end
        w_Brain_OverallSES = median(w_Brain_OverallSES_AllModels);
        VisualizeFolder = [PredictionFolder '/WeightVisualize_OverallSES_RandomCV'];
        mkdir(VisualizeFolder);
        save([VisualizeFolder '/w_Brain_OverallSES.mat'], 'w_Brain_OverallSES');

        %% fsaverage5 10k
        vertexNumNonZero = 121086;
        Space_vertexNumber = 18715;
        atlasLoadingFolder = [workingDir '/step00_getSubjData/s07_getAtlasFeature4Predict/atlasLoading_fs5/' target_string]; 
        load([atlasLoadingFolder '/NonZeroIndex.mat']);

        totalVertexNum = Space_vertexNumber*17;
        totalVertex = zeros(totalVertexNum,1);
        
        for i=1:length(NonZeroIndex)
            totalVertex(NonZeroIndex(i),1) = w_Brain_OverallSES(i);
        end

    %% sum the network weight
%     for i=1:17
%         network17_weightSum(i)=network_weightSum;
%     end

        network17_absSum = zeros(1, 17);
        for i = 1:17
            idx_start = (i - 1) * Space_vertexNumber + 1;
            idx_end   = i * Space_vertexNumber;
            tmp_weight = totalVertex(idx_start:idx_end);
            % Sum weights at retained feature positions.
            tmp_weight_nonzero = tmp_weight(tmp_weight ~= 0);
            network17_absSum(i) = sum(abs(tmp_weight_nonzero));
        end

        network17_weightSum = network17_absSum;
        save([VisualizeFolder '/sum_of_AbsWeights_' target_string '_' results_string{i_dir} '.mat'], 'network17_weightSum');
    end

end