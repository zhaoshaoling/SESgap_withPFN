clear
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/MATLAB/gifti-master'))
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/Collaborative_Brain_Decomposition-master/lib/freesurfer/'));
wb_command = getenv('WB_COMMAND');
if isempty(wb_command)
    wb_command = 'wb_command';
end

proj_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
weight_dir = [proj_dir '/step02_afterPrediction/s02_get_featureWeight/s023_atlasLabel/featureWeight_files'];
atlas = 'MSHBM';

thresholds = 25;

ses_types = {'INR', 'Edu', 'ADI'};

group_types = {'high', 'low'};

for t = 1:length(thresholds)
    thresh = thresholds(t);
    thresh_str = num2str(thresh);

    for s = 1:length(ses_types)
        ses = ses_types{s};

        for g = 1:length(group_types)
            group = group_types{g};

            weight_file = fullfile(weight_dir, sprintf('PLSweightMedian_%s_%s_%s%s.csv', atlas, ses, group, thresh_str));
            weight_table = readtable(weight_file);
            w_Brain_OverallPsyFactor = weight_table{:, 1};
            w_Brain_OverallPsyFactor(w_Brain_OverallPsyFactor==0) = 0.003;
            
            pred_label = [atlas '_' ses '_' group thresh_str];
            
            %% for freesurfer surface data
            surfML = [fileparts(proj_dir) '/fsaverage5/label/lh.Medial_wall.label'];
            mwIndVec_l = read_medial_wall_label(surfML);
            Index_l = setdiff([1:10242], mwIndVec_l);
            surfMR1 = [fileparts(proj_dir) '/fsaverage5/label/rh.Medial_wall.label'];
            mwIndVec_r = read_medial_wall_label(surfMR1);
            Index_r = setdiff([1:10242], mwIndVec_r); %%length(lh.Medial_wall)+length(lh.cortex)

            NonZeroIndex = [Index_l, Index_r+10242];

            %% Display sum absolute weight of the 17 maps

            Loading_lh_Matrix= zeros(10242,1);
            Loading_lh_Matrix(Index_l)= w_Brain_OverallPsyFactor(1:length(Index_l));
            Loading_rh_Matrix= zeros(10242,1);
            Loading_rh_Matrix(Index_r)= w_Brain_OverallPsyFactor(length(Index_l)+1:end);

            %% Display weight of all regions
            VisualizeFolder = weight_dir;
            V_lh = gifti;
            V_lh.cdata = Loading_lh_Matrix;
            V_lh_File = [VisualizeFolder '/w_Brain_OverallSES_Abs_sum_RandomCV_lh.func.gii'];
            save(V_lh, V_lh_File);
            pause(1);
            V_rh = gifti;
            V_rh.cdata = Loading_rh_Matrix;
            V_rh_File = [VisualizeFolder '/w_Brain_OverallSES_Abs_sum_RandomCV_rh.func.gii'];
            save(V_rh, V_rh_File);
            % combine 
            cmd = [wb_command ' -cifti-create-dense-scalar ' VisualizeFolder '/w_Brain_' pred_label '_RandomCV' ...
                     '.dscalar.nii -left-metric ' V_lh_File ' -right-metric ' V_rh_File];
            system(cmd);
            pause(1);
            system(['rm -rf ' V_lh_File ' ' V_rh_File]);
            
        end
    end
end
