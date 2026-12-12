---
venue: RAL
year: 2019
repo: StephenHausler__Multi-Process-Fusion
url: https://github.com/StephenHausler/Multi-Process-Fusion
commit: cf7df94
paper: "Multi-Process Fusion: Visual Place Recognition Using Multiple Image Processing Methods"
languages: MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/fetch_nordland.sh, docker/prep_images.m, docker/extract_features.py, docker/mpf_nordland.m, docker/shims/*.m
base_image: pytorch/pytorch:2.5.1-cuda12.4-cudnn9-runtime
gpu_required: optional
data: "downloaded Nordland-Part-2020 (Zenodo 4016653, 985 MB, 1750 aligned summer/winter frames)"
demo: "upstream MATLAB pipeline (DatabaseLoad + Multi_Process_Fusion_Run, unmodified) in GNU Octave with toolbox shims; CNN features from torchvision VGG-16 on the GPU; Nordland summer->winter PR curve"
run_command: "docker build -t osrr/stephenhausler__multi-process-fusion:demo . && docker run --rm --gpus all -v <data>:/data -v <work>:/work osrr/stephenhausler__multi-process-fusion:demo 1750 vgg16"
result: partial
result_detail: "Nordland summer->winter, 1750 frames: recall at 100% precision 0.396 with VGG-16 ImageNet relu4_3 (0.143 with AlexNet relu5), vs the paper's 0.92 with HybridNet on 4150 frames; max F1 0.77; the pipeline runs end to end, but HybridNet / Places365 weights were unavailable"
fixes: "MATLAB toolboxes replaced by Octave shims (activations/importCaffeNetwork -> PyTorch activations looked up by image MD5; extractHOGFeatures -> scikit-image HOG; imresize lanczos3 -> port of MATLAB's antialiased kernel; gpuArray/gather -> identity); PlotOption=0 for headless; TORCH_HOME=/opt/torch so non-root runs find baked weights"
image_size: 8.5 GB
build_minutes: 8
work_minutes: 80
date: "2026-12-12"
---

## Summary

The earlier run (2026-12-06) logged this repo as `skipped_nn` (MATLAB Neural Network toolbox CNN features); this rerun
on the training machine ports the pipeline instead. The upstream MATLAB files run **unmodified** in GNU Octave 6.4.
The licensed toolbox functions are shadowed by small shims, and the CNN is evaluated in PyTorch on the GPU. On a
public Nordland summer->winter subset (1750 frames per traverse), Multi-Process Fusion reaches **39.6% recall at
100% precision** with VGG-16 (ImageNet) features. The paper reports 92% with HybridNet on 4150 frames. The method
runs end to end and gives a sensible PR curve, but it does not reach the paper's number with substitute CNN
weights on a different subset, so the result is `partial`. No training is involved: the method only does
inference with a pretrained CNN.

## Repository

HEAD cf7df94 (upstream unchanged). `Multi_Process_Fusion.m` (per-dataset settings), `DatabaseLoad.m` (reference
templates), `Multi_Process_Fusion_Run.m` (query loop, observations, PR thresholds), `CNN_Create_Template*.m` (CNN
pyramid max-pooling and max-activation positions via `activations`), `findWorstID.m`, `viterbi_Smart_Dynamic_Features.m`,
`patchNormalizeHMM.m`, `sort_nat.m`, and the GPS ground-truth `.mat` files. No images and no network weights are
included. HybridNet is available only on request from its author. The README's alternative is VGG-16 Places365
(Caffe) with `actLayer = 24`.

## Steps

1. Read the code and the paper (arXiv 1903.03305). Toolbox calls used: `importCaffeNetwork`, `activations` (Deep
   Learning), `extractHOGFeatures` (Computer Vision), `imresize(...,'lanczos3')`, `rgb2gray` (Image Processing),
   `pdist2` (Statistics), `gpuArray`/`gather` (Parallel). Everything else is plain MATLAB.
2. Port design: keep every upstream `.m` file unmodified and put shims first on the Octave path (`docker/shims/`):
   - `activations`: returns the H x W x C activation map precomputed in PyTorch for exactly the image Octave passes
     in, keyed by the MD5 of its uint8 pixels. A first Octave pass (`docker/prep_images.m`) repeats the upstream
     read/crop/resize code and writes those exact images, and `docker/extract_features.py` computes the
     activations and HOG features. The upstream `CNN_Create_Template` (5-region max pooling) and
     `CNN_Create_Template_Dist` (argmax positions) then run in Octave on the real activation maps.
   - `extractHOGFeatures`: scikit-image HOG (9 unsigned bins, 32x32 cells, 2x2 blocks, L2-Hys). The vector length
     is 6156, the same as MATLAB's for a 640x320 image.
   - `imresize`: an Octave port of MATLAB's antialiased Lanczos-3 `contributions()`. Octave's image package has no
     lanczos3.
   - `gpuArray`/`gather`: identity. `pdist2 cosine` and `rgb2gray` come from octave-statistics and octave-image.
3. CNN: the HybridNet and VGG-16 Places365 weights were not available (places2.csail.mit.edu refused connections,
   no Hugging Face mirror). The substitute is torchvision **VGG-16 ImageNet up to relu4_3**, which is the README's
   "actLayer 24" layer of an imported VGG-16, at 224x224. As a second run, **AlexNet ImageNet relu5** stands in for
   HybridNet's architecture (AlexNet-style, actLayer 15 = conv5 ReLU, 227x227).
4. Data: Nordland-Part-2020 from Zenodo (QUT, 1750 frame-aligned summer and winter PNGs, 640x360). The settings are
   the upstream Nordland block (`NordlandGT = 1`, so a match counts if it is within ±10 frames; Rwindow 10;
   sequence length 5-20; Qt 0.1; 59 thresholds). The only change is `PlotOption = 0` (headless).
5. Smoke test with 100 frames: the upstream `Multi_Process_Fusion_Run.m` crashed at the end (`'falsePositive'
   undefined`) because no false positive occurred. MATLAB would fail the same way; the full runs do have false
   positives. The torchvision weights were re-downloaded when running as non-root, so the image now sets
   `TORCH_HOME=/opt/torch`.
6. Full runs, 1750 x 1750, VGG-16 and AlexNet in parallel. The Octave query loop takes 5.9 s per query (VGG-16) and
   3.2 s per query (AlexNet), dominated by the upstream scalar CNN-D loop. Wall time was about 3 h (VGG-16) and
   1.5 h (AlexNet). The GPU feature extraction takes under a minute. 134 images hashed to an existing MD5 (identical
   frames), which the lookup handles.

## Result

```
[features] vgg16: 3366 CNN activation maps, shape (28, 28, 512) (H,W,C)
[features] HOG: 3366 vectors of length 6156
[mpf] reference traverse: 1750 templates (180 s)
[mpf] worstID counts (none, CNN, CNN-D, HOG, SAD removed): [890 117 316 48 379]
[mpf] average query time 5.904 s, total 10332 s
[mpf]   0.3000 1.0000 0.3081
[mpf]   0.4200 0.9975 0.4554
[mpf]   0.6000 0.9850 0.5755
[mpf]   0.9000 0.7695 0.7315
[mpf]   5.0000 0.6254 1.0000
[mpf] recall at 100% precision = 0.396 (paper, Nordland summer->winter, HybridNet: 0.92)
[mpf] max F1 = 0.770
[demo] RESULT: PASS
```

| CNN substitute (Nordland-Part-2020, 1750 frames) | recall @ 100% precision | max F1 | precision at full recall |
|---|---|---|---|
| VGG-16 ImageNet relu4_3 (README actLayer 24) | 0.396 | 0.770 | 0.625 |
| AlexNet ImageNet relu5 (HybridNet architecture) | 0.143 | 0.694 | 0.531 |
| Paper: HybridNet conv5, 4150 frames | 0.92 | - | - |

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/StephenHausler__Multi-Process-Fusion.git
cd StephenHausler__Multi-Process-Fusion
docker build -t osrr/stephenhausler__multi-process-fusion:demo .
# data: <data>/summer and <data>/winter from https://zenodo.org/records/4016653 (or leave /data empty
# and docker/fetch_nordland.sh downloads it); <work> receives the feature cache (~6 GB) and MPF_Nordland.mat
docker run --rm --gpus all -v <data>:/data -v <work>:/work osrr/stephenhausler__multi-process-fusion:demo 1750 vgg16
docker run --rm --gpus all -v <data>:/data -v <work>:/work osrr/stephenhausler__multi-process-fusion:demo 1750 alexnet
```
A short run (for example `300 vgg16`) takes a few minutes. Very short runs can hit the upstream `falsePositive`
crash when no false positive occurs.

## Limitations / notes

- The main gap is the CNN: HybridNet (needs the author's permission) and VGG-16 Places365 (server down) were
  unavailable, so ImageNet weights stand in. The CNN is the strongest single method in the paper, and AlexNet
  versus VGG-16 already changes recall at 100% precision from 0.14 to 0.40.
- The dataset differs from the paper's: Nordland-Part-2020 (1750 frames from the Delta Descriptors paper) instead
  of the authors' 4150-frame extraction of the first 1 h 40 min at 1 FPS. Frame spacing and content differ, and the
  ±10-frame tolerance is applied to this subset.
- HOG comes from scikit-image, not MATLAB's `extractHOGFeatures`: the same cell, block and bin layout, but
  interpolation details differ. The Lanczos-3 resize is a reimplementation of MATLAB's algorithm and was not
  bit-checked against MATLAB.
- The CNN step uses the GPU, but it also runs on the CPU (PyTorch falls back to it). The HMM and fusion code runs on
  the CPU in Octave and dominates the run time.
- Only Nordland was run. St Lucia (QUT wiki link dead), Oxford RobotCar (needs registration) and Campus were not
  attempted.
