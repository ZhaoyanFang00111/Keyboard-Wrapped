# Keyboard Wrapped

A year of typing, wrapped. ⌨️

Discover how you use your keyboard with a personalized annual report, generated entirely offline.

- Keyboard heatmap
- Daily activity calendar
- Most-used keys and busiest day
- Modifier and Escape key counts
- Left vs. right hand usage
- Estimated key travel distance

**Lightweight by design.** Built with Rust and native macOS APIs. No GUI running in the background, no unnecessary dependencies, and less than 366 KiB of raw counter data per year.

**Privacy first.** Only daily key counts are stored locally. No typed text, keystroke sequences, accounts, analytics, or network requests.

## Installation

Requires macOS, Rust 1.89+ and Apple Command Line Tools. Tested on Apple Silicon.

1. Download and extract the source ZIP.
2. Open Terminal in the extracted folder and run:

   ```sh
   zsh Install.command
   ```

3. Go to **System Settings → Privacy & Security → Input Monitoring** and grant permission to the installed recorder:

   ```text
   ~/Library/Application Support/Keyboard Wrapped/keyboard-wrapped
   ```

4. Open **Keyboard Wrapped.command** in your `~/Applications` folder and choose **1** to start recording.

That's it! You can close Terminal and type as usual.

## Usage

Open `Keyboard Wrapped.command` to manage everything:

| Option | Action |
| --- | --- |
| 1 / 2 | Start / stop recording |
| 3 | Generate and open your annual report |
| 4 / 5 | Enable / disable recording at login |
| 6 | Reveal the recorder |
| 7 | Uninstall |

Reports are self-contained HTML files that open in any modern browser. Generate one whenever you're curious — no need to wait until December.

## Try it out

Want to see what your report could look like without granting keyboard access?

From the source directory, run:

```sh
cargo build --release --offline
./target/release/keyboard-wrapped demo 2024
open keyboard-wrapped-2024-demo.html
```

The demo uses synthetic data and requires no Input Monitoring permission.

## How it works

Keyboard Wrapped listens to macOS keyboard events and increments a counter for each physical key code. Auto-repeat is ignored, and counts are saved locally about once a minute.

The recorder is event-driven and skips disk writes when idle. Both recording and launch at login are opt-in.

Some events may be unavailable due to macOS Secure Input or keyboard remapping. Resource usage has not yet been formally benchmarked.

## License

[MIT](LICENSE)
