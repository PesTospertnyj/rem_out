# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

RemOut is a macOS 26+ menu-bar app (`LSUIElement`) that remembers the keyboard layout per application and restores it when the app is activated. Swift 6.2, SwiftPM only (no Xcode project for the app itself). The UI is localized into English, Ukrainian and Russian (see Localization); code and comments are in English.

## Commands

```sh
make test                                   # swift test: RemOutCoreTests + RemOutTests
swift test --filter LayoutEngineTests       # one suite (also accepts Suite/testName)
make app                                    # build/RemOut.app (release, arm64, ad-hoc signed)
make run                                    # make app + open it
make dmg VERSION=1.2.3                      # build/RemOut-1.2.3.dmg; VERSION is stamped into Info.plist by bundle.sh
make app-uitest                             # build/RemOut-UITest.app (fakes, -DUI_TESTING)
make ui-test                                # app-uitest + xcodegen + xcodebuild test
xcodebuild test -project UITests/RemOutUITests.xcodeproj -scheme RemOutUITests \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData \
  -only-testing:RemOutUITests/AppsTests     # one UI test class (run `make app-uitest` and `xcodegen generate` first)
```

- XCUITest has no headless mode on macOS: `make ui-test` takes over the cursor and opens the app on screen. The main UI run is the `ui-shard` matrix in `.github/workflows/tests.yml` (one hosted runner and GUI session per shard, extra xcodebuild flags via `make ui-test UI_TEST_ARGS=...`), next to the `unit` job; the `ui` job only aggregates the shards because branch protection requires that exact name. A new test class falls into the `rest` shard automatically; `ScreenshotTests` is skipped in CI. Run UI tests locally only to debug.
- UI tests need Accessibility permission for the runner and an unlocked screen. `UITests/RemOutUITests.xcodeproj` is generated from `UITests/project.yml` and git-ignored — re-run `xcodegen generate` after adding or removing test files.
- Releases: pushing a `v*` tag runs `.github/workflows/release.yml` (tests, `make dmg`, `gh release create` with the DMG). The tag is the single source of the version; the workflow fails if the built app's version differs. `scripts/appcast.sh` signs the DMG into `appcast.xml` with the `SPARKLE_ED_PRIVATE_KEY` secret and uploads it with the DMG; the workflow fails while `SUPublicEDKey` in `Info.plist` is the placeholder. The last step POSTs the Vercel Deploy Hook from the `VERCEL_DEPLOY_HOOK_URL` secret so the website picks up the new DMG (only a warning when the secret is unset); keep exactly one `.dmg` asset per release, the site links the first one. The app stays ad-hoc signed, so users approve the first launch themselves (see README).
- There is no linter configured.
- `ScreenshotTests` attaches light/dark screenshots of every settings tab via `XCTAttachment` (the runner is sandboxed and cannot write into the repo); extract them with `xcrun xcresulttool export attachments`.

## Architecture

Three SwiftPM targets with a deliberate dependency direction:

- **`RemOutCore`** — pure logic, no AppKit/Carbon. `LayoutEngine` (per-app layout memory, restore, debounce), `AppearanceModel` (menu/app icon choice), `LoginItemModel`, `UpdatesModel`, `LaunchOptions`, the approved icon `Catalog`. Everything platform-specific is reached through the protocols in `Ports.swift` (`InputSourceProvider`, `RunningAppsQuery`, `SettingsStore`, `AppearanceStore`, `IconApplier`, `LoginService`, `Updater`), and the clock is injected into `LayoutEngine`. Unit tests in `Tests/RemOutCoreTests` use the fakes in `Fakes.swift`.
- **`RemOut`** (executable) — thin adapters and SwiftUI. `SystemAdapters.swift`/`TISInputSources.swift` implement the ports (Carbon TIS, `NSWorkspace`, `SMAppService`, `UserDefaults`; `SparkleUpdater.swift` wraps Sparkle). `SystemEventBridge` turns `NSWorkspace` activate/terminate notifications and the distributed TIS notifications into `LayoutEngine` calls. `AppModel.shared` wires everything together through a `Dependencies` struct; `Tests/RemOutTests` covers the real adapters via `@testable import RemOut`, because UI tests never reach them.
- **UI tests** (`UITests/`, XCTest, separate xcodegen project) drive `build/RemOut-UITest.app`.

### Test-mode wiring

`scripts/bundle.sh uitest` compiles with `-DUI_TESTING`, which pulls in `Sources/RemOut/UITesting/UITestSupport.swift` (fake input sources/login/updater/icon applier/app resolver, seeded layout memory). The bundle gets its own ID (`io.github.pestospertnyj.RemOut.UITest`) and scratch path (`.build-uitest`), and release binaries contain none of this code. The test app is selected at runtime with `--ui-testing`; other launch flags (`--open-settings`, `--defaults-suite=`, `--login-status=`, `--appearance=light|dark`, `--system-language=<code>`, `--seed-late`, `--update-available=<version>`) are parsed by `LaunchOptions`. UI elements are located by accessibility identifiers such as `settings.sidebar.<section>`, `settings.title`, `apps.row.<bundleID>`.

### Updates

