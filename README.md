<p align="center"><img src="docs/icon.png" width="128" alt="PomoBar icon"></p>

# PomoBar

A tiny, native macOS menu bar timer for the Pomodoro Technique. Your focus countdown sits next to the clock, visible on top of whatever you're working on, and costs your Mac almost nothing.

**[Download the latest release](https://github.com/douglasjtds/PomoBar/releases/latest)** (`.dmg`, macOS 13 or later, Apple Silicon and Intel). See [Install](#install).

> **Status:** v1.1 released: the v1.0 timer plus long break, session summary, configurable durations, launch at login, and an English and Portuguese UI that follows the macOS language. Available as a [download](https://github.com/douglasjtds/PomoBar/releases/latest). This is a *build to learn* project: I'm using it to learn Swift and native macOS development, and to replace the phone app I use for Pomodoro sessions today. See the [progress timeline](#progress).

## Why

I've been running Pomodoro sessions on my phone, which means picking up the phone every time I want to check the timer. I wanted the countdown right on my Mac's menu bar, always visible, without installing a heavy app on a machine that's already short on RAM and disk space.

There are plenty of menu bar Pomodoro timers out there. This one is mine, built from scratch to understand how a native macOS app works, with a hard focus on staying lightweight.

## Features (MVP)

- 25-minute focus sessions and 5-minute breaks, alternating, with a 15-minute long break after every 4 completed sessions.
- Live `mm:ss` countdown in the menu bar, with an icon for the current phase.
- Play / pause, reset and skip from the menu.
- Choose the focus (25 or 50 min) and break (5 or 10 min) durations from the menu; the choice is remembered.
- Launch at login, toggled from the menu (off by default).
- Session summary in the menu: completed focus sessions and total focus time (resets when the app quits).
- Native notification and a short sound when a phase ends.
- Follows the macOS language: English or Brazilian Portuguese.
- No Dock icon, no main window.
- Keeps accurate time when the Mac sleeps.

**Out of scope on purpose:** task lists, statistics, accounts, sync, cloud. It's a timer.

![PomoBar in the menu bar, with the menu open and the focus duration options showing](docs/screenshot.png)

## Lightweight by design

| Metric | Target | Measured |
|---|---|---|
| Memory | < 30 MB | 19 MB at launch, ~27 MB after the menu is first opened |
| CPU while paused | ~0% | 0% (no timer exists while paused) |
| CPU while running | < 5% on average | ~4% with the menu closed, ~1% with it open |
| App size | < 5 MB | 1.3 MB universal, as downloaded (`.dmg` also 1.3 MB); about 900 KB of it is the app icon |
| Third-party dependencies | 0 | 0 |

Measured on the release build, macOS 26, Apple Silicon, two displays, with Activity Monitor, `top` and `footprint`.

The running CPU target started at < 1%. Profiling showed the app's own code barely shows up: most of the cost is macOS redrawing the menu bar item once per second, once per display. Even a bare AppKit status item showing only text costs about 1.5% on this setup. The full investigation is in the [build log](docs/DEVLOG.md).

## Tech

- **Swift + SwiftUI**, using `MenuBarExtra` (macOS 13 Ventura or later).
- **Swift Package Manager only. No Xcode.** The app is built with Apple's Command Line Tools and a small shell script that packages the binary into a `.app` bundle.
- The remaining time is derived from an end date instead of a decrementing counter, so it never drifts and survives sleep.
- A single 1-second timer that only exists while the countdown is running, with tolerance set so macOS can coalesce wakeups.
- `UserNotifications` for the end-of-phase alert and `NSSound` for the sound, so the sound still plays if notifications are denied.
- Unit tests for the timer logic with Swift Testing, run without Xcode.

## Install

1. Download `PomoBar-<version>.dmg` from the [latest release](https://github.com/douglasjtds/PomoBar/releases/latest).
2. Open the `.dmg` and drag **PomoBar** onto the **Applications** folder next to it.
3. Open PomoBar from Applications. The first time, macOS blocks it, because the app isn't notarized (notarization needs a paid Apple Developer account). To allow it, go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**. You only need to do this once.

   <img src="docs/gatekeeper-open-anyway.png" width="485" alt="System Settings > Privacy & Security, showing &quot;PomoBar.app was blocked to protect your Mac&quot; with an Open Anyway button">

   If you're comfortable with the terminal, removing the quarantine flag does the same:

   ```bash
   xattr -dr com.apple.quarantine /Applications/PomoBar.app
   ```

PomoBar has no window or Dock icon: look for the timer in the menu bar. The first time you press Start, macOS asks for permission to show notifications. If you deny it, the sound still plays at the end of each phase.

To uninstall, quit PomoBar from its menu and delete `/Applications/PomoBar.app`.

## Build from source

Requirements: macOS 13+ and the Xcode Command Line Tools (`xcode-select --install`). The full Xcode app is not needed. Developed and tested on macOS 26 with Swift 6.2.

```bash
git clone https://github.com/douglasjtds/PomoBar.git
cd PomoBar
./scripts/install.sh
open /Applications/PomoBar.app
```

- `scripts/build-app.sh` compiles a release build, assembles `dist.noindex/PomoBar.app` (the `.noindex` suffix keeps Spotlight from listing the build copy), signs it ad hoc and prints its size.
- `scripts/install.sh` runs the build, quits PomoBar if it's running and replaces `/Applications/PomoBar.app`.
- `scripts/package-release.sh [ref]` builds the downloadable `dist.noindex/PomoBar-<version>.dmg` from a committed ref (default `HEAD`), never from uncommitted changes. It compiles once per architecture and merges them with `lipo` into a universal binary, since `swift build --arch arm64 --arch x86_64` needs the full Xcode.

A copy built on your own Mac doesn't trigger Gatekeeper: macOS only checks apps that carry the quarantine flag, which it adds to downloaded files.

### Development

```bash
swift build && swift run                # run from the terminal, no bundle
POMOBAR_DEBUG_SHORT=1 swift run         # 10 s focus, 5 s break, for testing
./scripts/test.sh                       # unit tests (Swift Testing)
```

- `POMOBAR_DEBUG_SHORT` only exists in debug builds; the release build doesn't contain it.
- Notifications need the `.app` bundle: under `swift run` the app only plays the sound and logs why.
- `scripts/test.sh` exists because the Command Line Tools ship Swift Testing in a folder the compiler doesn't search by default. The [build log](docs/DEVLOG.md) has the details.

## How this project is built

This repo is developed with an AI-assisted workflow, and the documents that guide it are part of the project:

- [`docs/SPEC.md`](docs/SPEC.md): what the app does and doesn't do.
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): code structure and the reasoning behind it.
- [`docs/PROMPTS.md`](docs/PROMPTS.md): the step-by-step implementation plan.
- [`docs/DEVLOG.md`](docs/DEVLOG.md): the build log, with decisions, trade-offs and lessons learned along the way (in Portuguese).
- [`CLAUDE.md`](CLAUDE.md): rules for the AI agent working on the code.

## Progress

The build follows the steps in [`docs/PROMPTS.md`](docs/PROMPTS.md). Details of each step live in the [build log](docs/DEVLOG.md).

- [x] **Planning:** scope, architecture and docs (2026-12-16)
- [x] **Step 0:** environment check, no Xcode (2026-12-17)
- [x] **Step 1:** menu bar app skeleton (2026-12-17)
- [x] **Step 2:** Pomodoro engine (pure logic + tests) (2026-12-17)
- [x] **Step 3:** live countdown and controls in the menu bar (2026-12-17)
- [x] **Step 4:** notification and sound when a phase ends (2026-12-17)
- [x] **Step 5:** package as a `.app` (2026-12-17)
- [x] **Step 6:** final README with real measurements (2026-12-18)
- [ ] **Step 7:** write-up of the journey (postponed: will be written after using the app for a while)

Optional improvements after v1.0:

- [x] **Step 8b:** long break every 4 sessions (2026-12-18)
- [x] **Step 8d:** session focus summary in the menu (2026-12-18)
- [x] **Step 8c:** configurable durations (2026-12-19)
- [x] **Step 8a:** launch at login (2026-12-19)
- [x] **Step 8e:** UI follows the macOS language (English, Brazilian Portuguese) (2026-12-19)

Distribution:

- [x] **Step 9:** download as a `.dmg` on GitHub Releases (2026-12-19)

## Roadmap

Beyond the optional steps above, maybe:

- Global keyboard shortcut for play/pause.
- Option to start the next phase automatically.

## A note on the name

"Pomodoro" and "Pomodoro Technique" are registered trademarks of Francesco Cirillo. This project is not affiliated with him. Other apps with similar names exist; this is an independent learning project.

## License

[MIT](LICENSE)
