set -eu
export PLOTIK_RULES="$PWD/Godot_v4.5.1-stable_linux.x86_64"
export PLOTIK_PROJECT="$PWD/game"
export XDG_DATA_HOME="$(mktemp -d)"
timeout 150 dotnet run --no-build -c Release --project game/Stride/Plotik.csproj -- --playtest --solo > stride.log 2>&1 &
run=$!
trap 'tail -100 stride.log' EXIT
for shot in hud deck frame shore; do
 while kill -0 "$run" 2>/dev/null; do
  if grep -q "CAPTURE $shot" stride.log; then
   import -window root -trim +repage -quality 94 "$shot.jpg"
   break
  fi
  sleep 0.15
 done
 test -s "$shot.jpg"
done
wait "$run"
grep "STRIDE_SESSION_OK" stride.log
if grep -E 'ERROR:|Unhandled exception' stride.log; then exit 1; fi
