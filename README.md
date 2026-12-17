# Keyboard Wrapped

Keyboard Wrapped is a macOS menu bar app that turns your daily key counts into an offline annual HTML report. It stores counts locally and never saves typed text or key sequences.

## Install and launch

On macOS 13 or later with [Homebrew](https://brew.sh), run these commands in Terminal.

```sh
brew tap ZhaoyanFang00111/tap
brew trust --formula ZhaoyanFang00111/tap/keyboard-wrapped
brew install ZhaoyanFang00111/tap/keyboard-wrapped
keyboard-wrapped-app
```

If your Homebrew version doesn’t recognize `brew trust`, skip that line.

1. Click the keyboard icon in the menu bar and choose **Start Recording**.
2. Enable **Keyboard Wrapped** in **System Settings → Privacy & Security → Input Monitoring**. Reopen the app if prompted and choose **Start Recording** again.
3. After a minute of typing, choose **Open This Year’s Report**.

Choose **Preview Sample Report** to try it without granting access. The same menu lets you stop recording or enable **Open at Login**.

## What’s in your report

- Interactive keyboard heatmap and your five most-used keys
- Daily activity heatmap and your busiest day’s key count
- Command, Option, Control, and Escape counts
- Left vs. right keyboard region usage
- Estimated finger travel and real-world distance comparisons
