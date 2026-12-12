#!/bin/bash
# OSRR demo: Multi-Process Fusion on Nordland-Part-2020 (summer reference, winter query).
# Usage: run_demo.sh [N_FRAMES (default 1750)] [vgg16|alexnet (default vgg16)]
set -e
N=${1:-1750}; NET=${2:-vgg16}
DATA=${MPF_DATA:-/data}; WORK=${MPF_WORK:-/work/$NET-$N}
if [ ! -d "$DATA/summer" ]; then bash /mpf/docker/fetch_nordland.sh "$DATA"; fi
EXT=.$(ls "$DATA/summer" | head -1 | sed 's/.*\.//')
if [ "$NET" = vgg16 ]; then RES="[224 224]"; LAYER=24; else RES="[227 227]"; LAYER=15; fi
export MPF_REF=$DATA/summer MPF_QUERY=$DATA/winter MPF_EXT=$EXT MPF_N=$N MPF_CNNRES="$RES" \
       MPF_LAYER=$LAYER MPF_CACHE=$WORK/cache MPF_OUT=$WORK
mkdir -p "$MPF_CACHE"
echo "[demo] Nordland summer->winter, $N frames per traverse, CNN=$NET (layer $LAYER, input $RES)"
octave-cli --no-gui -q /mpf/docker/prep_images.m
python /mpf/docker/extract_features.py "$MPF_CACHE" "$NET"
octave-cli --no-gui -q /mpf/docker/mpf_nordland.m
