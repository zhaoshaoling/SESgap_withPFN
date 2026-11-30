%% get prediction significance with permutation
clear;
close all;
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/PANDA_1.3.0_64'));

proj_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
target_string = 'Edu';

%% PLS loading with high p factor
PredictionFolder = [proj_dir '/step01_PLSprediction/atlasLoading_withHaufe_butNotUsed'];
resultsFolder = [PredictionFolder '/' target_string '/results_high'];
PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
load([PLSr1_Folder '/2Fold_RandomCV_Corr_MAE_Actual.mat']);
Corr_OverallSES_high = Corr_OverallSES_Actual;

% PLS loading with high p factor with permutation
PredictionFolder = [proj_dir '/step01_PLSprediction/atlasLoading'];
resultsFolder = [PredictionFolder '/' target_string '/results_high'];
PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
PermCell = g_ls([PLSr1_Folder '/SES_All_RegressCovariates_RandomCV_Permutation/*/Res_NFold.mat']);

for i = 1:length(PermCell)
    tmp = load(PermCell{i});
    Corr_OverallSES_Perm_high(i) = tmp.Mean_Corr;
%     MAE_OverallSES_Perm(i) = tmp.Mean_MAE;
end

corr_overall_high_P = length(find(Corr_OverallSES_Perm_high > median(Corr_OverallSES_high))) / length(Corr_OverallSES_Perm_high)

% save results
% save([PLSr1_Folder '/2Fold_RandomCV_Corr_Perm.mat'],'Corr_OverallSES_Perm_high')

%% PLS loading with low p factor
PredictionFolder = [proj_dir '/step01_PLSprediction/atlasLoading_withHaufe_butNotUsed'];
resultsFolder = [PredictionFolder '/' target_string '/results_low'];
PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
load([PLSr1_Folder '/2Fold_RandomCV_Corr_MAE_Actual.mat']);
Corr_OverallSES_low = Corr_OverallSES_Actual;

% PLS loading with high p factor with permutation
PredictionFolder = [proj_dir '/step01_PLSprediction/atlasLoading'];
resultsFolder = [PredictionFolder '/' target_string '/results_low'];
PLSr1_Folder = [resultsFolder '/PLSr1/AtlasLoading'];
PermCell = g_ls([PLSr1_Folder '/SES_All_RegressCovariates_RandomCV_Permutation/*/Res_NFold.mat']);

for i = 1:length(PermCell)
    tmp = load(PermCell{i});
    Corr_OverallSES_Perm_low(i) = tmp.Mean_Corr;
%     MAE_OverallSES_Perm(i) = tmp.Mean_MAE;
end

corr_overall_low_P = length(find(Corr_OverallSES_Perm_low > median(Corr_OverallSES_low))) / length(Corr_OverallSES_Perm_low)

% save results
% save([PLSr1_Folder '/2Fold_RandomCV_Corr_Perm.mat'],'Corr_OverallSES_Perm_low')

%% figure plot for high group
perm_data = Corr_OverallSES_Perm_high;
actual_data = Corr_OverallSES_high;

figure;

all_data = perm_data; 

edges = linspace(min(all_data), max(all_data), 51); 

histogram(all_data, edges, 'FaceColor', [0.8, 0.8, 0.8], 'FaceAlpha', 0.8, 'EdgeColor', 'none');
hold on;

corr_actual = median(actual_data);

xline(corr_actual, 'r', 'LineWidth', 2);

set(gca, 'YColor', 'none');
yticks([]);
ylabel('');

perm_xticks = [-0.1, 0, 0.1]; 

all_xticks = sort([perm_xticks, corr_actual]); 
xticks(all_xticks);

tick_labels = compose('%.2f', all_xticks);
xticklabels(tick_labels);
set(gca, 'FontSize', 12); 
box off;

% legend({'Permutation (n=1000)', 'Actual Correlation'}, 'Location', 'northwest');

set(gcf, 'Units', 'centimeters');
set(gcf, 'Position', [2 2 10 10]); 

set(gca, 'Units', 'centimeters');
set(gca, 'Position', [1 1.5 8 7.5]); 

set(gcf, 'PaperPositionMode', 'auto');
fig_pos = get(gcf, 'PaperPosition');
set(gcf, 'PaperSize', [fig_pos(3), fig_pos(4)]); 

print(gcf, fullfile(proj_dir, 'step02_afterPrediction', 's01_get_medianPred', ['hist_' target_string '_high_permutation.pdf']), ...
    '-dpdf', '-painters', '-r600');

savefig(gcf, fullfile(proj_dir, 'step02_afterPrediction', 's01_get_medianPred', ['hist_' target_string '_high_permutation.fig']));

%% figure plot for low group
perm_data = Corr_OverallSES_Perm_low;
actual_data = Corr_OverallSES_low;

figure;

all_data = perm_data; 

edges = linspace(min(all_data), max(all_data), 51); 

histogram(all_data, edges, 'FaceColor', [0.8, 0.8, 0.8], 'FaceAlpha', 0.8, 'EdgeColor', 'none');
hold on;

corr_actual = median(actual_data);

xline(corr_actual, 'r', 'LineWidth', 2);

set(gca, 'YColor', 'none');
yticks([]);
ylabel('');

perm_xticks = [-0.1, 0, 0.1]; 

all_xticks = sort([perm_xticks, corr_actual]); 
xticks(all_xticks);

tick_labels = compose('%.2f', all_xticks);
xticklabels(tick_labels);
set(gca, 'FontSize', 12); 
box off;

% legend({'Permutation (n=1000)', 'Actual Correlation'}, 'Location', 'northwest');

set(gcf, 'Units', 'centimeters');
set(gcf, 'Position', [2 2 10 10]); 

set(gca, 'Units', 'centimeters');
set(gca, 'Position', [1 1.5 8 7.5]); 

set(gcf, 'PaperPositionMode', 'auto');
fig_pos = get(gcf, 'PaperPosition');
set(gcf, 'PaperSize', [fig_pos(3), fig_pos(4)]); 

print(gcf, fullfile(proj_dir, 'step02_afterPrediction', 's01_get_medianPred', ['hist_' target_string '_low_permutation.pdf']), ...
    '-dpdf', '-painters', '-r600');

savefig(gcf, fullfile(proj_dir, 'step02_afterPrediction', 's01_get_medianPred', ['hist_' target_string '_low_permutation.fig']));
