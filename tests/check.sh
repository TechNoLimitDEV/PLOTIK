set -euo pipefail
export XDG_DATA_HOME="$(mktemp -d)"
timeout 10 godot --headless --path game --script res://test_world.gd 2>&1 | tee world.log
grep -q WORLD_OK world.log
! grep -E 'ERROR:|SCRIPT ERROR' world.log || exit 1
godot --headless --path game --script res://test_link.gd -- server > host.log 2>&1 &
host=$!
trap 'kill "$host" || true; cat host.log' EXIT
sleep 2
timeout 15 godot --headless --path game --script res://test_link.gd 2>&1 | tee client.log
grep -q REJOIN_OK client.log
! grep -E 'ERROR:|SCRIPT ERROR' host.log client.log || exit 1
timeout 25 godot --headless --path game --script res://test_view.gd 2>&1 | tee view.log
grep -q VIEW_OK view.log
! grep -E 'ERROR:|SCRIPT ERROR' view.log || exit 1
timeout 45 godot --headless --path game -- --smoke 2>&1 | tee smoke.log
grep -q GAME_OK smoke.log
! grep -E 'ERROR:|SCRIPT ERROR' smoke.log || exit 1
timeout 20 godot --headless --path launcher -- --smoke 2>&1 | tee launcher.log
grep -q LAUNCHER_OK launcher.log
! grep -E 'ERROR:|SCRIPT ERROR' launcher.log || exit 1
python3 tests/http_fixture.py >fixture.log 2>&1 &
fixture=$!
trap 'kill "$host" "$fixture" || true; cat host.log fixture.log' EXIT
sleep 1
timeout 30 godot --headless --path launcher --script res://test_install.gd 2>&1 | tee install.log
grep -q INSTALL_RESUME_REPAIR_ROLLBACK_OK install.log
! grep -E 'ERROR:|SCRIPT ERROR' install.log || exit 1
python3 tests/bridge.py godot
