#!/bin/bash
# Build the public manifest from the exact game ZIPs that will be uploaded.
set -euo pipefail
version=$(cat tools/alpha-version)
[[ "$version" =~ ^0\.[0-9]+\.[0-9]+-alpha\.[0-9]+$ ]]
tag="v$version"
mkdir -p dist
cp apple/PLOTIK-*.zip dist/
if [ -e win/PLOTIK-Game-Windows-x64.zip ]; then
 cp win/PLOTIK-Game-Windows-x64.zip dist/
 cp runtime/PLOTIK-Launcher-Windows-x64.exe runtime/PLOTIK-Dedicated-Server dist/
else
 echo 'Missing Windows build'
 exit 1
fi
python3 tools/manifest.py "$version"
for platform in macOS-ARM64 macOS-Intel Windows-x64; do
 unzip -tq "dist/PLOTIK-Game-$platform.zip"
done
python3 - <<'CHECK'
import json,zipfile
from pathlib import Path
for platform,p in json.load(open("dist/manifest.json"))["platforms"].items():
    assert p["exe"] in p["files"]
    assert all(not name.startswith(("/",".")) and ".." not in name and ":" not in name and "\\" not in name for name in p["files"])
    if platform!="macOS-Intel":
        assert any("data/" in name for name in p["files"])
        assert any(name.endswith("Plotik.dll") for name in p["files"])
        assert any(name.endswith(("PlotikRules.exe","PlotikRules")) for name in p["files"])
    print(platform, p["exe"], p["size"], "bytes",len(p["files"]), "files")
CHECK
test "$(jq '.platforms|length' dist/manifest.json)" = 3
(cd dist; sha256sum -c SHA256SUMS.txt)
if gh release view "$tag" > /dev/null 2>&1; then
 test "$(gh release view "$tag" --json isPrerelease --jq .isPrerelease)" = true
 mkdir original
 gh release download "$tag" -D original
 for f in original/PLOTIK-*; do cmp "$f" "dist/$(basename "$f")"; done
 gh release upload "$tag" dist/PLOTIK-*-macOS-* 
 gh release upload "$tag" dist/manifest.json dist/SHA256SUMS.txt --clobber
 gh release edit "$tag" --title "ПЛОТИК / PLOTIK $version · Windows + Mac" --notes-file docs/desktop.md
else
 gh release create "$tag" dist/* --target "$GITHUB_SHA" --prerelease --title "ПЛОТИК / PLOTIK $version · Windows + Mac" --notes-file docs/desktop.md
fi
gh release view "$tag" --json url,isPrerelease,assets --jq '[.url,.isPrerelease,(.assets[] | [.name,.size])]'
