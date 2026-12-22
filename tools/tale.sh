#!/bin/sh
# Puts the wine-shop game (tale/) at the front of dist/. No bundler: the files are served as they are.
set -e; cd "$(dirname "$0")/.."
for f in tale/js/*.js; do node --check "$f"; done
rm -rf dist/js dist/snd dist/fonts; cp -r tale/js tale/snd tale/fonts dist/; cp tale/index.html tale/style.css tale/manifest.json tale/icon.png dist/
du -ch dist/js dist/snd dist/fonts dist/index.html dist/style.css dist/icon.png | tail -1
