clear
addpath(genpath('/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/Collaborative_Brain_Decomposition-master/lib/freesurfer/'));

target_string_total = {'INR', 'Edu', 'ADI'};
working_dir = '/GPFS/zhaoshaoling_lab_permanent/zhaoshaoling1/Project/NMF_NeuronCui/BMCMed';
proj_dir = [working_dir '/step02_afterPrediction/s02_get_featureWeight/s022_contributionWeight'];
results_dir = [proj_dir '/top30_new'];

%% for freesurfer surface data, get medial wall label
surfML = [fileparts(working_dir) '/fsaverage5/label/lh.Medial_wall.label']; 
mwIndVec_l = read_medial_wall_label(surfML);
Index_l = setdiff([1:10242], mwIndVec_l);

surfMR1 = [fileparts(working_dir) '/fsaverage5/label/rh.Medial_wall.label']; 
mwIndVec_r = read_medial_wall_label(surfMR1);
Index_r = setdiff([1:10242], mwIndVec_r); %%length(lh.Medial_wall)+length(lh.cortex)

for i_string = 1:length(target_string_total)
    target_string = target_string_total{i_string};
    results_string = {'results_high','results_low'};
    for i_dir = 1:2
        table_mergedWeight = readtable([results_dir '/contributionWeight_' target_string '_' results_string{i_dir} '_SAgradient10k_denan.csv']); 
        %%% vertex num, weight, gradient
        %%% feature weight
        data_contributionWeight = table_mergedWeight.contributionWeight;
        %%% SA gradient
        data_gradient = table_mergedWeight.gradient;

        % spin test gradient data in 10k
        gradient_dir= [proj_dir '/SpinTest'];
        load([gradient_dir '/SAgradient_withMedialWall_fs5_permTotal.mat']);
        Perm_data = SAgradient_withMedialWall_fs5_total;
        bigrotl = Perm_data(:,1:10242);
        bigrotr = Perm_data(:,10242+1:end);
        Perm_All_NoMedialWall = [bigrotl(:, Index_l) bigrotr(:, Index_r)];

        %% compute the significance with SpinTest
        [R_actual,P] = corr(data_contributionWeight,data_gradient,'Type','Spearman')

        Perm_All_NoMedialWall_new = Perm_All_NoMedialWall;
        Perm_All_NoMedialWall_new(find(isnan(Perm_All_NoMedialWall_new)==1))=0;

        for i=1:1000
            permGradient = Perm_data(i,:);
            permGradient(find(isnan(permGradient)==1))=0;%n=20484

            [R_perm,P_perm] = corr(data_contributionWeight, permGradient','Type','Spearman');
            R_perm_total(i) = R_perm;
        end

        perm_PValue = length(find(R_perm_total > R_actual)) / 1000

        save([results_dir '/contributionWeight_' target_string  '_' results_string{i_dir} '_SAgradient_R_perm_total.mat'],...
            'R_perm_total','perm_PValue', 'R_actual');
    end
end