- Sparkle 2 owns scheduling, the update window, download, verification and install. The check schedule lives in Sparkle's own `UserDefaults` keys, so `UpdatesModel` keeps no copy: it maps `automaticallyChecks` + `checkInterval` to `UpdateInterval` (snapping a foreign value to the nearest choice) and keeps `availableVersion` for the menu reminder.
- `SparkleUpdater` opts into gentle reminders: when Sparkle has an update waiting, `onUpdateFound` makes the menu show "Version X Available…" because the window of an agent app may open behind others; `checkForUpdates()` activates the app first so Sparkle's window comes to the front.
- `bundle.sh` copies `Sparkle.framework` into `Contents/Frameworks` (the rpath is set in `Package.swift`), drops its `XPCServices` (sandbox only) and signs inside out: `Autoupdate`, `Updater.app`, the framework, then the app. Do not enable the hardened runtime: library validation rejects an ad-hoc signed framework.
- Updates are trusted through the EdDSA key (`SUPublicEDKey`), not the code signature, which is why ad-hoc signing works. Losing the private key strands installed copies.
- Sparkle's own window follows the system language, not the in-app picker.

### Layout engine behavior worth knowing before editing it

- Memory is keyed by bundle ID (or `pid:<n>` when absent) and is **never persisted**; only the default layout and the icon choices go to `UserDefaults`.
- A layout is remembered only when the *user* changes it. Two guards filter out programmatic changes: a 50 ms write-suppression window after each app activation, and a `pending` marker (500 ms timeout) that swallows the notification caused by the engine's own `select`.
- The app's own windows are ignored (`ownBundleID`), so changing layout inside Settings is not attributed to another app.
- Entries survive termination while another instance of the same bundle ID is alive; entries are dropped when their layout is no longer enabled or when `select` fails.

### Icons

The default app icon is the `Auto` preset (`AppIconID.auto` = `bundledDefault`): `Resources/AppIcon.icon` (Icon Composer document with light and dark artwork, sources in `design/app-icon/`) is compiled by `actool` in `bundle.sh` into `Assets.car`, so the system itself picks the variant by theme in Finder, Launchpad, Dock and ⌘Tab; building needs full Xcode, not just the command-line tools. `NSWorkspace.setIcon` writes `Icon\r` into the bundle and breaks `codesign --verify --strict`, so selecting `Auto` maps to `AppIconAction.reset` for both Dock (`applicationIconImage = nil`) and Finder (clean seal) and any other icon (A2, A3, A7, A8, drawn in SwiftUI by `IconRenderer`) to `.apply`; the settings tile for `Auto` is the light and dark artwork split diagonally; `AppearanceModel.reconcile()` re-applies the saved choice on every launch because a rebuild resets it. Only icon variants listed in `Catalog.swift` are valid.

### Localization

- Strings live in `Resources/Localization/{en,uk,ru}.lproj/Localizable.strings` with semantic keys (`general.language`); `bundle.sh` copies them into `Contents/Resources` before signing. Not SwiftPM resources: `Bundle.module` of an executable looks next to the `.app` and breaks the seal.
- `LanguageModel` (Core) picks the language: the user's choice, else the first of `Locale.preferredLanguages`, else English. `Localizer` loads that language's `.lproj` by hand — that is what lets the in-app picker override the system language and switch live. Views read `@Environment(\.l10n)`, which `RemOutApp` rebuilds from `model.language.resolved`.
- Add every new string to all three tables: `LocalizerTests` fails on differing keys or `%@` placeholders. A key missing from a table shows up in the UI as the raw key.
- UI tests launch with `--system-language=ru` by default (the old assertions are Russian); pass another `--system-language=` in `extraArguments`. The README screenshots are the `ScreenshotTests` run, which uses `en`.
- Not localized: the window title `RemOut` (tests and `DockPolicy` match on it) and the standard AppKit main menu, which follows the system language, not the picker.

## Pitfalls

- `NSApp` is nil inside `App.init()` (where `AppModel` is created) — use `NSApplication.shared`. This crashed release launches while UI tests passed, because they run with fakes.
- Never pass `-key value` style launch arguments (e.g. `-AppleInterfaceStyle Dark`): AppKit treats the value as a file to open and suppresses the default window. Add a `--flag=value` option to `LaunchOptions` instead.
- Agent apps can't bring a window to the front without a Dock presence, so `DockPolicy` switches to `.regular` while the Settings window is open.
- `.buttonStyle(.plain)` makes transparent label areas unclickable; add `.contentShape`.
- In XCUITest on macOS, `staticText` content is in `.value` (not `.label`) and switch values may be an `NSNumber` or the string `"0"`/`"1"` — use the `text(of:)` and `isOn(_:)` helpers in `RemOutUITestCase`.
- On a hosted runner, system TCC popups (e.g. Screen Recording) can block XCUITest and cannot be dismissed from the test; if a `ui-shard` job hangs, inspect its uploaded `xcresult` artifact.
- The Settings Apps pane uses `ScrollView`, not `List` (a `List` fix was needed for row sizing).

## Design principles

Apply to every change, in strict priority order. When they conflict, the higher one wins:

1. **YAGNI**: build only what the current task needs. No speculative options, abstractions, extension points, or "just in case" code.
2. **KISS**: choose the simplest solution that works.
3. **DRY**: remove duplication only when it doesn't violate 1–2. A little duplication beats a premature abstraction.

## Comments

- Write comments in English only.
- Add a comment only to explain a non-obvious decision, meaning *why* the code is the way it is. If reading the code gives the same information, the comment doesn't belong.
- If a comment is needed to explain *what* confusing code does, refactor the code (rename, extract, simplify) instead of commenting it.

## Workflow

Development here follows red-green TDD with both unit tests and XCUITests, small conventional commits per step, and plan approval before implementation.
