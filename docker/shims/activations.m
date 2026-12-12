function act = activations(net, Im, layer, varargin)
% OSRR shim for MATLAB activations(net,Im,layer,'OutputAs','channels'): returns the H x W x C
% activation map that docker/extract_features.py computed in PyTorch for exactly this image
% (identified by the MD5 of its uint8 pixels; written there by docker/prep_images.m).
key = hash('md5', char(Im(:)'));
f = fullfile(net.cache, 'act', [key '.f32']);
fid = fopen(f, 'r');
if fid < 0, error('activations shim: no cached activations for %s', key); end
dims = fread(fid, 3, 'int32')';
act = reshape(fread(fid, prod(dims), 'single=>single'), dims);
fclose(fid);
end
