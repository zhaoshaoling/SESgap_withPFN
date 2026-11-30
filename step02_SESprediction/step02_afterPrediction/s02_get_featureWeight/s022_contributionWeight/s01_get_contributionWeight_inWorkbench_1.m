clear;
clc;

addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/PANDA_1.3.0_64'));
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/gifti-master'));
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/Collaborative_Brain_Decomposition-master/lib/freesurfer/'));

wb_command = getenv('WB_COMMAND');
if isempty(wb_command)
    wb_command = 'wb_command';
end

workingDir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';

predictionDir = [workingDir '/step01_PLSprediction/atlasLoading30'];

target_string_total = {'INR', 'Edu', 'ADI'};

%% basic settings
vertexNumNonZero = 121086;       % original setting, kept for consistency
Space_vertexNumber = 18715;      % fsaverage5 cortex vertices after medial wall removal
nNetworks = 17;

%% fsaverage5 medial wall labels
surfML = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/fsaverage5/label/lh.Medial_wall.label';
mwIndVec_l = read_medial_wall_label(surfML);
Index_l = setdiff(1:10242, mwIndVec_l);

surfMR = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/fsaverage5/label/rh.Medial_wall.label';
mwIndVec_r = read_medial_wall_label(surfMR);
Index_r = setdiff(1:10242, mwIndVec_r);

fprintf('Left cortex vertices: %d\n', length(Index_l));
fprintf('Right cortex vertices: %d\n', length(Index_r));
fprintf('Total cortex vertices: %d\n', length(Index_l) + length(Index_r));

if length(Index_l) + length(Index_r) ~= Space_vertexNumber
    error('Mismatch: Index_l + Index_r = %d, but Space_vertexNumber = %d', ...
        length(Index_l) + length(Index_r), Space_vertexNumber);
end

