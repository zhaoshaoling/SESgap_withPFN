%% ============================================================
% Extract high-risk subgroup AtlasLoadingSum for each SES variable
%
%% ============================================================

clear; 

%% =========================
% 1. User settings
%% =========================

SES_name = 'INR'; % Options: 'INR', 'Edu', 'ADI'
percentNum = '25'; % Options: '20', '25', '30'

nNetwork = 17;

baseDir = '/Users/zhaoshaoling/Documents/new/Project/brainEnvGap';

csvDir = fullfile(baseDir, 'medianAnalysis', 'only_inHighRisk', 'topoLabel', ['top', percentNum]);

atlasRootDir = fullfile(baseDir, 'interactionAnalysis', 'atlasLoadingSum');

outRootDir = fullfile(baseDir, 'medianAnalysis', 'only_inHighRisk', 'atlasLoadingSum', 'new', ['high' percentNum]);

%% =========================
% 2. Set file names according to SES_name
%% =========================

if strcmp(SES_name, 'INR')
    fullCsvName = 'topoLabel_INR_n4835_merged_pfactor4y.csv';
    highCsvName = ['topoLabel_INR_high' percentNum '_General_withSESgap_merged_pfactor4y.csv'];
    atlasSubDir = 'INR_v6';
elseif strcmp(SES_name, 'Edu')
    fullCsvName = 'topoLabel_Edu_n4842_merged_pfactor4y.csv';
    highCsvName = ['topoLabel_Edu_high' percentNum '_General_withSESgap_merged_pfactor4y.csv'];
    atlasSubDir = 'Edu_v6';
elseif strcmp(SES_name, 'ADI')
    fullCsvName = 'topoLabel_ADI_n4965_merged_pfactor4y.csv';
    highCsvName = ['topoLabel_ADI_high' percentNum '_General_withSESgap_merged_pfactor4y.csv'];
    atlasSubDir = 'ADI_v6';
else
    error('Unknown SES_name. Please use INR, Edu, or ADI.');
end

fullCsvFile = fullfile(baseDir, 'medianAnalysis', 'only_inHighRisk', 'topoLabel', fullCsvName);
highCsvFile = fullfile(csvDir, highCsvName);
atlasDir = fullfile(atlasRootDir, atlasSubDir);
% outDir = fullfile(outRootDir, SES_name, ['high' percentNum]);
outDir = fullfile(outRootDir, SES_name);

if ~exist(outDir, 'dir')
    mkdir(outDir);
end

fprintf('\nProcessing SES: %s\n', SES_name);
fprintf('Full CSV: %s\n', fullCsvFile);
fprintf('High-risk CSV: %s\n', highCsvFile);
fprintf('Atlas dir: %s\n', atlasDir);
fprintf('Output dir: %s\n', outDir);

%% =========================
% 3. Read CSV files
%% =========================

fullTable = readtable(fullCsvFile, 'VariableNamingRule', 'preserve');
highTable = readtable(highCsvFile, 'VariableNamingRule', 'preserve');

if ~ismember('subject_id', fullTable.Properties.VariableNames)
    error('subject_id not found in full sample CSV.');
end

if ~ismember('subject_id', highTable.Properties.VariableNames)
    error('subject_id not found in high-risk CSV.');
end

fullSubj = string(fullTable.subject_id);
highSubj = string(highTable.subject_id);

%% =========================
% 4. Match high-risk subjects to full sample
%% =========================

[isFound, highIndexInFull] = ismember(highSubj, fullSubj);

if any(~isFound)
    missingSubj = highSubj(~isFound);
    fprintf('\nWarning: %d high-risk subjects were not found in full sample.\n', sum(~isFound));
    disp(missingSubj(1:min(10, length(missingSubj))));
    error('Some high-risk subject_id cannot be matched. Please check subject_id.');
end

fprintf('\nMatched subjects: %d / %d\n', sum(isFound), length(highSubj));

