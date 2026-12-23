set -eu -o pipefail
base=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
curl --retry 3 -fsSL "$base/SHA512-SUMS.txt" > sums
for name in Godot_v4.5.1-stable_linux.x86_64.zip Godot_v4.5.1-stable_export_templates.tpz; do
 curl -fsSL --retry 3 "$base/$name" -o "$name"
 grep -F "$name" sums | sha512sum -c -
 unzip -oq "$name"
done
mkdir -p "$HOME/.local/share/godot/export_templates"
mv templates "$HOME/.local/share/godot/export_templates/4.5.1.stable"
godot="$PWD/Godot_v4.5.1-stable_linux.x86_64"
mkdir -p dist build
for proj in game launcher; do
 "$godot" --headless --path "$proj" --import
done
export_game(){
 "$godot" --headless --path "$1" --export-release "$2" "$PWD/$3" > export.log 2>&1 || { tail -100 export.log; exit 1; }
 if grep 'SCRIPT ERROR' export.log; then exit 1; fi
 test -e "$3"
}
export_game game "Windows Desktop" build/PlotikRules.exe
export_game launcher "Windows Desktop" dist/PLOTIK-Launcher-Windows-x64.exe
export_game game Linux build/PlotikRules
export_game game Linux dist/PLOTIK-Dedicated-Server
cp build/PlotikRules.exe dist/PlotikRules.exe
export_game game macOS "build/PLOTIK.app"
export_game launcher macOS "build/PLOTIK Launcher.app"
file build/*.app/Contents/MacOS/* dist/*
(cd build; zip -qr ../dist/AppleTemplates.zip *.app)
timeout 25 dist/PLOTIK-Dedicated-Server --headless -- --server --smoke | tee dedicated.log
grep -q PLOTIK_READY dedicated.log
