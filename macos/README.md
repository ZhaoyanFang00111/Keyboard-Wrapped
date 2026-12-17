# Build and sign Keyboard Wrapped

Run from the repository root on macOS 13 or newer. The build targets the current CPU architecture. Use a current Apple toolchain, Rust 1.89+ and Cargo. The menu bar uses AppKit. It starts the bundled recorder only after opt-in. The CLI remains usable independently.

## Local build

```sh
zsh macos/build.zsh
zsh tests/macos.zsh
open "target/macos/Keyboard Wrapped.app"
```

By default the script signs the Rust helper first, then the enclosing app, using the ad hoc identity and hardened runtime. This verifies local code integrity. It does not establish a Developer ID or provide Apple notarization. A rebuild may require granting Input Monitoring again.

## Developer ID distribution

Use an Apple Developer Program account with a **Developer ID Application** identity and its private key installed in the login Keychain. Run `security find-identity -v -p codesigning` to find the full name. Confirm `xcrun --find notarytool` and `xcrun --find stapler` succeed. Store credentials interactively on your own Mac. Keep certificates, keys and passwords out of the repository.

```sh
xcrun notarytool store-credentials KeyboardWrapped
export SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID)'
export NOTARY_PROFILE=KeyboardWrapped
zsh macos/notarize.zsh
```

The command builds with secure timestamps and uploads the app archive to Apple. It waits for acceptance, staples and validates the ticket, verifies the signature and runs Gatekeeper assessment. Only after these checks does it write the final architecture-specific ZIP and SHA-256 checksum under `target/macos/`. Check that the command succeeded before publishing any archive. For a rejected submission, use `xcrun notarytool log SUBMISSION_ID --keychain-profile "$NOTARY_PROFILE"` and address the reported problems.

Test the resulting download on a clean Mac. Confirm first launch, sample report, permission denial and approval, recording, report generation, login and quit. Use the signed app in Applications for distribution testing. Homebrew builds its own local copy.

See [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
