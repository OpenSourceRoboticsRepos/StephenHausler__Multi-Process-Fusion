% OSRR: pass 1 of the Octave port. Reproduces the image pipeline of DatabaseLoad.m /
% Multi_Process_Fusion_Run.m (imread -> crop -> lanczos3 resize for CNN; rgb2gray -> resize for HOG)
% and writes the exact CNN and HOG input images, named by the MD5 of their pixels, so that
% docker/extract_features.py can compute the CNN activations / HOG vectors that the shims return.
pkg load image
addpath('/mpf/docker/shims'); addpath('/mpf');
cache = getenv('MPF_CACHE'); N = str2double(getenv('MPF_N'));
CNN_resolution = str2num(getenv('MPF_CNNRES')); HOG_resolution = [640 320];
Initial_crop = [0 0 0 0] + 1;
mkdir(fullfile(cache,'img_cnn')); mkdir(fullfile(cache,'img_hog'));
folders = {getenv('MPF_REF'), getenv('MPF_QUERY')};
for f = 1:2
  d = dir(fullfile(folders{f}, ['*' getenv('MPF_EXT')]));
  c = struct2cell(d); files = sort_nat(c(1,:));
  for i = 1:min(N, numel(files))
    Im = imread(fullfile(folders{f}, files{i}));
    sz = size(Im);
    Im = Im((Initial_crop(1):(sz(1)-Initial_crop(2))),Initial_crop(3):(sz(2)-Initial_crop(4)),:);
    Im1 = imresize(Im,[CNN_resolution(2) CNN_resolution(1)],'lanczos3');
    Im3 = imresize(rgb2gray(Im),[HOG_resolution(2) HOG_resolution(1)],'lanczos3');
    imwrite(Im1, fullfile(cache,'img_cnn',[hash('md5', char(Im1(:)')) '.png']));
    imwrite(Im3, fullfile(cache,'img_hog',[hash('md5', char(Im3(:)')) '.png']));
  end
  printf('[prep] %s: %d images\n', folders{f}, min(N, numel(files)));
end
