%% ============================================================
% Extract low-risk subgroup AtlasLoadingSum for each SES variable
%
%% ============================================================

clear; 

%% =========================
% 1. User settings
%% =========================

SES_name = 'INR';

nNetwork = 17;

baseDir = '/Users/zhaoshaoling/Documents/new/Project/brainEnvGap';

topoRoot = fullfile(baseDir, 'medianAnalysis', 'only_inHighRisk', 'topoLabel');
csvDir = fullfile(topoRoot, 'top25');

atlasRootDir = fullfile(baseDir, 'interactionAnalysis', 'atlasLoadingSum');

outRootDir = fullfile(baseDir, 'medianAnalysis', 'only_inHighRisk', 'atlasLoadingSum', 'low25');

%% =========================
% 2. Set file names according to SES_name
%% =========================

if strcmp(SES_name, 'INR')
    fullCsvName = 'topoLabel_INR_n4835_merged_pfactor4y.csv';
    lowCsvName = 'topoLabel_INR_low25_General_withSESgap_merged_pfactor4y.csv';
    atlasSubDir = 'INR_v6';
elseif strcmp(SES_name, 'Edu')
    fullCsvName = 'topoLabel_Edu_n4842_merged_pfactor4y.csv';
    lowCsvName = 'topoLabel_Edu_low25_General_withSESgap_merged_pfactor4y.csv';
    atlasSubDir = 'Edu_v6';
elseif strcmp(SES_name, 'ADI')
    fullCsvName = 'topoLabel_ADI_n4965_merged_pfactor4y.csv';
    lowCsvName = 'topoLabel_ADI_low25_General_withSESgap_merged_pfactor4y.csv';
    atlasSubDir = 'ADI_v6';
else
    error('Unknown SES_name. Please use INR, Edu, or ADI.');
end

fullCsvFile = fullfile(topoRoot, fullCsvName);
lowCsvFile = fullfile(csvDir, lowCsvName);
atlasDir = fullfile(atlasRootDir, atlasSubDir);
outDir = fullfile(outRootDir, SES_name, 'low25');

if ~exist(outDir, 'dir')
    mkdir(outDir);
end

fprintf('\nProcessing SES: %s\n', SES_name);
fprintf('Full CSV: %s\n', fullCsvFile);
fprintf('Low-risk CSV: %s\n', lowCsvFile);
fprintf('Atlas dir: %s\n', atlasDir);
fprintf('Output dir: %s\n', outDir);

%% =========================
% 3. Read CSV files
%% =========================

fullTable = readtable(fullCsvFile, 'VariableNamingRule', 'preserve');
lowTable = readtable(lowCsvFile, 'VariableNamingRule', 'preserve');

if ~ismember('subject_id', fullTable.Properties.VariableNames)
    error('subject_id not found in full sample CSV.');
end

if ~ismember('subject_id', lowTable.Properties.VariableNames)
    error('subject_id not found in low-risk CSV.');
end

fullSubj = string(fullTable.subject_id);
lowSubj = string(lowTable.subject_id);

%% =========================
% 4. Match low-risk subjects to full sample
%% =========================

[isFound, lowIndexInFull] = ismember(lowSubj, fullSubj);

if any(~isFound)
    missingSubj = lowSubj(~isFound);
    fprintf('\nWarning: %d low-risk subjects were not found in full sample.\n', sum(~isFound));
    disp(missingSubj(1:min(10, length(missingSubj))));
    error('Some low-risk subject_id cannot be matched. Please check subject_id.');
end

fprintf('\nMatched subjects: %d / %d\n', sum(isFound), length(lowSubj));

if isempty(lowSubj) || any(ismissing(lowSubj) | strlength(strtrim(lowSubj)) == 0) || numel(unique(lowSubj)) ~= numel(lowSubj)
    error('Expected unique nonmissing subject IDs in the low-risk CSV.');
end

if isempty(fullSubj) || any(ismissing(fullSubj) | strlength(strtrim(fullSubj)) == 0) || numel(unique(fullSubj)) ~= numel(fullSubj)
    error('Expected unique nonmissing subject IDs in the full-sample CSV.');
end

matchTable = table(lowSubj, lowIndexInFull, 'VariableNames', {'subject_id', 'fullSampleRowIndex'});
writetable(matchTable, fullfile(outDir, sprintf('%s_low25_subject_match_index.csv', SES_name)));
save(fullfile(outDir, sprintf('%s_low25_subject_match_index.mat', SES_name)), 'lowSubj', 'fullSubj', 'lowIndexInFull');

%% =========================
% 5. Extract low-risk data from 17 network mat files
%% =========================

lowNetworkMat = zeros(length(lowSubj), nNetwork);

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
    
    atlasLow = atlasFull(lowIndexInFull, :);
    
    if size(atlasLow, 2) ~= 1
        error('Network %d has %d columns. Expected one column.', net, size(atlasLow, 2));
    end
    
    lowNetworkMat(:, net) = atlasLow;
    
    AtlasLoading10k_Sum_Network = atlasLow;
    
    outputMatFile = fullfile(outDir, sprintf('AtlasLoading10k_Sum_Network%d.mat', net));
    save(outputMatFile, 'AtlasLoading10k_Sum_Network');
    
    fprintf('Network %02d saved. Size = %d x %d\n', net, size(atlasLow, 1), size(atlasLow, 2));
end

%% =========================
% 6. Save combined 17-network table
%% =========================

networkVarNames = cell(1, nNetwork);

for net = 1:nNetwork
    networkVarNames{net} = sprintf('Network%d', net);
end

lowNetworkTable = array2table(lowNetworkMat, 'VariableNames', networkVarNames);
lowNetworkTable = addvars(lowNetworkTable, lowSubj, 'Before', 1, 'NewVariableNames', 'subject_id');

combinedCsvFile = fullfile(outDir, sprintf('%s_low25_AtlasLoading10k_Sum_17Networks.csv', SES_name));
combinedMatFile = fullfile(outDir, sprintf('%s_low25_AtlasLoading10k_Sum_17Networks.mat', SES_name));

writetable(lowNetworkTable, combinedCsvFile);
save(combinedMatFile, 'lowNetworkMat', 'lowSubj');

fprintf('\nDone for SES: %s\n', SES_name);
fprintf('Combined CSV saved: %s\n', combinedCsvFile);
fprintf('Combined MAT saved: %s\n', combinedMatFile);
