# Wakeflow

A lightweight macOS menu bar app that keeps your Mac awake — no App Store required, no subscriptions, no telemetry.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange)
![License: MIT](https://img.shields.io/badge/License-MIT-green)

---

## What it does

Wakeflow sits quietly in your menu bar and, when enabled, prevents your Mac from sleeping. It uses Apple's native `IOPMAssertion` APIs combined with the system `caffeinate` tool to block both display sleep and system sleep. When you're done, a single click turns it off and everything goes back to normal.

---

## Features

- **One-click toggle** — enable or disable sleep prevention from the menu bar in one click
- **Display & system sleep prevention** — blocks idle display sleep and idle system sleep simultaneously via `IOPMAssertPreventUserIdleDisplaySleep` and `IOPMAssertPreventUserIdleSystemSleep`
- **Caffeinate backup** — spawns `caffeinate -dims` as a belt-and-suspenders measure
- **Lid-close prevention (optional)** — prevents sleep when the lid is closed on battery, automatically muting the audio and dimming the screen to 0% after 3 seconds (avoiding the macOS Lock Screen policy). Uses `pmset -b disablesleep 1` and Native `DisplayServices` under the hood (requires admin password once during setup).
- **Launch at login** — register with `ServiceManagement` so Wakeflow starts automatically on login
- **Start active on launch** — optionally jump straight to sleep-prevention mode when the app opens
- **Menu bar icon** — green tinted icon when active, template icon when inactive; tooltip shows current state
- **Zero dependencies** — pure Swift, no third-party packages, no frameworks beyond what macOS ships (utilizing dynamic linking for private APIs like `DisplayServices`).
- **Tiny footprint** — ~200 lines of Swift, builds to a small native binary

---

## Requirements

- macOS 13 Ventura or later
- Xcode 15 / Swift 5.9 or later (to build from source)

---

## Installation

### Option A — Build and install with one command (recommended)

```bash
git clone https://github.com/sinacetin/wakeflow.git
cd wakeflow
bash build.sh
```

This will:
1. Compile a release binary with `swift build -c release`
2. Package it as `~/Applications/Wakeflow.app` with a proper `Info.plist`
3. Ad-hoc code-sign the bundle
4. Launch the app immediately

### Option B — Double-click build

Double-click **Build.command** in Finder. It runs the same `build.sh` script.

### Option C — Run directly with Swift (development / testing)

```bash
git clone https://github.com/sinacetin/wakeflow.git
cd wakeflow
swift run
```

> **Note:** When running via `swift run` the app bundle won't have the icon resources loaded, but the core sleep-prevention functionality works fine.

---

## Usage

After launching, Wakeflow appears in the right side of your menu bar.

| Action | Result |
|--------|--------|
| Click the menu bar icon | Opens the menu |
| **Enable Wakeflow** | Starts preventing sleep; icon turns green |
| **Disable Wakeflow** | Stops preventing sleep; icon returns to default |
| **Preferences…** (or ⌘,) | Opens the Preferences panel |
| **Quit** | Safely releases all sleep assertions before exiting |

### Preferences

| Option | Description |
|--------|-------------|
| Launch at login | Registers Wakeflow with macOS Login Items so it starts automatically |
| Start preventing sleep on launch | Automatically enables sleep prevention when the app opens |
| Prevent sleep when lid closed on battery | Prompts natively for an admin password once via `osascript`, enabling `pmset -b disablesleep 1` while simultaneously polling the hardware clamshell sensor to dim the screen and mute audio gracefully 3 seconds after closure. |

---

## Project structure

```
Wakeflow/
├── Package.swift                          # Swift Package Manager manifest
├── build.sh                               # Build + package + install script
├── Build.command                          # Double-clickable wrapper for build.sh
├── Resources/
│   ├── AppIcon.icns                       # App icon (Dock / About)
│   ├── icon-inactive.png / @2x            # Menu bar icon — inactive state
│   └── icon-active.png / @2x             # Menu bar icon — active state
├── Sources/
│   └── Wakeflow/
│       ├── main.swift                     # App entry point + AppDelegate
│       └── PreferencesWindowController.swift  # Preferences panel
└── Tests/
    └── WakeflowTests/
        ├── PreferencesTests.swift         # Unit tests for preferences constants & persistence
        └── StateTests.swift               # Logic / state tests
```

---

## How to run tests

```bash
swift test
```

Tests cover preference key constants, UserDefaults persistence, and core logic. Because `AppDelegate` relies on a running `NSApplication`, UI-level tests are out of scope for this suite — they are best exercised manually or with UI testing tools such as XCTest UI tests.

---

## Contributing

Contributions are welcome! Here's how to get started:

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/my-improvement`
3. Make your changes and add tests where appropriate
4. Run the test suite: `swift test`
5. Build and smoke-test locally: `bash build.sh`
6. Open a pull request with a clear description of what changed and why

Please keep the zero-dependency philosophy — no new Swift packages unless there is a very compelling reason.

---

## License

MIT License — see [LICENSE](LICENSE) for details.

Copyright © 2026 Sina Cetinkaya