if isempty(highSubj) || any(ismissing(highSubj) | strlength(strtrim(highSubj)) == 0) || numel(unique(highSubj)) ~= numel(highSubj)
    error('Expected unique nonmissing subject IDs in the high-risk CSV.');
end

if isempty(fullSubj) || any(ismissing(fullSubj) | strlength(strtrim(fullSubj)) == 0) || numel(unique(fullSubj)) ~= numel(fullSubj)
    error('Expected unique nonmissing subject IDs in the full-sample CSV.');
end

matchTable = table(highSubj, highIndexInFull, 'VariableNames', {'subject_id', 'fullSampleRowIndex'});
writetable(matchTable, fullfile(outDir, sprintf(['%s_high' percentNum '_subject_match_index.csv'], SES_name)));
save(fullfile(outDir, sprintf(['%s_high' percentNum '_subject_match_index.mat'], SES_name)), 'highSubj', 'fullSubj', 'highIndexInFull');

%% =========================
% 5. Extract high-risk data from 17 network mat files
%% =========================

highNetworkMat = zeros(length(highSubj), nNetwork);

for net = 1:nNetwork
    
    inputMatFile = fullfile(atlasDir, sprintf('AtlasLoading10k_Sum_Network%d.mat', net));
    
    if ~exist(inputMatFile, 'file')
        error('MAT file not found: %s', inputMatFile);
    end
    
    tmp = load(inputMatFile, 'AtlasLoading10k_Sum');
    if ~isfield(tmp, 'AtlasLoading10k_Sum') || ~isnumeric(tmp.AtlasLoading10k_Sum)
        error('Expected numeric AtlasLoading10k_Sum in %s.', inputMatFile);
    end
    atlasFull = tmp.AtlasLoading10k_Sum;
    
    if size(atlasFull, 1) ~= height(fullTable)
        if size(atlasFull, 2) == height(fullTable)
            atlasFull = atlasFull';
        else
            error('Dimension mismatch in %s. atlasFull size = %d x %d, fullTable rows = %d.', inputMatFile, size(atlasFull, 1), size(atlasFull, 2), height(fullTable));
        end
    end
    
    atlasHigh = atlasFull(highIndexInFull, :);
    
    if size(atlasHigh, 2) ~= 1
        error('Network %d has %d columns. Expected one column.', net, size(atlasHigh, 2));
    end
    
    highNetworkMat(:, net) = atlasHigh;
    
    AtlasLoading10k_Sum_Network = atlasHigh;
    
    outputMatFile = fullfile(outDir, sprintf('AtlasLoading10k_Sum_Network%d.mat', net));
    save(outputMatFile, 'AtlasLoading10k_Sum_Network');
    
    fprintf('Network %02d saved. Size = %d x %d\n', net, size(atlasHigh, 1), size(atlasHigh, 2));
end

%% =========================
% 6. Save combined 17-network table
%% =========================

networkVarNames = cell(1, nNetwork);

for net = 1:nNetwork
    networkVarNames{net} = sprintf('Network%d', net);
end

highNetworkTable = array2table(highNetworkMat, 'VariableNames', networkVarNames);
highNetworkTable = addvars(highNetworkTable, highSubj, 'Before', 1, 'NewVariableNames', 'subject_id');

combinedCsvFile = fullfile(outDir, sprintf(['%s_high' percentNum '_AtlasLoading10k_Sum_17Networks.csv'], SES_name));
combinedMatFile = fullfile(outDir, sprintf(['%s_high' percentNum '_AtlasLoading10k_Sum_17Networks.mat'], SES_name));

writetable(highNetworkTable, combinedCsvFile);
save(combinedMatFile, 'highNetworkMat', 'highSubj');

fprintf('\nDone for SES: %s\n', SES_name);
fprintf('Combined CSV saved: %s\n', combinedCsvFile);
fprintf('Combined MAT saved: %s\n', combinedMatFile);
