# Multi-Process Fusion (RAL 2019) -- OSRR replication image.
#
# The upstream code is MATLAB (Neural Network, Image Processing and Computer Vision toolboxes, GPU).
# This image runs the UNMODIFIED upstream MATLAB files (DatabaseLoad.m, Multi_Process_Fusion_Run.m,
# viterbi_Smart_Dynamic_Features.m, findWorstID.m, patchNormalizeHMM.m, sort_nat.m) in GNU Octave,
# with the licensed toolbox calls replaced by shims in docker/shims/:
#   importCaffeNetwork/activations -> CNN activations precomputed in PyTorch (torchvision VGG-16
#                                     ImageNet, relu4_3 = the README's "actLayer 24 for VGG-16"),
#                                     looked up by the MD5 of the exact image Octave passes in
#   extractHOGFeatures             -> scikit-image HOG (9 bins, 32x32 cells, 2x2 blocks, L2-Hys)
#   imresize(...,'lanczos3')       -> Octave port of MATLAB's antialiased Lanczos-3 resize
#   gpuArray/gather                -> identity
#
# Build:  docker build -t osrr/stephenhausler__multi-process-fusion:demo .
# Run (Nordland-Part-2020 summer->winter, data in <data>/summer, <data>/winter):
#   docker run --rm --gpus all -v <data>:/data -v <work>:/work \
#       osrr/stephenhausler__multi-process-fusion:demo [N_FRAMES] [NET]
#   N_FRAMES default 1750 (all), NET = vgg16 (default) or alexnet.
#   Without <data>, docker/fetch_nordland.sh downloads the 985 MB Zenodo zip into /data.
FROM pytorch/pytorch:2.5.1-cuda12.4-cudnn9-runtime

ENV DEBIAN_FRONTEND=noninteractive TORCH_HOME=/opt/torch
RUN apt-get update && apt-get install -y --no-install-recommends \
        octave octave-image octave-statistics curl unzip ca-certificates \
    && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir scikit-image==0.24.0 scipy
# pretrained weights baked into the image
RUN python -c "import torchvision as tv; tv.models.vgg16(weights='IMAGENET1K_V1'); tv.models.alexnet(weights='IMAGENET1K_V1')"
RUN chmod -R a+rX /opt/torch

COPY . /mpf
WORKDIR /mpf
ENTRYPOINT ["bash", "/mpf/docker/run_demo.sh"]
