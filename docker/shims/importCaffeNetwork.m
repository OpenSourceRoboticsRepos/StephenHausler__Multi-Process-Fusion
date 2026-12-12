function net = importCaffeNetwork(protofile, datafile)
% OSRR shim: the network is evaluated in PyTorch beforehand (docker/extract_features.py);
% the returned struct only tells activations.m where the cached activations are.
net = struct('cache', getenv('MPF_CACHE'), 'proto', protofile, 'data', datafile);
end
