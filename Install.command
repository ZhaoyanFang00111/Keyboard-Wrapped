#!/bin/zsh
set -eu
umask 077
cd "${0:A:h}"
root="$HOME/Library/Application Support/Keyboard Wrapped"
menu="$HOME/Applications/Keyboard Wrapped.command"
if [[ -f "$menu" ]] && ! grep -qx '# Keyboard Wrapped controls' "$menu"; then
    echo "Another file already exists at $menu" >&2
    exit 1
fi
if ! command -v cargo >/dev/null || ! xcrun --find clang >/dev/null; then
    echo 'Install Rust 1.89+ and Apple Command Line Tools first. See README.md.' >&2
    exit 1
fi
cargo build --locked --offline --release --target-dir target/installer
mkdir -p "$root" "$HOME/Applications"
install -m 700 target/installer/release/keyboard-wrapped "$root/keyboard-wrapped.new"
mv -f "$root/keyboard-wrapped.new" "$root/keyboard-wrapped"
install -m 700 controls.zsh "$menu"
echo "Installed $menu"
echo "Enable Input Monitoring for $root/keyboard-wrapped"
echo "Open Keyboard Wrapped.command in your home Applications folder to start."
if [[ -t 0 ]]; then
    open -R "$root/keyboard-wrapped"
    open -R "$menu"
fi
