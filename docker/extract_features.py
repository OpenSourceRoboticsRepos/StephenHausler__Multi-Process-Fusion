"""OSRR: pass 2. CNN activations (PyTorch, GPU) and HOG (scikit-image) for the images written by
prep_images.m. Output: <cache>/act/<md5>.f32 and <cache>/hog/<md5>.f32, read by docker/shims/."""
import os, sys, glob
import numpy as np, torch, torchvision as tv
from PIL import Image
from skimage.feature import hog

cache, netname = sys.argv[1], sys.argv[2]
dev = 'cuda' if torch.cuda.is_available() else 'cpu'
if netname == 'vgg16':     # README: actLayer 24 of the imported VGG-16 = relu4_3
    trunk = tv.models.vgg16(weights='IMAGENET1K_V1').features[:23]
else:                      # AlexNet-architecture stand-in for HybridNet, actLayer 15 = relu5
    trunk = tv.models.alexnet(weights='IMAGENET1K_V1').features[:12]
trunk = trunk.eval().to(dev)
mean = torch.tensor([0.485, 0.456, 0.406], device=dev).view(1, 3, 1, 1)
std = torch.tensor([0.229, 0.224, 0.225], device=dev).view(1, 3, 1, 1)
os.makedirs(f'{cache}/act', exist_ok=True); os.makedirs(f'{cache}/hog', exist_ok=True)

files = sorted(glob.glob(f'{cache}/img_cnn/*.png'))
with torch.no_grad():
    for k in range(0, len(files), 32):
        batch = files[k:k + 32]
        x = np.stack([np.asarray(Image.open(f).convert('RGB')) for f in batch])
        x = torch.from_numpy(x).to(dev).permute(0, 3, 1, 2).float() / 255.0
        a = trunk((x - mean) / std).permute(0, 2, 3, 1).cpu().numpy()  # N,H,W,C
        for f, ai in zip(batch, a):
            key = os.path.basename(f)[:-4]
            with open(f'{cache}/act/{key}.f32', 'wb') as fh:
                np.array(ai.shape, np.int32).tofile(fh)
                ai.transpose(2, 1, 0).astype(np.float32).tofile(fh)   # column-major H x W x C
print(f'[features] {netname}: {len(files)} CNN activation maps, shape {a.shape[1:]} (H,W,C)')

files = sorted(glob.glob(f'{cache}/img_hog/*.png'))
for f in files:
    im = np.asarray(Image.open(f))
    v = hog(im, orientations=9, pixels_per_cell=(32, 32), cells_per_block=(2, 2),
            block_norm='L2-Hys', feature_vector=True).astype(np.float32)
    with open(f'{cache}/hog/{os.path.basename(f)[:-4]}.f32', 'wb') as fh:
        np.array([v.size], np.int32).tofile(fh); v.tofile(fh)
print(f'[features] HOG: {len(files)} vectors of length {v.size}')
