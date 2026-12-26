#!/bin/bash
set -euo pipefail
# Invoke from the source tree after make check. Never use local signing credentials.
tools="$(cd "$(dirname "$0")" && pwd)"
arch="$1"
case "$arch" in
  arm64|x86_64) ;;
  *) exit 2 ;;
esac
version="$(plutil -extract CFBundleShortVersionString raw Info.plist)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$(uname -m)" == "$arch" ]]
out="$PWD/dist"
mkdir -p "$out"
tmp="$(mktemp -d "$PWD/.build/package.XXXXXXXX")"
app=CtrlRueditas.app
bin="$app/Contents/MacOS/CtrlRueditas"
cp -R ".build/$app" "$tmp/"
cd "$tmp"
[[ "$(lipo -archs "$bin")" == "$arch" ]]
codesign --remove-signature "$app"
xcrun strip -S "$bin"
codesign --sign - "$app"
codesign --verify --strict "$app"
zipfile="CtrlRueditas-$version-macOS-$arch.zip"
zip -XrqD "$zipfile" "$app"
python3 "$tools/check_package.py" "$zipfile" "$version"
unzip -q "$zipfile" -d unpacked
codesign --verify --strict "unpacked/$app"
shasum -a 256 "$zipfile"
mv "$zipfile" "$out/"
