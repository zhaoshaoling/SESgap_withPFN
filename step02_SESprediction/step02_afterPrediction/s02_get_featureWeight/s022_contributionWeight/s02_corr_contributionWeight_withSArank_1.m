%% set path
clear;
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/PANDA_1.3.0_64'));
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/cifti-matlab-master'))
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/gifti-master'));
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/Collaborative_Brain_Decomposition-master/lib/freesurfer/'));
wb_command = getenv('WB_COMMAND');
if isempty(wb_command)
    wb_command = 'wb_command';
end

workingDir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
predictionDir = [workingDir '/step01_PLSprediction/atlasLoading20'];

outDir = [workingDir '/step02_afterPrediction/s02_get_featureWeight/s022_contributionWeight/top20_new'];

target_string_total = {'INR', 'Edu', 'ADI'};

%% load atlas label and SA gradient
sapce10k_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/step000_dataTransform';
template = load([sapce10k_dir '/groupAtlas_label_10k.mat']);
networkLabel = template.groupAtlas_label_10k;

% load gradient
L_cortex = gifti([workingDir '/step02_afterPrediction/s02_get_featureWeight/gradient_NMF/SensorimotorAssociation_Axis_LH.fsaverage5.func.gii']);
R_cortex = gifti([workingDir '/step02_afterPrediction/s02_get_featureWeight/gradient_NMF/SensorimotorAssociation_Axis_RH.fsaverage5.func.gii']);
L_cortex_1stGradient = L_cortex.cdata;
R_cortex_1stGradient = R_cortex.cdata;

%% for freesurfer surface data, get medial wall label
surfML = [fileparts(workingDir) '/fsaverage5/label/lh.Medial_wall.label'];
mwIndVec_l = read_medial_wall_label(surfML);
surfMR1 = [fileparts(workingDir) '/fsaverage5/label/rh.Medial_wall.label'];
mwIndVec_r = read_medial_wall_label(surfMR1);

medial_wall_label_left_nan = mwIndVec_l; 
medial_wall_label_right_nan = mwIndVec_r;

%% delete nan for gradient
L_cortex_1stGradient_denan = L_cortex_1stGradient;
L_cortex_1stGradient_denan(medial_wall_label_left_nan) = [];
R_cortex_1stGradient_denan = R_cortex_1stGradient;
R_cortex_1stGradient_denan(medial_wall_label_right_nan) = [];

gradient=[L_cortex_1stGradient;R_cortex_1stGradient];
gradient_denan=[L_cortex_1stGradient_denan;R_cortex_1stGradient_denan];

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string};
    results_string = {'results_high','results_low'};

    for i_dir = 1:2
        resultFolder = [predictionDir '/' target_string '/' results_string{i_dir}];
        PredictionFolder = [resultFolder '/PLSr1/AtlasLoading'];
        % load contribution weight
        contributionWeight_dir = [PredictionFolder '/WeightVisualize_OverallSES_RandomCV'];
        data_contributionWeight = cifti_read([contributionWeight_dir '/w_Brain_OverallSES_absSum_' target_string '_' results_string{i_dir} '.dscalar.nii']);

        %% delete nan for merged feature weight
        L_cortex= cifti_struct_dense_extract_surface_data(data_contributionWeight,'CORTEX_LEFT');
        R_cortex = cifti_struct_dense_extract_surface_data(data_contributionWeight,'CORTEX_RIGHT');

        L_cortex_mergedFW = L_cortex;
        L_cortex_mergedFW_denan = L_cortex;
        R_cortex_mergedFW = R_cortex;
        R_cortex_mergedFW_denan = R_cortex;
        L_cortex_mergedFW_denan(medial_wall_label_left_nan) = [];
        R_cortex_mergedFW_denan(medial_wall_label_right_nan) = [];

        mergedFW = [L_cortex_mergedFW;R_cortex_mergedFW];
        mergedFW_denan = [L_cortex_mergedFW_denan;R_cortex_mergedFW_denan];

        [R_nodenan,P] = corr(gradient,mergedFW,'Type','Spearman') % r=0.288

        [R_denan,P1] = corr(gradient_denan,mergedFW_denan,'Type','Spearman') % r=0.1

        weight_gradient=[mergedFW,gradient];

        % column name
        title={'Num','contributionWeight','gradient'};

        BD1 = 1:20484; % with medial wall
        BD2 = BD1.';
        result_table = table(BD2,weight_gradient(:,1),weight_gradient(:,2),'VariableNames',title);

        BD1 = 1:18715; % without medial wall
        BD2 = BD1.';
        result_table_denan = table(BD2,mergedFW_denan,gradient_denan,'VariableNames',title);

        %% write data table
        writetable(result_table_denan,[outDir '/contributionWeight_' target_string '_' results_string{i_dir} '_SAgradient10k_denan.csv']);
        writetable(result_table,[outDir '/contributionWeight_' target_string '_' results_string{i_dir} '_SAgradient10k.csv']);

    end
end