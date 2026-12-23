set -eu -o pipefail
base=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
archive=Godot_v4.5.1-stable_linux.x86_64.zip
curl -fsSL --retry 3 "$base/$archive" -o "$archive"
curl -fsSL --retry 3 "$base/SHA512-SUMS.txt" | grep -F "$archive" | sha512sum -c -
unzip -q "$archive"
export PLOTIK_SHOTS="$RUNNER_TEMP/captures"
mkdir -p "$PLOTIK_SHOTS"
export LIBGL_ALWAYS_SOFTWARE=1
timeout 330 xvfb-run -a ./Godot_v4.5.1-stable_linux.x86_64 --path game --audio-driver Dummy -- --capture 2>&1 | tee capture.log
grep GAME_OK capture.log
if grep -E "ERROR:|SCRIPT ERROR" capture.log; then exit 1; fi
if git ls-remote --exit-code origin refs/heads/screenshots; then
 git fetch origin screenshots
 git checkout -b screenshots FETCH_HEAD
else
 git checkout --orphan screenshots
 git rm -rf --cached .
fi
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
mkdir -p screens
cp "$PLOTIK_SHOTS"/*.jpg screens/
git add screens/*.jpg
git diff --cached --quiet && exit 0
git commit -m "Capture native Godot game at $GITHUB_SHA"
git push origin HEAD:refs/heads/screenshots
