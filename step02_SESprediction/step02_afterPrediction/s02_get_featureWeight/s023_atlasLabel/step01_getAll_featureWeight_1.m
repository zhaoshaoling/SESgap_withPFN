clear;
atlas_label = {'NMF', 'MSHBM'};
pred_label = {'INR', 'Edu', 'ADI'};
subgroup_label = {'high25', 'low25'};

proj_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
data_dir = [proj_dir '/step01_PLSprediction/atlasLabel'];
code_dir = [proj_dir '/step02_afterPrediction/s02_get_featureWeight/s023_atlasLabel'];

for i_atlas = 1:length(atlas_label)
    atlas_string = atlas_label{i_atlas}
    pred_dir = [data_dir '/' atlas_string '/final_' atlas_string];
    
    for i_pred = 1:length(pred_label)
        pred_string = pred_label{i_pred}
        results_dir = [pred_dir '/' pred_string];
        
        for i_subgroup = 1:length(subgroup_label)
            subgroup_string = subgroup_label{i_subgroup}
            file_dir = [results_dir '/' subgroup_string '/PLSr1/AtlasLoading/SES_CategoryFeatures_partialCorr_RandomCV'];
            
            output_dir = [code_dir '/featureWeight_files/' atlas_string '/' pred_string '/' subgroup_string];
            mkdir(output_dir)

            for i_cv = 1:101
                file_path = [file_dir '/Time_' num2str(i_cv-1)];
                files = dir(fullfile(file_path, '*partial_corr*.csv'));
                assert(numel(files) == 2, 'Expected two fold weight CSVs in %s.', file_path);
                for fold = 1:numel(files)
                    dest = fullfile(output_dir, sprintf('Time_%03d_%s', i_cv-1, files(fold).name));
                    copyfile(fullfile(files(fold).folder, files(fold).name), dest);
                end
            end
        end
    end
end
