#!/bin/bash
set -eu -o pipefail
cd dist
unzip -qo AppleTemplates.zip
cd ..
for arch in arm64 x86_64; do
 tag=Intel
 if [ "$arch" = arm64 ]; then tag=ARM64; fi
 for title in "PLOTIK" "PLOTIK Launcher"; do
  dir="apple/$arch/$title"
  mkdir -p "$dir"
  app="$dir/$title.app"
  ditto "dist/$title.app" "$app"
  exe=$(find "$app/Contents/MacOS" -type f | head -1)
  lipo "$exe" -thin "$arch" -output "$exe.thin"
  mv "$exe.thin" "$exe"
  chmod +x "$exe"
  if [ "$title" = PLOTIK ]; then
   mv "$exe" "$app/Contents/MacOS/PlotikRules"
   find "$app/Contents/Resources" -iname '*.pck' -exec mv {} "$app/Contents/Resources/PlotikRules.pck" \;
   main=PlotikRules
   if [ "$arch" = arm64 ]; then
    ditto bundle "$app/Contents/MacOS"
    main=Plotik
    find "$app/Contents/MacOS" -type f \( -name '*.dylib' -o -name 'PlotikRules' -o -name 'Plotik' \) -exec codesign --force --sign - {} \;
   fi
   /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $main" "$app/Contents/Info.plist"
  fi
  codesign --force --deep --sign - "$app"
  codesign --verify --deep --strict "$app"
  if [ "$title" = "PLOTIK Launcher" ]; then
   hdiutil create -quiet -volname "PLOTIK Launcher" -srcfolder "$dir" -format UDZO "dist/PLOTIK-Launcher-macOS-$tag.dmg"
  else
   (cd "$dir"; zip -qr "../../../dist/PLOTIK-Game-macOS-$tag.zip" "$title.app")
  fi
 done
done
