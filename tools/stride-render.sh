set -eu
timeout 140 dotnet run --no-build -c Release --project game/Stride/Plotik.csproj -- --capture > stride.log 2>&1 &
run=$!
trap 'tail -100 stride.log' EXIT
while kill -0 "$run" 2>/dev/null; do
 if grep -q STRIDE_RENDERED stride.log; then
  import -window root -trim +repage preview.jpg
  break
 fi
 sleep 0.3
done
wait "$run"
test -s preview.jpg
