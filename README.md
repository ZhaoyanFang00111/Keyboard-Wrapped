# Keyboard Wrapped

A year of typing, wrapped. ⌨️

Discover how you use your keyboard with a personalized annual report, generated locally.

## Installation

### Homebrew · macOS 13 or later

Install Apple Command Line Tools with `xcode-select --install` if needed. Review the [formula](https://github.com/ZhaoyanFang00111/homebrew-tap/blob/main/Formula/keyboard-wrapped.rb) before trusting it. Homebrew installs Rust as a build dependency.

```sh
brew tap ZhaoyanFang00111/tap
brew trust --formula ZhaoyanFang00111/tap/keyboard-wrapped
brew install ZhaoyanFang00111/tap/keyboard-wrapped
keyboard-wrapped-app
```

Skip the trust command on older Homebrew versions without it. The formula builds locally with an ad hoc signature. This version is not Apple notarized.

Click the keyboard icon in the menu bar. **Preview Sample Report** works without permission. Choose **Start Recording** and enable **Keyboard Wrapped** under **System Settings → Privacy & Security → Input Monitoring**. Reopen the app if prompted. After a minute of typing, choose **Open This Year’s Report**. Regenerate to refresh the saved snapshot.

**Open at Login** launches the app when you sign in. The app remembers whether recording was enabled. Choose **Stop Recording** to keep it off when reopening. Disable Open at Login and quit before upgrading or running `brew uninstall keyboard-wrapped`. Recheck permissions after upgrades. Counts and reports remain in `~/Library/Application Support/Keyboard Wrapped/`.

The formula also includes the CLI. Run `keyboard-wrapped report 2026 1.5` to generate a report in the current directory for 2026 with 1.5 mm of travel per press.

If switching from an earlier installation, disable its login setting and stop its recorder first. For the old development job, use `launchctl remove local.keyboard-wrapped.session`. All versions share local counts. Only one recorder can run at a time.

### Terminal menu installer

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

If Mac does not trust this, open System Settings-Privacy & Security, drag to bottom and open this app. Then follow the instructions to start counting.

That's it! You can close Terminal and type as usual.

## Try it out

Want to see what your report could look like without granting keyboard access?

From the source directory, run:

```sh
cargo build --release --offline
./target/release/keyboard-wrapped demo 2024
open keyboard-wrapped-2024-demo.html
```
![Keyboard Wrapped Preview](assets/preview.png)

The demo uses synthetic data and requires no Input Monitoring permission.

## How it works

Keyboard Wrapped listens to macOS keyboard events and increments a counter for each physical key code. Auto-repeat is ignored, and counts are saved locally about once a minute.

The recorder is event-driven and skips disk writes when idle. Both recording and launch at login are opt-in.

Some events may be unavailable due to macOS Secure Input or keyboard remapping. Resource usage has not yet been formally benchmarked.

## License

[MIT](LICENSE)
