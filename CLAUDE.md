# CLAUDE.md

## What this is

MATLAB code for "Multi-Process Fusion: Visual Place Recognition Using Multiple Image Processing
Methods" (Hausler, Jacobson, Milford, RA-L 2019). Each query image is compared to a reference
traverse with four image processing methods (CNN pyramid-pooled conv features, CNN-D = positions of
the maximum activation per feature map, HOG, patch-normalised SAD). Their difference vectors become
HMM observations; `findWorstID.m` drops the least spatially consistent method per frame and
`viterbi_Smart_Dynamic_Features.m` runs a Viterbi sequence search with a quality-based dynamic
sequence length. Precision/recall comes from thresholding the sequence quality score.

## Files

- `Multi_Process_Fusion.m`: script with per-dataset settings (St Lucia, Oxford RobotCar, Nordland, Campus).
- `DatabaseLoad.m`: builds reference templates. `Multi_Process_Fusion_Run.m`: query loop, observations, PR.
- `CNN_Create_Template*.m`: CNN features from `activations(net, Im, actLayer)` (MATLAB Deep Learning Toolbox).
- `*_GPSMatrix*.mat`: ground-truth match matrices (images not included).

Upstream requirements: MATLAB 2017+, Neural Network + Image Processing (+ Computer Vision for
`extractHOGFeatures`) toolboxes, a GPU, a Caffe model (HybridNet on request from its author, or VGG-16 Places365).

## Docker (OSRR replication, GNU Octave + PyTorch)

`Dockerfile` (FROM pytorch/pytorch:2.5.1-cuda12.4-cudnn9-runtime + Octave 6.4, octave-image,
octave-statistics, scikit-image). The upstream `.m` files run unmodified in Octave; licensed
toolbox functions are shadowed by `docker/shims/`:

- `importCaffeNetwork`, `activations`: CNN activations are precomputed by `docker/extract_features.py`
  (torchvision VGG-16 ImageNet relu4_3 = README "actLayer 24", or AlexNet relu5 as HybridNet stand-in)
  and looked up by the MD5 of the exact uint8 image Octave passes in.
- `extractHOGFeatures`: scikit-image HOG (9 bins, 32x32 cells, 2x2 blocks, L2-Hys), same MD5 lookup.
- `imresize`: Octave port of MATLAB's antialiased Lanczos-3. `gpuArray`/`gather`: identity.

Pipeline (`docker/run_demo.sh [N] [vgg16|alexnet]`): `prep_images.m` (writes CNN/HOG input images)
-> `extract_features.py` (GPU) -> `mpf_nordland.m` (Nordland block of Multi_Process_Fusion.m, headless).
Data: Nordland-Part-2020 (Zenodo 4016653, 985 MB, 1750 aligned summer/winter frames), fetched by
`docker/fetch_nordland.sh` when `/data/summer` is missing.

```
docker build -t osrr/stephenhausler__multi-process-fusion:demo .
docker run --rm --gpus all -v <data>:/data -v <work>:/work osrr/stephenhausler__multi-process-fusion:demo 1750 vgg16
```
Ends with recall at 100% precision and `[demo] RESULT: PASS`. A CPU-only path works too (the
PyTorch step falls back to CPU); the Octave query loop dominates the run time.
