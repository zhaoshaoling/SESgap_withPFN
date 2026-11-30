%% get SES gap with median prediction in p factor high risk group
clear; 
proj_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
current_dir = [proj_dir '/step02_afterPrediction/s01_get_medianPred'];
prediction_dir = [proj_dir '/step01_PLSprediction/atlasLabel/NMF'];

target_string_total = {'INR', 'Edu', 'ADI'};

percentNum = '25';
topolabel_dir = [proj_dir '/step00_getSubjData/s07_getAtlasFeature4Predict/topoLabel/demo_subgroup/' percentNum];
labelout_dir =  [topolabel_dir '/atlasLabel/NMF'];

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string}
    results_string_total = {'high', 'low'};
    
    %% PLS loading with high or low p factor
    for i_result = 1:length(results_string_total)
        results_string = results_string_total{i_result};
        
        resultsFolder = [prediction_dir '/' target_string '/' results_string '25'];
        PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
        OverallSESFolder = [PLSr1_Folder '/SES_All_RegressCovariates_RandomCV'];

        for i = 1:101
            tmp = load([OverallSESFolder '/Time_' num2str(i - 1) '/Res_NFold.mat']);
            Corr_OverallSES_Actual(i) = tmp.Mean_Corr;
            MAE_OverallSES_Actual(i) = tmp.Mean_MAE;
        end

        Corr_OverallSES_high = Corr_OverallSES_Actual;
        Corr_median_high = median(Corr_OverallSES_Actual);
        MAE_median = median(MAE_OverallSES_Actual);

        [b,ind] = sort(Corr_OverallSES_Actual,'descend');
        median_id_highrisk = ind(51)-1; % python starts with 0

        %% get SES gap with Fold0 and Fold1, sorted by subject id
        median_predFolder = [OverallSESFolder '/Time_' num2str(median_id_highrisk)];
        load([median_predFolder '/Fold_0_Score.mat']);
        Test_Score_fold0 = Test_Score;
        Predict_Score_fold0 = Predict_Score;
        Index_fold0 = Index;

        load([median_predFolder '/Fold_1_Score.mat']);
        Test_Score_fold1 = Test_Score;
        Predict_Score_fold1 = Predict_Score;
        Index_fold1 = Index;

        %%% combined two fold
        Test_Score_fullsample = [Test_Score_fold0, Test_Score_fold1];
        Predict_Score_fullsample = [Predict_Score_fold0, Predict_Score_fold1];
        Index_fullsample = [Index_fold0, Index_fold1];

        %%% sorted by subject id 
        [Index_fullsample_sorted, sort_id] = sort(Index_fullsample);
        Test_Score_fullsample_sorted = Test_Score_fullsample(sort_id);
        Predict_Score_fullsample_sorted = Predict_Score_fullsample(sort_id);

        SES_gap = Predict_Score_fullsample_sorted - double(Test_Score_fullsample_sorted);
        SES_gap = SES_gap';

        topolabel_table = readtable([topolabel_dir '/topoLabel_' target_string '_' results_string percentNum '_General.csv']);
        SESgap_table = table(SES_gap,'VariableNames',{'SESgap'});
        final_table = [topolabel_table, SESgap_table];
        writetable(final_table, [labelout_dir '/topoLabel_' target_string '_' results_string percentNum '_General_withSESgap.csv'])
        
        save([current_dir '/SESgap/top' percentNum '/' target_string '_gap_in' results_string 'Risk.mat'], 'SES_gap');
        % save([current_dir '/' target_string '_gap_inLowRisk.mat'], 'SES_gap');
    end
end

