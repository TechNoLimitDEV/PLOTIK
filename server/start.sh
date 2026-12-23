#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
exec ./PLOTIK-Dedicated-Server --headless -- --server
