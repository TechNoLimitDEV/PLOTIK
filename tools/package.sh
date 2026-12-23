set -eu -o pipefail
base=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
curl --retry 3 -fsSL "$base/SHA512-SUMS.txt" > sums
for name in Godot_v4.5.1-stable_macos.universal.zip Godot_v4.5.1-stable_export_templates.tpz; do
 curl -fsSL --retry 3 "$base/$name" -o "$name"
 grep -F "$name" sums | shasum -a 512 -c -
 unzip -oq "$name"
done
mkdir -p "$HOME/Library/Application Support/Godot/export_templates"
mv templates "$HOME/Library/Application Support/Godot/export_templates/4.5.1.stable"
godot="$PWD/Godot.app/Contents/MacOS/Godot"
mkdir -p dist build
for proj in game launcher; do
 "$godot" --headless --path "$proj" --import
done
export_game(){
 "$godot" --headless --path "$1" --export-release "$2" "$PWD/$3" > export.log 2>&1 || { tail -100 export.log; exit 1; }
 if grep 'SCRIPT ERROR' export.log; then exit 1; fi
 test -e "$3"
}
export_game game "Windows Desktop" build/PLOTIK.exe
export_game launcher "Windows Desktop" dist/PLOTIK-Launcher-Windows-x64.exe
export_game game Linux dist/PLOTIK-Dedicated-Server
zip -j -q dist/PLOTIK-Game-Windows-x64.zip build/PLOTIK.exe
for proj in game launcher; do
 title=PLOTIK
 if [ "$proj" = launcher ]; then title='PLOTIK Launcher'; fi
 export_game "$proj" macOS "build/$title.app"
 for arch in x86_64 arm64; do
  tag=Intel
  if [ "$arch" = arm64 ]; then tag=ARM64; fi
  dir="build/$proj-$arch"
  mkdir -p "$dir"
  app="$dir/$title.app"
  ditto "build/$title.app" "$app"
  exe=$(find "$app/Contents/MacOS" -type f | head -1)
  lipo "$exe" -thin "$arch" -output "$exe.thin"
  mv "$exe.thin" "$exe"
  chmod +x "$exe"
  codesign --force --deep --sign - "$app"
  codesign --verify --deep --strict "$app"
  if [ "$proj" = launcher ]; then
   hdiutil create -quiet -volname "PLOTIK Launcher" -srcfolder "$dir" -format UDZO "dist/PLOTIK-Launcher-macOS-$tag.dmg"
  else
   (cd "$dir"; zip -qr "../../dist/PLOTIK-Game-macOS-$tag.zip" "$title.app")
  fi
 done
done
file dist/*
python3 tools/manifest.py "$1"
ls -lh dist
