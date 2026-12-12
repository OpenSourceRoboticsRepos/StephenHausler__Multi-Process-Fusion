#!/bin/bash
# Downloads Nordland-Part-2020 (Zenodo 4016653, 985 MB; 1750 frame-aligned summer/winter images).
set -e
D=${1:-/data}; mkdir -p "$D"; cd "$D"
curl -L -o nordland-part-2020.zip https://zenodo.org/api/records/4016653/files/nordland-part-2020.zip/content
unzip -q nordland-part-2020.zip
S=$(dirname "$(find . -type d -name summer | head -1)"); [ "$S" != . ] && mv "$S"/summer "$S"/winter .
ls summer | wc -l; ls winter | wc -l