for i_string = 1:length(target_string_total)

    target_string = target_string_total{i_string};
    results_string = {'results_high', 'results_low'};

    fprintf('\n============================================================\n');
    fprintf('Processing SES: %s\n', target_string);
    fprintf('============================================================\n');

    %% load feature-space NonZeroIndex
    atlasLoadingFolder = [workingDir '/step00_getSubjData/s07_getAtlasFeature4Predict/atlasLoading_fs5/' target_string];

    nonzero_file = [atlasLoadingFolder '/NonZeroIndex.mat'];

    if ~exist(nonzero_file, 'file')
        error('NonZeroIndex file not found: %s', nonzero_file);
    end

    load(nonzero_file);  % loads variable: NonZeroIndex

    if ~exist('NonZeroIndex', 'var')
        error('Variable NonZeroIndex not found in: %s', nonzero_file);
    end

    %% IMPORTANT:
    %% save feature-space index with a new name
    %% Do NOT overwrite this variable later.
    FeatureNonZeroIndex = NonZeroIndex(:);
    clear NonZeroIndex;

    totalVertexNum = Space_vertexNumber * nNetworks;

    fprintf('FeatureNonZeroIndex length: %d\n', length(FeatureNonZeroIndex));
    fprintf('Total feature space size: %d\n', totalVertexNum);

    if max(FeatureNonZeroIndex) > totalVertexNum
        error('FeatureNonZeroIndex exceeds total feature number. max index = %d, totalVertexNum = %d', ...
            max(FeatureNonZeroIndex), totalVertexNum);
    end

    %% high / low
    for i_dir = 1:length(results_string)

        result_name = results_string{i_dir};

        fprintf('\n------------------------------------------------------------\n');
        fprintf('Processing group: %s\n', result_name);
        fprintf('------------------------------------------------------------\n');

        resultFolder = [predictionDir '/' target_string '/' result_name];
        PredictionFolder = [resultFolder '/PLSr1/AtlasLoading/'];

        dscalar_name = [target_string '_' result_name];

        %% get PLS feature weight
        VisualizeFolder = [PredictionFolder '/WeightVisualize_OverallSES_RandomCV'];
        weight_file = [VisualizeFolder '/w_Brain_OverallSES.mat'];

        if ~exist(weight_file, 'file')
            error('Weight file not found: %s', weight_file);
        end

        load(weight_file);  % loads variable: w_Brain_OverallSES

        if ~exist('w_Brain_OverallSES', 'var')
            error('Variable w_Brain_OverallSES not found in: %s', weight_file);
        end

        w_Brain_OverallSES = w_Brain_OverallSES(:);

        fprintf('w_Brain_OverallSES length: %d\n', length(w_Brain_OverallSES));

        %% check length
        if length(w_Brain_OverallSES) ~= length(FeatureNonZeroIndex)
            error(['Length mismatch for %s %s:\n' ...
                   'length(w_Brain_OverallSES) = %d\n' ...
                   'length(FeatureNonZeroIndex) = %d'], ...
                   target_string, result_name, ...
                   length(w_Brain_OverallSES), length(FeatureNonZeroIndex));
        end

        %% put PLS weights back to full feature space
        %% full feature space = 17 networks × 18715 cortical vertices
        totalVertex = zeros(totalVertexNum, 1);
        totalVertex(FeatureNonZeroIndex) = w_Brain_OverallSES;

        %% split into 17 networks
        network17_wholeBrainWeight = zeros(nNetworks, Space_vertexNumber);

        for i_net = 1:nNetworks
            idx_start = (i_net - 1) * Space_vertexNumber + 1;
            idx_end   = i_net * Space_vertexNumber;

            network_weight = totalVertex(idx_start:idx_end);
            network17_wholeBrainWeight(i_net, :) = network_weight(:)';
        end

        %% sum absolute weights across 17 networks
        network17merged_wholeBrainWeight = sum(abs(network17_wholeBrainWeight), 1);

        %% optional: get top 25% features
        % [top25_values, linear_indices] = maxk(network17merged_wholeBrainWeight(:), k);
        % network17merged_wholeBrainWeight_top25(linear_indices) = top25_values;

        %% choose what to visualize
        w_Brain = network17merged_wholeBrainWeight;

        w_Brain = w_Brain(:);

        if length(w_Brain) ~= Space_vertexNumber
            error('w_Brain length mismatch: length(w_Brain) = %d, Space_vertexNumber = %d', ...
                length(w_Brain), Space_vertexNumber);
        end

        %% map fsaverage5 cortex data back to full fsaverage5 surface
        Loading_lh_Matrix = zeros(10242, 1);
        Loading_rh_Matrix = zeros(10242, 1);

        nL = length(Index_l);
        nR = length(Index_r);

        Loading_lh_Matrix(Index_l) = w_Brain(1:nL);
        Loading_rh_Matrix(Index_r) = w_Brain(nL + 1:nL + nR);

        %% save left metric
        V_lh = gifti;
        V_lh.cdata = Loading_lh_Matrix;
        V_lh_File = [VisualizeFolder '/w_Brain_OverallSES_Abs_sum_RandomCV_lh.func.gii'];
        save(V_lh, V_lh_File);
        pause(1);

        %% save right metric
        V_rh = gifti;
        V_rh.cdata = Loading_rh_Matrix;
        V_rh_File = [VisualizeFolder '/w_Brain_OverallSES_Abs_sum_RandomCV_rh.func.gii'];
        save(V_rh, V_rh_File);
        pause(1);

        %% create CIFTI dense scalar
        out_dscalar = [VisualizeFolder '/new_w_Brain_OverallSES_absSum_' dscalar_name '.dscalar.nii'];

        cmd = [wb_command ...
            ' -cifti-create-dense-scalar ' out_dscalar ...
            ' -left-metric ' V_lh_File ...
            ' -right-metric ' V_rh_File];

        fprintf('Running command:\n%s\n', cmd);
        system(cmd);
        pause(1);

        %% remove temporary gifti files
        system(['rm -rf ' V_lh_File ' ' V_rh_File]);

        %% clear group-specific variables
        clear w_Brain_OverallSES totalVertex network17_wholeBrainWeight ...
              network17merged_wholeBrainWeight w_Brain ...
              Loading_lh_Matrix Loading_rh_Matrix V_lh V_rh;

        fprintf('Finished: %s %s\n', target_string, result_name);
        fprintf('Output: %s\n', out_dscalar);

    end
end
