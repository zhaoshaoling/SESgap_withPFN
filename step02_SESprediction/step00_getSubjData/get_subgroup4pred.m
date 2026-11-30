% Align the historical atlas matrix to the participant lists from Step 01.
projectRoot = getenv('BRAINENV_PROJECT_ROOT');
if isempty(projectRoot)
    projectRoot = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
end
inputDir = fullfile(projectRoot, 'step00_getSubjData', 's07_getAtlasFeature4Predict');
selectionDir = getenv('BRAINENV_PARTICIPANTS_OUTPUT');
if isempty(selectionDir)
    selectionDir = fullfile(projectRoot, 'step01_participantsSelection', 'output');
end

baseline = readtable(fullfile(selectionDir, 'baseline_cohort_quartiles.csv'), 'TextType', 'string');
scoreNames = {'General', 'Ext', 'Int', 'ADHD'};
assert(numel(unique(baseline.subject_id)) == height(baseline), 'Duplicate baseline subject IDs.');
eligibleIDs = baseline.subject_id(all(isfinite(baseline{:, scoreNames}), 2));

targets = {'INR', 'Edu', 'ADI'};
for target = targets
    ses = target{1};
    atlasDir = fullfile(inputDir, 'atlasLoading_fs5', ses);
    labelDir = fullfile(inputDir, 'topoLabel');
    original = readtable(fullfile(labelDir, ['topoLabel_' ses '.csv']), 'TextType', 'string');
    featureFile = fullfile(atlasDir, 'AtlasLoading_All_RemoveZeros4pred.mat');
    if ~isfile(featureFile)
        featureFile = fullfile(atlasDir, 'AtlasLoading_All_RemoveZeros.mat');
    end
    features = load(featureFile, 'AtlasLoading_All_RemoveZeros');
    X = features.AtlasLoading_All_RemoveZeros;
    assert(size(X, 1) == height(original), 'Atlas row count differs from source labels for %s.', ses);
    assert(numel(unique(original.subject_id)) == height(original), 'Duplicate atlas subject IDs for %s.', ses);

    for pct = [20, 25, 30]
        subgroupDir = fullfile(labelDir, 'demo_subgroup', num2str(pct));
        if ~isfolder(subgroupDir)
            mkdir(subgroupDir);
        end
        for tail = {'low', 'high'}
            group = sprintf('%s%d_General', tail{1}, pct);
            labelName = sprintf('topoLabel_%s_%s.csv', ses, group);
            covName = sprintf('covariates_%s_%s.csv', ses, group);
            labels = readtable(fullfile(selectionDir, labelName), 'TextType', 'string');
            covariates = readtable(fullfile(selectionDir, covName), 'TextType', 'string');
            assert(isequal(labels.subject_id, covariates.subject_id), 'Label and covariate rows differ for %s.', group);
            [found, rows] = ismember(labels.subject_id, original.subject_id);
            assert(all(found) && all(ismember(labels.subject_id, eligibleIDs)), ...
                'The atlas or eligible baseline cohort is missing subjects for %s %s.', ses, group);
            AtlasLoading_All_RemoveZeros = X(rows, :);
            save(fullfile(atlasDir, ['AtlasLoading_' group '.mat']), 'AtlasLoading_All_RemoveZeros', '-v7.3');
            writetable(labels, fullfile(subgroupDir, labelName));
            writetable(covariates, fullfile(subgroupDir, covName));
        end
    end

    if strcmp(ses, 'INR')
        % The random-split null uses the same eligible INR cohort as the observed tails.
        covariates = readtable(fullfile(labelDir, 'AgeSexMotionSite_INR.csv'), 'TextType', 'string');
        rows = ismember(original.subject_id, eligibleIDs);
        labels = original(rows, :);
        [found, covRows] = ismember(labels.subject_id, covariates.subject_id);
        assert(all(found) && numel(unique(covariates.subject_id)) == height(covariates), ...
            'Missing or duplicate INR covariate IDs.');
        fields = {'subject_id', 'age', 'sex', 'motion', 'site_id'};
        AtlasLoading_All_RemoveZeros = X(rows, :);
        save(fullfile(atlasDir, 'AtlasLoading_baselineEligible_General.mat'), ...
            'AtlasLoading_All_RemoveZeros', '-v7.3');
        writetable(labels, fullfile(labelDir, 'topoLabel_INR_baselineEligible_General.csv'));
        writetable(covariates(covRows, fields), fullfile(labelDir, 'covariates_INR_baselineEligible_General.csv'));
    end
end
