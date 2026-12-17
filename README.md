# Keyboard Wrapped

An offline macOS key counter and annual HTML report. Requires Rust 1.89+ and the Apple command line tools to build. No third-party packages, account, server, or network access required.

## Try a sample

```sh
cargo build --release --offline
./target/release/keyboard-wrapped demo 2024
open keyboard-wrapped-2024-demo.html
```

The demo uses synthetic counts and never requests keyboard access. Select a key or day to see its count. Narrow screens can scroll the heatmaps horizontally.

## Record

```sh
./target/release/keyboard-wrapped record
```

Allow **Input Monitoring** under **System Settings → Privacy & Security** for the listed recorder or terminal, then quit and reopen the host if prompted and run the command again. This is a system-wide permission. Leave the process running to count presses. Ctrl+C saves and exits within about two seconds. Only one recorder can run per data directory.

If `keyboard-wrapped` is enabled in Input Monitoring but the terminal launch exits with “Cannot listen”, launch the executable directly through macOS. This lets you keep Input Monitoring off for the terminal. Stop any foreground recorder first, then run this from the project directory.

```sh
launchctl submit -l local.keyboard-wrapped.session -e "$HOME/Library/Logs/keyboard-wrapped.log" -- "$PWD/target/release/keyboard-wrapped" record
```

This background job lasts until logout or removal. Repeat the command after logging in again. Check for a PID with `launchctl list local.keyboard-wrapped.session`. Press Shift a few times, wait just over a minute, then generate a report. The lock file alone does not confirm recording.

To stop the job, run `launchctl remove local.keyboard-wrapped.session`. macOS can restart failed jobs, so remove the job if the log shows repeated startup errors. Check the log with `tail "$HOME/Library/Logs/keyboard-wrapped.log"`.

## Generate a report

```sh
./target/release/keyboard-wrapped report 2026 1.0
open keyboard-wrapped-2026.html
```

Both arguments are optional. The defaults are the current local year and 1 mm of downward travel per key. Set the second argument to your switch travel in millimeters. Distance assumes each press bottoms out and omits release and horizontal movement. The page compares this distance to familiar routes such as a sprint or laps of a track.

The report replaces the same year's HTML in the working directory. It contains annual key counts and daily totals, which can reveal habits. Keep it private unless you intend to share those statistics. All scripts and styling are inline. Open in a browser with JavaScript enabled.

## What gets counted

- A listen-only Core Graphics event tap observes key-down and modifier changes. Auto-repeat is ignored. The app never requests typed characters or saves sequences, exact times, app names or window titles.
- Counts reflect events macOS delivers. Secure input can hide events. Remapping, synthetic input, Caps Lock toggles, Fn and media keys can differ from physical presses. Only virtual codes 0–127 are stored.
- Labels and regions assume a US Mac keyboard. The split runs between 5/6, T/Y, G/H and B/N. Space and unmapped keys are excluded from hand percentages. Extra codes appear below the keyboard. The earliest day wins a tie.
- Each active local date gets a YYYYMMDD.bin file in `~/Library/Application Support/Keyboard Wrapped/`. Each file holds 128 little-endian unsigned 64-bit counters indexed by key code. Files are local and unencrypted. New files are private to your user. No automatic deletion or synchronization.
- Dirty counts are saved by atomic replacement about once a minute and on graceful shutdown. Current reports can lag by a minute. A crash can lose pending counts. Days without data may be days the recorder was off.

## Resource use and checks

Rust and C both compile to native code and can use the same event loop and fixed-size counters. An interpreted implementation would also keep its runtime resident. Rust handles storage and reporting. A small C bridge calls the system frameworks. The recorder waits for events, checking for shutdown every two seconds, and skips disk writes when idle. A year of daily records uses at most 366 KiB of payload plus filesystem overhead. The HTML renderer runs only in your browser. These are design estimates, not CPU or resident-memory benchmarks.

```sh
cargo test --offline
cargo clippy --offline --all-targets -- -D warnings
cargo build --release --offline
node tests/report.mjs
```

Node is only used for the report test. The test generates a leap-year report using a temporary home directory. Live event delivery requires a separate manual check with Input Monitoring enabled.
