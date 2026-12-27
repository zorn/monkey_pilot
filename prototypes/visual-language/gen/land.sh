#!/bin/sh
# land.sh <wireframe frames folder> <output folder> <fonts folder>
set -e
python3 land.py "$1" "$2"; cp ../shots/bananas-*.png "$2/shots/"; mkdir -p "$2/fonts"
cp "$3"/{Jersey20-400,B612-400,B612-700}.woff2 "$3/OFL-Jersey20.txt" "$2/fonts/"; tr -d '\r' < "$3/OFL-B612.txt" > "$2/fonts/OFL-B612.txt"
