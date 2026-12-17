#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
app="$PWD/target/macos/Keyboard Wrapped.app"
codesign --verify --deep --strict "$app"
plist="$app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
grep -Fxq "version = \"$version\"" Cargo.toml
[[ -x "$app/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$plist")" ]]
if SIGN_IDENTITY=- NOTARY_PROFILE=test zsh macos/notarize.zsh; then
    echo 'Ad hoc signing must not allow submission' >&2
    exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
HOME="$tmp" "$app/Contents/Helpers/keyboard-wrapped" demo 2024
grep -q 'Keyboard Wrapped' keyboard-wrapped-2024-demo.html
[[ ! -d "$tmp/Library/Application Support/Keyboard Wrapped" ]]
