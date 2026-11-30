%% get prediction significance with permutation
clear; 
close all;
proj_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';

target_string_total = {'INR', 'Edu', 'ADI'};

PredictionFolder = [proj_dir '/step01_PLSprediction/atlasLabel/atlasLoading20'];

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string};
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
    Corr_median_high = median(Corr_OverallSES_high)

    [corr_high_sorted,ind_high] = sort(Corr_OverallSES_high,'descend');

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
    Corr_median_low = median(Corr_OverallSES_low)

    [corr_low_sorted,ind_low] = sort(Corr_OverallSES_low,'descend');

    %% get subgroup diff by T test
    subgroup_diff = Corr_OverallSES_low-Corr_OverallSES_high;
    subgroup_diff_median = median(subgroup_diff)

    subgroup_diff_sorted = corr_low_sorted-corr_high_sorted;
    subgroup_diff_sorted_median = median(subgroup_diff_sorted)

    %% figure plot
    figure;
    all_data = [Corr_OverallSES_high(:); Corr_OverallSES_low(:)];
    edges = linspace(min(all_data), max(all_data), 31); % 30 bins = 31 edges

    % histogram(Corr_OverallSES_high, edges, 'FaceColor', '#F09BA0', 'FaceAlpha', 0.5);
    % hold on;
    % histogram(Corr_OverallSES_low, edges, 'FaceColor', '#9BBBE1', 'FaceAlpha', 0.5);

    histogram(Corr_OverallSES_high, edges, 'FaceColor', '#DE9145', 'FaceAlpha', 0.5);
    hold on;
    histogram(Corr_OverallSES_low, edges, 'FaceColor', '#36A2CF', 'FaceAlpha', 0.5);

    % hide Y axis
    set(gca, 'YColor', 'none');
    yticks([]);  
    ylabel('');  

    xticks([Corr_median_high, Corr_median_low]);
    xticklabels(compose('%.2f', [Corr_median_high, Corr_median_low]));

    set(gca, 'FontSize', 12); 
    xlabel('Prediction Accuracy (r)', 'FontSize', 12); 

    box off;

    % legend
    legend({'high risk', 'low risk'}, 'Location', 'northwest');

    % Test for equality of variances.
    [h_var, p_var] = vartest2(Corr_OverallSES_high, Corr_OverallSES_low);  

    % Choose the t test using the variance test. 
    if p_var > 0.05  

        [h, p, ci, stats] = ttest2(Corr_OverallSES_high, Corr_OverallSES_low, 'Vartype', 'equal'); 
    else  

        [h, p, ci, stats] = ttest2(Corr_OverallSES_high, Corr_OverallSES_low, 'Vartype', 'unequal'); 
    end

    ci_title = sprintf('95%% CI: [%.3f, %.3f]', ci(1), ci(2));
    title(ci_title, 'FontSize', 12, 'FontWeight', 'normal');

    set(gcf, 'Units', 'centimeters');
    % set(gcf, 'Position', [2 2 10 8]); 
    set(gcf, 'Position', [2 2 10 10]); 

    set(gca, 'Units', 'centimeters');

    set(gca, 'Position', [1 1.5 8 7.5]); 

    set(gcf, 'PaperPositionMode', 'auto');
    fig_pos = get(gcf, 'PaperPosition');
    set(gcf, 'PaperSize', [fig_pos(3), fig_pos(4)]); 

    print(gcf, fullfile(proj_dir, 'step02_afterPrediction', 's01_get_medianPred', ['hist_' target_string '_subgroupAcc.pdf']), ...
        '-dpdf', '-painters', '-r600');

    savefig(gcf, fullfile(proj_dir, 'step02_afterPrediction', 's01_get_medianPred', ['hist_' target_string '_subgroupAcc.fig']));
    
end