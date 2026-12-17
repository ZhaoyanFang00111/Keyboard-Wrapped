#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
export MACOSX_DEPLOYMENT_TARGET=13.0
out="$PWD/target/macos"
mkdir -p "$out"
stage=$(mktemp -d "$out/build.XXXXXX")
app="$stage/Keyboard Wrapped.app"
helper="$app/Contents/Helpers/keyboard-wrapped"
mkdir -p "$app/Contents/"{MacOS,Helpers}
cp macos/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
cargo build --release --locked --offline --target-dir target/app-build
install -m 755 target/app-build/release/keyboard-wrapped "$helper"
xcrun swiftc -O -target "$(uname -m)-apple-macos13.0" -module-cache-path "$PWD/target/swift-cache" \
    macos/main.swift -o "$app/Contents/MacOS/KeyboardWrapped"

identity=${SIGN_IDENTITY:--}
flags=(--force --options runtime --sign "$identity")
if [[ "$identity" != - ]]; then
    [[ "$identity" == "Developer ID Application: "* ]] || { echo 'Expected Developer ID Application identity' >&2; exit 1; }
    flags+=(--timestamp)
fi
codesign "${flags[@]}" "$helper"
codesign "${flags[@]}" "$app"
codesign --verify --deep --strict --verbose=2 "$app"
if [[ -e "$out/Keyboard Wrapped.app" ]]; then
    mv "$out/Keyboard Wrapped.app" "$stage/previous.app"
fi
mv "$app" "$out/"
echo "Built $out/Keyboard Wrapped.app"
