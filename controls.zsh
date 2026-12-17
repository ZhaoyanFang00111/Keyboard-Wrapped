#!/bin/zsh
# Keyboard Wrapped controls
set -eu
umask 077
root="$HOME/Library/Application Support/Keyboard Wrapped"
bin="$root/keyboard-wrapped"
label=local.keyboard-wrapped.recorder
domain="gui/$UID"
job="$domain/$label"
plist="$root/$label.plist"
login="$HOME/Library/LaunchAgents/$label.plist"
log="$root/recorder.log"

make_plist() {
    local tmp
    tmp=$(mktemp "$root/agent.XXXXXX")
    plutil -create xml1 "$tmp"
    plutil -insert Label -string "$label" "$tmp"
    plutil -insert ProgramArguments -array "$tmp"
    plutil -insert ProgramArguments.0 -string "$bin" "$tmp"
    plutil -insert ProgramArguments.1 -string record "$tmp"
    plutil -insert RunAtLoad -bool YES "$tmp"
    plutil -insert StandardErrorPath -string "$log" "$tmp"
    plutil -lint -s "$tmp"
    mv -f "$tmp" "$plist"
}

loaded() { launchctl print "$job" >/dev/null 2>&1; }
running() { launchctl print "$job" 2>/dev/null | grep -q 'state = running'; }
stop() {
    if loaded; then launchctl bootout "$job"; fi
}
start() {
    if running; then echo 'Already running.'; return; fi
    stop
    make_plist
    launchctl bootstrap "$domain" "$plist"
    sleep 2
    if ! running; then
        echo "Startup failed. Check Input Monitoring for $bin" >&2
        if [[ -f "$log" ]]; then tail -n 3 "$log" >&2; fi
        return 1
    fi
    echo 'Counting. Reports include saved counts and can lag by a minute.'
}

if (( $# == 0 )); then
    while true; do
        echo
        if running; then echo 'Recorder running'; else echo 'Recorder stopped'; fi
        if [[ -f "$login" ]]; then echo 'Login enabled'; else echo 'Login disabled'; fi
        echo '1 Start   2 Stop   3 Open report   4 Enable login   5 Disable login'
        echo '6 Show recorder for Input Monitoring   7 Uninstall (keep data)'
        echo '8 Show report folder   q Quit menu'
        read -r 'choice?Choose an action or press Return to exit: ' || exit 0
        case "$choice" in
            ''|q|Q) exit 0 ;;
            [1-8])
                # Isolate failures so a failed action leaves the menu open.
                /bin/zsh "$0" "$choice" || echo 'Action failed. Please try again.' >&2
                if [[ "$choice" == 7 && ! -e "$bin" ]]; then exit 0; fi ;;
            *) echo 'Choose a number from 1 to 8.' >&2 ;;
        esac
    done
fi
case "$1" in
    1|start) start ;;
    2|stop) stop; echo 'Stopped for this session.' ;;
    3|report)
        shift
        cd "$root"
        report=$("$bin" report "$@")
        open "$report" ;;
    4|enable-login)
        make_plist
        mkdir -p "$HOME/Library/LaunchAgents"
        install -m 600 "$plist" "$login"
        echo 'Will start at next login.' ;;
    5|disable-login)
        rm -f "$login"
        echo 'Login disabled. Current session unchanged.' ;;
    6|show) open -R "$bin" ;;
    8|folder)
        echo 'Move unwanted keyboard-wrapped-*.html reports to Trash. Keep .bin files for your counts.'
        open "$root" ;;
    7|uninstall)
        read -r 'answer?Stop and uninstall Keyboard Wrapped while keeping counts and reports? [y/N] '
        if [[ "$answer" == [yY] ]]; then
            stop
            rm -f "$login" "$plist" "$bin" "$HOME/Applications/Keyboard Wrapped.command"
            echo 'Uninstalled. Remove the Input Monitoring permission in System Settings.'
        fi ;;
    '') exit 0 ;;
    *) echo 'Unknown action.' >&2; exit 1 ;;
esac
