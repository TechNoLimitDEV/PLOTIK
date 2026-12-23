set -euo pipefail
export XDG_DATA_HOME="$(mktemp -d)"
timeout 35 godot --headless --path game --script res://test_world.gd 2>&1 | tee world.log
grep -q WORLD_OK world.log
! grep -E 'ERROR:|SCRIPT ERROR' world.log || exit 1
