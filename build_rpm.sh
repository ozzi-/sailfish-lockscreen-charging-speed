#!/bin/sh
# Build an install/uninstall-friendly RPM from the Patchmanager patch folder.
#
# Usage:
#   TARGET=SailfishOS-5.2.0.18-aarch64.default ./build_rpm.sh
# (default TARGET is aarch64; override for your device / SDK target.)
#
# Resulting RPM is produced by the SDK build engine; install it like a normal
# package (Storeman / pkcon). It only installs the patch folder and requires
# patchmanager. Apply/unapply it from Settings -> Patchmanager.
set -e

name=charging-speed
ver=1.0.0
target="${TARGET:-SailfishOS-5.2.0.18-aarch64.default}"

here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/$name-$ver"
cp "$here/patch/patch.json" "$here/patch/unified_diff.patch" "$here/patch/main.qml" "$tmp/$name-$ver/"
tar -C "$tmp" -czf "$tmp/$name-$ver.tar.gz" "$name-$ver"

# sfdk/mb2 looks for Source0 under the mb2 SOURCES dir
mkdir -p ~/.config/sfdk/"$target"/SOURCES
cp "$tmp/$name-$ver.tar.gz" ~/.config/sfdk/"$target"/SOURCES/

sfdk -t "$target" build "$here/rpm/charging-speed.spec"
echo "Done. RPM built by the SDK for target '$target'."
