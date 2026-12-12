% OSRR: pass 3. The "Nordland == 1" block of upstream Multi_Process_Fusion.m with only the paths,
% frame counts, CNN choice and plotting changed; calls the unmodified upstream DatabaseLoad.m and
% Multi_Process_Fusion_Run.m (toolbox calls served by docker/shims/).
pkg load image
pkg load statistics
addpath('/mpf'); addpath('/mpf/docker/shims');   % shims shadow image-pkg imresize
global PlotOption
PlotOption = 0;           % headless (upstream: 1)

NordlandGT = 1;
Ref_folder = getenv('MPF_REF');   Ref_file_type = getenv('MPF_EXT');
Query_folder = getenv('MPF_QUERY'); Query_file_type = getenv('MPF_EXT');
Imstart_R = 0; Imstart_Q = 0;
finalImage_R = str2double(getenv('MPF_N')); finalImage_Q = finalImage_R;
Frame_skip = 1;
GT_file = load('/mpf/Nordland_GPSMatrix.mat');   % unused with NordlandGT = 1 (+-10 frames)
net = importCaffeNetwork('deploy.prototxt', 'model.caffemodel');

thresh = [0.0001 0.001 0.005 0.01 0.02 0.04 0.06 0.08 0.1 0.12 0.14 0.16...
    0.18 0.2 0.22 0.24 0.26 0.28 0.3 0.32 0.34 0.36 0.38 0.4 0.42 0.44...
    0.46 0.48 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.1 1.2...
    1.3 1.4 1.5 1.6 1.7 1.8 1.9 2 2.5 3 3.5 4 4.5 5 6 8 10 100];
maxSeqLength = 20; minSeqLength = 5; obsThresh = 0.5; epsilon = 0.001;
minVelocity = 0; maxVelocity = 5; Qt = 0.1; plotThresh = 0.4; Rwindow = 10;
Normalise = 1; qROC_Smooth = 0;
algSettings = struct('thresh',thresh,'maxSeqLength',maxSeqLength,'minSeqLength',...
    minSeqLength,'obsThresh',obsThresh,'minVelocity',minVelocity,'maxVelocity',...
    maxVelocity,'Qt',Qt,'Rwindow',Rwindow,'qROC_Smooth',qROC_Smooth,...
    'epsilon',epsilon,'plotThresh',plotThresh);
Initial_crop = [0 0 0 0] + 1;
SAD_resolution = [64 32]; SAD_patchSize = 8;
HOG_resolution = [640 320]; HOG_cellSize = [32 32];
CNN_resolution = str2num(getenv('MPF_CNNRES'));
actLayer = str2double(getenv('MPF_LAYER'));

t0 = time();
[Template_array1,Template_array2,Template_array3,Template_array4,...
    totalImagesR,Template_count,Template_plot] = ...
    DatabaseLoad(NordlandGT,Ref_folder,Ref_file_type,Imstart_R,...
    Frame_skip,net,actLayer,SAD_resolution,SAD_patchSize,HOG_resolution,...
    HOG_cellSize,CNN_resolution,Initial_crop,Normalise,finalImage_R);
printf('[mpf] reference traverse: %d templates (%.0f s)\n', totalImagesR, time()-t0);

[precision,recall,truePositive,falsePositive,worstIDCounter,AverageComputeTime,TotalComputeTime] = Multi_Process_Fusion_Run(...
    NordlandGT,Ref_folder,Ref_file_type,Query_folder,Query_file_type,...
    Imstart_Q,Imstart_R,Frame_skip,net,actLayer,SAD_resolution,SAD_patchSize,...
    HOG_resolution,HOG_cellSize,CNN_resolution,Initial_crop,Normalise,Template_array1,...
    Template_array2,Template_array3,Template_array4,GT_file,algSettings,...
    finalImage_Q,totalImagesR,Template_count,Template_plot);

save('-mat7-binary', fullfile(getenv('MPF_OUT'), 'MPF_Nordland.mat'), 'precision','recall','truePositive',...
    'falsePositive','worstIDCounter','AverageComputeTime','TotalComputeTime');
printf('[mpf] worstID counts (none, CNN, CNN-D, HOG, SAD removed): %s\n', mat2str(worstIDCounter));
printf('[mpf] average query time %.3f s, total %.0f s\n', AverageComputeTime, TotalComputeTime);
printf('[mpf] thresh precision recall\n');
for k = 1:numel(thresh), printf('[mpf] %8.4f %.4f %.4f\n', thresh(k), precision(k), recall(k)); end
p1 = precision >= 1 - 1e-12;
r100 = 0; if any(p1), r100 = max(recall(p1)); end
[rs, o] = sort([0 recall 1]); ps = [1 precision precision(end)](o); ps(isnan(ps)) = 1;
printf('[mpf] recall at 100%% precision = %.3f (paper, Nordland summer->winter, HybridNet: 0.92)\n', r100);
printf('[mpf] max F1 = %.3f\n', max(2*precision.*recall./(precision+recall)));
if r100 > 0, printf('[demo] RESULT: PASS\n'); else printf('[demo] RESULT: FAIL\n'); end
