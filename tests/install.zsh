#!/bin/zsh
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
export RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
export HOME="$tmp/Test & User"
mkdir -p "$HOME" "$tmp/bin"
export PATH="$tmp/bin:$PATH"
cat > "$tmp/bin/launchctl" <<'MOCK'
#!/bin/zsh
case "$1" in
    print) [[ -f "$HOME/running" ]] || exit 1; echo 'state = running' ;;
    bootstrap) plutil -lint "$3" && touch "$HOME/running" ;;
    bootout) rm "$HOME/running" ;;
    *) exit 1 ;;
esac
MOCK
cat > "$tmp/bin/open" <<'MOCK'
#!/bin/zsh
if [[ -d "$1" ]]; then
    echo "$1" > "$HOME/opened-folder"
    exit 0
fi
test -s "$1"
MOCK
chmod +x "$tmp/bin/"*
./Install.command </dev/null
menu="$HOME/Applications/Keyboard Wrapped.command"
root="$HOME/Library/Application Support/Keyboard Wrapped"
login="$HOME/Library/LaunchAgents/local.keyboard-wrapped.recorder.plist"
[[ ! -f "$login" && ! -f "$HOME/running" ]]
# A missing report, invalid input and cancelled uninstall must all return to the menu.
printf '3\nx\n7\nn\n4\n8\nq\n' | "$menu" > "$tmp/menu.log" 2>&1
grep -q 'Action failed' "$tmp/menu.log"
grep -q 'Choose a number' "$tmp/menu.log"
[[ -f "$login" && -f "$menu" && "$(cat "$HOME/opened-folder")" == "$root" ]]
printf '5\n\n4\n' | "$menu" > /dev/null
[[ ! -f "$login" ]]
"$menu" </dev/null > /dev/null
"$menu" enable-login
[[ "$(plutil -extract ProgramArguments.0 raw "$login")" == "$root/keyboard-wrapped" ]]
[[ "$(plutil -extract ProgramArguments.1 raw "$login")" == record ]]
"$menu" start
[[ -f "$HOME/running" ]]
"$menu" stop
[[ ! -f "$HOME/running" ]]
"$menu" disable-login
[[ ! -f "$login" ]]
dd if=/dev/zero of="$root/20260101.bin" bs=1024 count=1 2>/dev/null
"$menu" report 2026
"$menu" enable-login
"$menu" start
printf '7\ny\n' | "$menu"
[[ ! -f "$HOME/running" && ! -f "$menu" && ! -f "$login" && ! -f "$root/keyboard-wrapped" ]]
[[ -s "$root/20260101.bin" && -s "$root/keyboard-wrapped-2026.html" ]]
echo 'Installer checks passed'
