#!/bin/sh
# Packs the committed KDE theme into one file with its install script:
#   tools/make-kde-archive.sh [winht-kde.tar.gz]
# On a Plasma desktop: tar xzf winht-kde.tar.gz && winht-kde/install.sh light
set -eu

out=${1:-winht-kde.tar.gz}
root=$(cd "$(dirname "$0")/.." && pwd)
git -C "$root" archive --format=tar --prefix=winht-kde/ HEAD:kde | gzip -9n >"$out"
echo "Made $out"
