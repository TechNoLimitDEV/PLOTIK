#!/bin/bash
set -euo pipefail
version=$(awk '{print $2}' game/Unity/ProjectSettings/ProjectVersion.txt)
meta=$(curl -fsSL --retry 3 "https://services.api.unity.com/unity/editor/release/v1/releases?version=$version&limit=1")
url=$(jq -er --arg v "$version" '.results[]|select(.version==$v)|.downloads[]|select(.platform=="LINUX" and .architecture=="X86_64")|.url' <<< "$meta")
[[ "$url" == https://download.unity3d.com/* ]]
echo "$url"
mkdir -p .unity-refs
curl -fsSL --retry 3 "$url" -o "$RUNNER_TEMP/editor.tar.xz"
tar -xJf "$RUNNER_TEMP/editor.tar.xz" -C .unity-refs --wildcards '*/Data/Managed/UnityEngine/*.dll' '*/Data/Managed/UnityEditor*.dll'
find .unity-refs -name '*CoreModule.dll'
