%% get prediction significance with permutation
clear; 
proj_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
target_string_total = {'INR', 'Edu', 'ADI'};

%%% define the prediction folder
PredictionFolder = [proj_dir '/step01_PLSprediction/atlasLoading30'];

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string}
    %% PLS loading with high p factor
    resultsFolder = [PredictionFolder '/' target_string '/results_high'];
    PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
    OverallSESFolder = [PLSr1_Folder '/SES_All_RegressCovariates_RandomCV'];

    for i = 1:101
        tmp = load([OverallSESFolder '/Time_' num2str(i - 1) '/Res_NFold.mat']);
        Corr_OverallSES_Actual(i) = tmp.Mean_Corr;
        MAE_OverallSES_Actual(i) = tmp.Mean_MAE;
    end

    Corr_OverallSES_high = Corr_OverallSES_Actual;
    Corr_median_high = median(Corr_OverallSES_Actual)
    MAE_median_high = median(MAE_OverallSES_Actual);
 
    [b,ind] = sort(Corr_OverallSES_Actual,'descend');
    median_id_high = ind(51)-1 % python starts with 0

    save([PLSr1_Folder '/2Fold_RandomCV_Corr_MAE_Actual.mat'], 'Corr_OverallSES_Actual', 'MAE_OverallSES_Actual',...
        'Corr_median_high', 'MAE_median_high', 'median_id_high');

    %% PLS loading with low p factor
    resultsFolder = [PredictionFolder '/' target_string '/results_low'];
    PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
    OverallSESFolder = [PLSr1_Folder '/SES_All_RegressCovariates_RandomCV'];

    for i = 1:101
        tmp = load([OverallSESFolder '/Time_' num2str(i - 1) '/Res_NFold.mat']);
        Corr_OverallSES_Actual(i) = tmp.Mean_Corr;
        MAE_OverallSES_Actual(i) = tmp.Mean_MAE;
    end

    Corr_OverallSES_low = Corr_OverallSES_Actual;
    Corr_median_low = median(Corr_OverallSES_Actual)
    MAE_median_low = median(MAE_OverallSES_Actual);

    [b,ind] = sort(Corr_OverallSES_Actual,'descend');
    median_id_low = ind(51)-1  % python starts with 0

    save([PLSr1_Folder '/2Fold_RandomCV_Corr_MAE_Actual.mat'], 'Corr_OverallSES_Actual', 'MAE_OverallSES_Actual',...
        'Corr_median_low', 'MAE_median_low', 'median_id_low');
    
end

