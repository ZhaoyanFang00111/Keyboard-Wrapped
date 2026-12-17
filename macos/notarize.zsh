#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to the full Developer ID Application name}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to a notarytool Keychain profile name}"
[[ "$SIGN_IDENTITY" == "Developer ID Application: "* ]] || exit 1
zsh macos/build.zsh
cd target/macos
app="Keyboard Wrapped.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
archive="Keyboard-Wrapped-$version-$(uname -m).zip"
tmp=$(mktemp -d "$PWD/notary.XXXXXX")
ditto -c -k --keepParent "$app" "$tmp/submission.zip"
xcrun notarytool submit "$tmp/submission.zip" --keychain-profile "$NOTARY_PROFILE" \
    --wait --output-format json > "$tmp/result.json"
cat "$tmp/result.json"
[[ "$(plutil -extract status raw "$tmp/result.json")" == Accepted ]] || exit 1
xcrun stapler staple "$app"
xcrun stapler validate "$app"
codesign --verify --deep --strict "$app"
spctl --assess --type execute --verbose "$app"
ditto -c -k --keepParent "$app" "$tmp/$archive"
mv "$tmp/$archive" .
shasum -a 256 "$archive" | tee "$archive.sha256"
