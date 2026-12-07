#!/bin/bash
# Applies the patches to a WebRTC checkout on a new branch "system-audio".
# Usage: ./apply.sh path/to/webrtc/src
set -euo pipefail

BASE=b8f77ebd4857fd0ac8879672869a573eaab480d9
SRC=${1:?usage: ./apply.sh path/to/webrtc/src}
PATCHES=$(cd "$(dirname "$0")/patches" && pwd)

cd "$SRC"
if ! git cat-file -e "$BASE^{commit}" 2>/dev/null; then
  git fetch origin "$BASE"
fi
git checkout -b system-audio "$BASE"
git am "$PATCHES"/*.patch
echo "Applied. Run 'gclient sync' if your checkout was on a different commit."
