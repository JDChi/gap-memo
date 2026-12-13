#!/bin/bash
set -euo pipefail

if [[ $# -ne 1 || ! ${1:-} =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "用法: $0 <X.Y.Z>" >&2
  exit 2
fi

version="$1"
build_number="${GITHUB_RUN_NUMBER:-1}"
repository="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repository"

build_directory="$repository/.build/ReleaseDerivedData"
app="$build_directory/Build/Products/Release/GapMemo.app"
plist="$app/Contents/Info.plist"
work_directory="$(mktemp -d "${TMPDIR:-/tmp}/gap-memo-dmg.XXXXXXXX")"
trap 'rm -rf "$work_directory"' EXIT

xcodebuild -project GapMemo.xcodeproj -scheme GapMemo \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/DevDerivedData \
  CODE_SIGNING_ALLOWED=NO test

xcodebuild -project GapMemo.xcodeproj -scheme GapMemo -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$build_directory" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO \
  MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build_number" build

app_version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")"
if [[ "$app_version" != "$version" ]]; then
  echo "应用版本 $app_version 与请求的版本 $version 不一致。" >&2
  exit 1
fi

architecture="$(lipo -archs "$app/Contents/MacOS/GapMemo")"
if [[ "$architecture" != arm64 ]]; then
  echo "需要 arm64 应用，实际架构为 $architecture。" >&2
  exit 1
fi

stage="$work_directory/stage"
mkdir -p "$stage"
ditto "$app" "$stage/GapMemo.app"
ln -s /Applications "$stage/Applications"
codesign --force --sign - "$stage/GapMemo.app"
codesign --verify --strict --verbose=2 "$stage/GapMemo.app"

dmg="$work_directory/GapMemo.dmg"
hdiutil create -srcfolder "$stage" -volname "Gap Memo" -format UDZO "$dmg"
hdiutil verify "$dmg"
mkdir -p dist
output="$repository/dist/GapMemo-$version.dmg"
mv -f "$dmg" "$output"
printf '已生成 %s\n' "$output"
