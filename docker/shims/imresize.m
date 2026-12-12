function out = imresize(in, sz, method)
% OSRR shim: Octave port of MATLAB imresize(I,[rows cols],'lanczos3') with antialiasing
% (contributions() as in MATLAB's imresize.m; dimensions resized in order of increasing
% scale; uint8 rounded/saturated after each pass, as MATLAB's imresizemex does).
if nargin < 3, method = 'lanczos3'; end
if ~strcmpi(method, 'lanczos3'), error('imresize shim: only lanczos3 implemented'); end
cls = class(in);
insz = [size(in,1) size(in,2)];
scale = sz ./ insz;
[~, order] = sort(scale);
out = in;
for d = order
  M = weightmat(insz(d), sz(d), scale(d));
  x = double(out);
  if d == 1
    s = size(x); x = reshape(x, s(1), []);
    y = M * x; y = reshape(y, [sz(1) s(2:end)]);
  else
    x = permute(x, [2 1 3]); s = size(x); x = reshape(x, s(1), []);
    y = M * x; y = reshape(y, [sz(2) s(2:end)]); y = permute(y, [2 1 3]);
  end
  if strcmp(cls, 'uint8'), out = uint8(y); else out = cast(y, cls); end
end
end

function M = weightmat(in_len, out_len, scale)
kw = 6;
if scale < 1
  h = @(x) scale * lanczos3(scale * x); kw = kw / scale;
else
  h = @lanczos3;
end
x = (1:out_len)';
u = x/scale + 0.5*(1 - 1/scale);
left = floor(u - kw/2);
P = ceil(kw) + 2;
ind = bsxfun(@plus, left, 0:P-1);
w = h(bsxfun(@minus, u, ind));
w = bsxfun(@rdivide, w, sum(w, 2));
aux = [1:in_len, in_len:-1:1];
ind = aux(mod(ind-1, numel(aux)) + 1);
rows = repmat(x, 1, P);
M = sparse(rows(:), ind(:), w(:), out_len, in_len);
end

function f = lanczos3(x)
f = (sin(pi*x) .* sin(pi*x/3) + eps) ./ ((pi^2 * x.^2 / 3) + eps);
f = f .* (abs(x) < 3);
end
