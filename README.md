# RemOut

A tiny macOS menu-bar app that **remembers the keyboard layout for each application** and restores it the moment you switch back.

<p align="center">
  <img src="docs/screenshots/apps.png" alt="RemOut: per-app layout memory" width="720">
</p>

## Why

macOS has one global input source (or, at best, one per document). If you type in Russian in Telegram, switch to Xcode and forget to flip the layout, you get gibberish — and then you flip it back when you return to Telegram. RemOut removes that dance: set the layout once in an app, and it comes back every time that app is in front.

## Features

- **Per-app layout memory** — the layout you pick in an app is remembered and restored on activation.
- **Default layout** — apps RemOut hasn't seen yet start with the layout of your choice.
- **Menu-bar only** — no Dock icon in normal use; the menu shows the current layout and opens Settings.
- **Forget per app** — the *Apps* pane lists what RemOut remembers, with a one-click reset for each app.
- **Customizable look** — choose the menu-bar glyph and the app icon; light and dark themes are supported.
- **Launch at login** — optional.
- **Automatic updates** — RemOut checks GitHub Releases daily, weekly or monthly (or never) and offers to install a new version; *Settings → General* also has a **Check for Updates…** button.
- **Localized** — English, Українська and Русский. It follows the system language (English if that one isn't supported); you can pick another in *Settings → General → Language*.
- **Private by design** — memory lives in RAM only and is cleared on quit. Only the default layout and icon choices are saved to `UserDefaults`. The only network request is the update check, a plain download of `appcast.xml` from GitHub Releases that sends nothing about you.

## Screenshots

| General | Appearance (dark) |
| :---: | :---: |
| <img src="docs/screenshots/general.png" alt="General settings" width="420"> | <img src="docs/screenshots/appearance.png" alt="Appearance settings in dark mode" width="420"> |

> **Tip:** turn off the system option *"Automatically switch to a document's input source"* in System Settings → Keyboard — it fights with RemOut. The *General* pane links straight to those settings.

## Installation

### From a release

Requires macOS 26 or later on Apple Silicon.

1. Download `RemOut-<version>.dmg` from the [latest release](https://github.com/PesTospertnyj/rem_out/releases/latest).
2. Open it and drag **RemOut** onto **Applications**.
3. RemOut is not notarized, so macOS blocks the first launch. Open it once, then go to **System Settings → Privacy & Security** and click **Open Anyway** (or run `xattr -dr com.apple.quarantine /Applications/RemOut.app`).

Later versions install from inside the app (Sparkle), so this step is only needed once.

### From source

Requires macOS 26 or later on Apple Silicon and the Swift 6.2 toolchain and full Xcode 26 (the app icon is compiled with `actool`, which the command-line tools alone do not include). Check with `swift --version`.

```sh
git clone https://github.com/PesTospertnyj/rem_out.git
cd rem_out
make app        # builds build/RemOut.app (release, arm64, ad-hoc signed)
```

The first build downloads the Sparkle dependency through SwiftPM, so it needs network access and takes a while. Then either launch the app from the build folder or move it to Applications:

```sh
open build/RemOut.app                     # or `make run`: build and launch in one step
cp -R build/RemOut.app /Applications/     # to keep it
```

A locally built app isn't quarantined, so macOS opens it without the *Open Anyway* step. RemOut appears in the menu bar; open **Settings…** from its menu (or press `⌘,`) and enable **Launch at login** if you want it to start with the Mac.

## Development

```sh
make test       # unit tests (RemOutCore + RemOut adapters)
make ui-test    # XCUITests against a fake-backed build (needs xcodegen and Accessibility permission)
make clean
```

Both test suites run in GitHub Actions on every pull request (`.github/workflows/tests.yml`). `make ui-test` drives the real UI, so it takes over your cursor and screen; run it locally only when debugging.

## How it works

Pure logic lives in `RemOutCore` (`LayoutEngine` and friends) and talks to the system only through small protocols; the `RemOut` target provides the real adapters (Carbon TIS, `NSWorkspace`, `SMAppService`) and the SwiftUI UI. See [CLAUDE.md](CLAUDE.md) for architecture notes.
