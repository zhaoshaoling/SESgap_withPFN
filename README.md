# SESgap_withPFN

Analysis code for our paper “*Association Between Psychopathology, Socioeconomic Status, and Personalized Functional Network Topography in Children*”.

This study uses baseline resting-state fMRI from 6,001 children aged 9–10 years in the Adolescent Brain Cognitive Development (ABCD) Study, with psychopathology assessments from baseline through four-year follow-up. We compare children in the highest and lowest quartiles of the baseline general psychopathology factor (p-factor) and use 17 personalized functional networks (PFNs) to predict three measures of socioeconomic status (SES): income-to-needs ratio (INR), parental education (EDU), and area deprivation index (ADI). We assess how predictive contributions align with the sensorimotor–association (S–A) cortical axis, and examined whether the difference between out-of-fold predicted and observed SES (the **SES gap**) is associated with psychopathology dimensions. Exploratory mediation analyses examine the contribution of individual networks to these associations.

## Data availability and inputs

- Resting-state fMRI inputs come from the [ABCD-BIDS Community Collection (ABCC), release 1.1.0](https://nda.nih.gov/edit_collection.html?id=3165). Demographic and longitudinal behavioral measures come from [ABCD Release 5.1](https://nda.nih.gov/edit_collection.html?id=2573). Obtain participant-level data through the applicable NIMH Data Archive access process.

- Participant selection starts from prepared demographic, SES, and covariate tables and precomputed Child Behavior Checklist bifactor scores.

- Prediction expects precomputed NMF or MS-HBM features and original subject-order tables.

- The `output/` directories contain generated figures in this checkout.

## Software and system requirements

- **Participant selection, GAM and mediation** — R with `rmarkdown`, `knitr`, and Pandoc. Install `dplyr`, `tidyr`, `purrr`, `readr`, `ggplot2`, `patchwork`, `mgcv`, `broom`, `lmerTest`, `lme4`, `stringr`, `tidyverse`, and `mediation`.

- **Prediction, statistics and plots** — Python 3 with NumPy, SciPy, pandas, h5py, scikit-learn, statsmodels, joblib, pingouin, and Matplotlib.

- **Atlas and surface analysis** — MATLAB with Statistics and Machine Learning Toolbox, the surface I/O libraries listed below, and [Connectome Workbench](https://www.humanconnectome.org/software/connectome-workbench) for `wb_command`. Some scripts also reference FreeSurfer surfaces and helper functions and the PANDA 1.3.0 toolbox path.

- **Cluster execution** — Linux, a shared filesystem such as GPFS, and Slurm (`sbatch`) for the supplied prediction launchers. The R reports and Python plots can run locally with the required derivative inputs.

Local checks during development used macOS 15.3, MATLAB R2022a, R 4.5.2, and Python 3.13.5 for selected scripts. These are reference versions for local checks. The complete Linux/Slurm workflow requires the study data and cluster configuration.

## Repository layout and figure guide

Figure numbers follow the manuscript caption labels. A **plot** entry identifies a script that renders the named panel or component. A **calculation** entry identifies code that generates inputs for the panel.

## [`step01_participantsSelection/`](step01_participantsSelection/)

- [`step01_participantsSelection_SL.Rmd`](step01_participantsSelection/step01_participantsSelection_SL.Rmd) joins the 6,001-participant imaging cohort to baseline p-factor scores, assigns general p-factor quartiles, and constructs SES-specific high and low groups at 20%, 25%, and 30%. It exports aligned subgroup and covariate tables for prediction.

- [`output/`](step01_participantsSelection/output/) contains the [Figure 1A boxplot](step01_participantsSelection/output/Fig1A_pfactor_boxplot_v2.pdf) and [Figure 1C SES distributions](step01_participantsSelection/output/Fig1C_SES_subgroup_distributions_v2.pdf). Figure 1B is the CBCL bifactor schematic.

## [`step02_SESprediction/`](step02_SESprediction/)

### Participant data and prediction

- [`step00_getSubjData/`](step02_SESprediction/step00_getSubjData/) — `get_subgroup4pred.m` matches Step 01 subgroup lists to the full atlas matrices by subject ID, then writes the feature matrices and aligned prediction inputs.

- [`step01_SESprediction/`](step02_SESprediction/step01_SESprediction/) — PLS regression (PLS-R) entry points and implementations for the two feature representations below.

- [`step01_SESprediction/atlasLoading/`](step02_SESprediction/step01_SESprediction/atlasLoading/) — The [random-CV entry point](step02_SESprediction/step01_SESprediction/atlasLoading/Step_1st_Prediction_OverallPsyFactor_RandomCV_1.py) runs 101 repetitions of two-fold CV and supports outcome permutation. The PLS-R module writes fold-level predictions, accuracy, and coefficients. The historically named `bootstrap_1.py` entry point generates the subgroup-difference null by drawing two disjoint random 25% groups without replacement. **Calculation** for Figure 2A–B and the 20%/30% sensitivity analyses in eFigure 2.

- [`step01_SESprediction/atlasLabel/`](step02_SESprediction/step01_SESprediction/atlasLabel/) — Categorical atlas-label prediction and partial-correlation code for the discrete NMF/MS-HBM comparison in eFigure 3. The supplied driver references a separate `PLSr1_CZ_Random_CategoryFeatures_partialCorr_perm` module, which must be supplied for that entry point.

### Prediction summaries and feature weights

- [`step02_afterPrediction/`](step02_SESprediction/step02_afterPrediction/) — Summarizes model accuracy, derives SES gaps, and processes predictive feature weights.

- [`step02_afterPrediction/s01_get_medianPred/`](step02_SESprediction/step02_afterPrediction/s01_get_medianPred/) — `s01a_getMedianPred_1.m` identifies the median prediction run. `s01b_getPred_accSig_1.m` and `s02_getMedian_subgroupDiff_1.m` summarize prediction significance and subgroup differences. `s03_getSESgap_withMedianPred_1.m` writes predicted minus observed SES from median-run fold predictions. **Calculation** for Figure 2A–B and the SES gap inputs to Figure 3.

- [`step02_afterPrediction/s02_get_featureWeight/`](step02_SESprediction/step02_afterPrediction/s02_get_featureWeight/) — Processes feature weights for the three workflows below.

- [`s021_sum_of_weight/`](step02_SESprediction/step02_afterPrediction/s02_get_featureWeight/s021_sum_of_weight/) — Summarizes absolute weights across the 17 PFNs, computes network-average S–A ranks and tests alignment with spatial rotations. **Calculation** for the rank ordering in Figure 1D and network-level results in Figure 2D.

- [`s022_contributionWeight/`](step02_SESprediction/step02_afterPrediction/s02_get_featureWeight/s022_contributionWeight/) — Creates vertex-level contribution maps, aligns weights with S–A ranks and evaluates spatial correspondence. **Calculation** for the maps and density plots in Figure 2C.

- [`s023_atlasLabel/`](step02_SESprediction/step02_afterPrediction/s02_get_featureWeight/s023_atlasLabel/) — Collects fold-level categorical-feature weights, summarizes median weights by vertex, and prepares maps for Connectome Workbench.

### Figure 2 plots

[`figurePlot/`](step02_SESprediction/figurePlot/)

Renders the panel components listed below from archived prediction and weight summaries.

- [Figure 2A](step02_SESprediction/figurePlot/Fig2A_ADI_predictions.py) — Observed versus predicted ADI in the median-accuracy runs.

- [Figure 2B](step02_SESprediction/figurePlot/Fig2B_upper_prediction_accuracy.py) — Prediction accuracy across 101 CV repetitions.

- [Figure 2C](step02_SESprediction/figurePlot/Fig2C_vertex_weight_density.py) — Vertex-level density and quartile-specific fits.

- [Figure 2D](step02_SESprediction/figurePlot/Fig2D_network_weight_scatter.py) — Centered network weight and S–A rank scatterplots.

- [`figurePlot/output/`](step02_SESprediction/figurePlot/output/) — Generated Figure 2 PDFs.

## [`step03_SESgap/`](step03_SESgap/)

### GAM analyses and Figure 3B

- [`step03a_GAM_SESgap.Rmd`](step03_SESgap/step03a_GAM_SESgap.Rmd) and [`step03b_GAM_baselineSES.Rmd`](step03_SESgap/step03b_GAM_baselineSES.Rmd) — Configurable single-SES, single-subgroup notebooks for GAM and linear or linear mixed model analyses. Used for subgroup checks and analyses supporting eFigure 4.

- [Figure 3B forest plots](step03_SESgap/step03c_plot_Fig3B.py) — **Plot** for both rows of Figure 3B. Reads the two consolidated GAM result CSVs, shows standardized coefficients and 95% intervals, and fills markers when BH-adjusted q < .05 across the five waves within a domain, SES measure, and quartile.

- [`output/`](step03_SESgap/output/) — Includes the two Figure 3B forest plots as PDFs.

### [`step03d_mediation/`](step03_SESgap/step03d_mediation/)

The `step01a` and `step01b` MATLAB scripts match high- and low-quartile participants to 17 network-loading summaries. `step02a_mediate_with_SESgap.Rmd` estimates indirect and direct effects of SES gaps through network loadings, supporting the Network 16 results in **Figure 3C**. `step02b_mediate_with_baselineSES.Rmd` runs the observed-SES comparison using individual networks and Yeo-7 summaries.

[`step03a_mediate_withScreenTime/`](step03_SESgap/step03d_mediation/step03a_mediate_withScreenTime/) tests whether youth- and parent-reported screen time mediates associations between SES gaps and psychopathology.

[`step03b_mediate_withSleep/`](step03_SESgap/step03d_mediation/step03b_mediate_withSleep/) tests whether sleep disturbances mediate associations between SES gaps and psychopathology.

## Running the analyses

1. From `step01_participantsSelection/`, knit `step01_participantsSelection_SL.Rmd` with the prepared input tables. The `output_dir` parameter defaults to `output`.

2. In Step 02, set `BRAINENV_PROJECT_ROOT` and `BRAINENV_PARTICIPANTS_OUTPUT` for `get_subgroup4pred.m`. Review the remaining Step 02 scripts for hard-coded cluster paths, including the historical `BMCMed/step01_PLSprediction` result layout. Run the PLS-R and post-prediction scripts before assembling the downstream phenotype tables. Set `WB_COMMAND` for Workbench scripts when the executable is outside the shell search path.

3. To regenerate Figure 2 from the archive, set `BRAINENV_FIGURE_ROOT` to the directory containing the archived `data/` tree. From `step02_SESprediction/figurePlot/`, run the four Python scripts listed under Figure 2 plots. They write to `figurePlot/output/`. The archive subpaths are declared at the top of each script.

4. From `step03_SESgap/`, configure the SES measure, subgroup, threshold, and input paths in `step03a_GAM_SESgap.Rmd` and `step03b_GAM_baselineSES.Rmd`. These notebooks export results for one SES measure and subgroup per run. To regenerate Figure 3B, assemble the relevant GAM estimates into `output/3a_SESgap_GAM_results.csv` and `output/3b_baselineSES_GAM_results.csv` in the schema read by `step03c_plot_Fig3B.py`, then run `python step03c_plot_Fig3B.py`. The two consolidated CSVs are required inputs for the plot script.

5. For mediation, configure the input paths and subgroup settings in `step03d_mediation/`. Run the MATLAB extraction scripts before the Rmd models when regenerating the network-loading inputs. The existing notebooks use archived prediction, phenotype, and GAM result tables at the paths declared in their settings.

## Related repositories and resources

- [CuiLabCIBR/SingleFuncParcel_ABCD](https://github.com/CuiLabCIBR/SingleFuncParcel_ABCD) — Upstream ABCD participant selection, personalized NMF and MS-HBM networks, SES prediction, and S–A alignment workflows. See also the [ABCD PFN resource](https://nda.nih.gov/study.html?id=2484).

- [Collaborative Brain Decomposition](https://github.com/hmlicas/Collaborative_Brain_Decomposition) — NMF method and surface helpers referenced by the MATLAB scripts.

- [CBIG Kong2019 MSHBM](https://github.com/ThomasYeoLab/CBIG/tree/master/stable_projects/brain_parcellation/Kong2019_MSHBM) — Upstream multi-session hierarchical Bayesian model for individual functional network labels.

- [PennLINC/S-A_ArchetypalAxis](https://github.com/PennLINC/S-A_ArchetypalAxis) — Cortical sensorimotor–association rank maps used for vertex- and network-level alignment.

- [spin-test](https://github.com/spin-test/spin-test) — Spatial rotation method for cortical-map correspondence. The supplied scripts consume prepared rotations or spin-test summaries.

- [GIfTI MATLAB](https://github.com/gllmflndn/gifti) and [CIFTI MATLAB](https://github.com/Washington-University/cifti-matlab) — Surface-format I/O.

- [PANDA](https://www.nitrc.org/projects/panda/) — Toolbox referenced by legacy MATLAB paths.
