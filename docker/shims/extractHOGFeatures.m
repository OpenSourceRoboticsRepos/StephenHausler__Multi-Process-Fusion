function feat = extractHOGFeatures(Im, varargin)
% OSRR shim for MATLAB extractHOGFeatures(Im,'CellSize',[32 32]): returns the scikit-image HOG
% vector (9 unsigned bins, 2x2-cell blocks, 1-cell stride, L2-Hys) computed by
% docker/extract_features.py for exactly this image (MD5 of its uint8 pixels).
key = hash('md5', char(Im(:)'));
fid = fopen(fullfile(getenv('MPF_CACHE'), 'hog', [key '.f32']), 'r');
if fid < 0, error('extractHOGFeatures shim: no cached HOG for %s', key); end
n = fread(fid, 1, 'int32');
feat = fread(fid, n, 'single=>single')';
fclose(fid);
end
