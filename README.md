# Keyboard Wrapped

See a year of typing in one offline HTML report. Explore a keyboard heatmap, a daily activity calendar, your busiest day, top five keys, modifier and Escape counts, a left/right comparison and estimated finger travel.

**Privacy first.** The recorder needs system-wide Input Monitoring permission. It saves daily counts by physical key code. It has no network client, account, analytics or cloud sync. Recording and starting at login are both opt-in.

## Install on macOS

Tested on Apple Silicon. This source release builds on your Mac. It requires Apple Command Line Tools and Rust 1.89 or later with Cargo. If necessary, install the tools with `xcode-select --install` and get [Rust](https://www.rust-lang.org/tools/install). With Homebrew you can use `brew install rust`. Obtaining these tools can require internet access. After that, installation and use work offline.

1. Extract the source ZIP. In Terminal, type `cd` followed by a space, drag the extracted folder into the window and press Return.
2. Run `zsh Install.command`. No administrator privileges are needed. The installer reveals the recorder and its control menu in Finder.
3. In **System Settings → Privacy & Security → Input Monitoring**, click **+**. Press **Command–Shift–G** and paste the following path. Select the executable and turn on its switch.

   ```text
   ~/Library/Application Support/Keyboard Wrapped/keyboard-wrapped
   ```

4. Open **Keyboard Wrapped.command** in your home folder’s **Applications** folder. Choose **1** to start. You can close Terminal after startup. If macOS asks for permission during the first attempt, grant it and choose **1** again.
5. Type normally for just over a minute. Reopen the menu and choose **3** to generate and open this year's report. Repeat to refresh it. Choose **4** if you also want counting to start at future logins.

If the recorder fails to start, check the permission for the exact installed path and look at `~/Library/Application Support/Keyboard Wrapped/recorder.log`. A failed start can also mean another copy is recording. If you previously used the development session below, run `launchctl remove local.keyboard-wrapped.session` before switching to the installed copy. They share the same counts.

### Manage your installation

| Menu choice | Action |
| --- | --- |
| 1 / 2 | Start or stop recording for this session |
| 3 | Generate and open the current year’s report |
| 4 / 5 | Enable or disable starting at future logins |
| 6 | Reveal the installed recorder for permission setup |
| 7 | Stop and uninstall after confirmation, keeping counts, reports and the log |

For another year or keyboard travel distance, run `"$HOME/Applications/Keyboard Wrapped.command" report 2026 1.5`. To update, stop the recorder, run the new installer and start again. Check Input Monitoring again after replacing the binary. To erase your history after uninstalling, remove the Keyboard Wrapped folder in your home Library’s Application Support folder and any reports saved elsewhere. Revoke the permission in System Settings.

## Run from a source checkout

### Try a sample

```sh
cargo build --release --offline
./target/release/keyboard-wrapped demo 2024
open keyboard-wrapped-2024-demo.html
```

The demo uses synthetic counts and never requests keyboard access. Select a key or day to see its count. Narrow screens can scroll the heatmaps horizontally.

### Record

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

### Generate a report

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
zsh tests/install.zsh
```

Node is only used for the report test. The test generates a leap-year report using a temporary home directory. Live event delivery requires a separate manual check with Input Monitoring enabled.

## Prepare a local release

Run the checks above on a clean checkout. Use the committed tree for the archive so local counts, generated reports and build files stay out of the release.

```sh
mkdir -p target/dist
git archive --format=zip --prefix=Keyboard-Wrapped-0.1.0/ -o target/dist/Keyboard-Wrapped-0.1.0.zip HEAD
(cd target/dist && shasum -a 256 Keyboard-Wrapped-0.1.0.zip > SHA256SUMS)
```

Extract the ZIP and run `zsh tests/install.zsh` in the extracted folder. The test uses a temporary home and substitutes for launchctl and open. It does not enable monitoring.

## License

[MIT](LICENSE)
