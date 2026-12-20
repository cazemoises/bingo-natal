#!/bin/zsh
set -e
cd "$(dirname "$0")/.."

swift build -c release --triple arm64-apple-macosx14.0
swift build -c release --triple x86_64-apple-macosx14.0

OUT=dist
APP="$OUT/Bingo de Natal.app"
rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Audio"
lipo -create -output "$APP/Contents/MacOS/BingoNatal" \
  .build/arm64-apple-macosx/release/BingoNatal .build/x86_64-apple-macosx/release/BingoNatal
cp Audio/*.mp3 "$APP/Contents/Resources/Audio/"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Bingo de Natal</string>
  <key>CFBundleDisplayName</key><string>Bingo de Natal</string>
  <key>CFBundleIdentifier</key><string>local.bingo-natal</string>
  <key>CFBundleExecutable</key><string>BingoNatal</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep -s - "$APP"
ditto -c -k --keepParent "$APP" "$OUT/Bingo de Natal.zip"
ls -lh "$OUT/Bingo de Natal.zip"
