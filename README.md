# PomoBar

A tiny, native macOS menu bar timer for the Pomodoro Technique. Your focus countdown sits next to the clock, visible on top of whatever you're working on, and costs your Mac almost nothing.

> **Status:** in development, currently at **Step 6: final README with real measurements**. This is a *build to learn* project: I'm using it to learn Swift and native macOS development, and to replace the phone app I use for Pomodoro sessions today. See the [progress timeline](#progress).

## Why

I've been running Pomodoro sessions on my phone, which means picking up the phone every time I want to check the timer. I wanted the countdown right on my Mac's menu bar, always visible, without installing a heavy app on a machine that's already short on RAM and disk space.

There are plenty of menu bar Pomodoro timers out there. This one is mine, built from scratch to understand how a native macOS app works, with a hard focus on staying lightweight.

## Features (MVP)

- 25-minute focus sessions and 5-minute breaks, alternating.
- Live `mm:ss` countdown in the menu bar, with an icon for the current phase.
- Play / pause, reset and skip from the menu.
- Counter of completed focus sessions.
- Native notification and a short sound when a phase ends.
- No Dock icon, no main window.
- Keeps accurate time when the Mac sleeps.

**Out of scope on purpose:** task lists, statistics, accounts, sync, cloud. It's a timer.

## Lightweight by design

| Metric | Target |
|---|---|
| Memory | < 30 MB |
| CPU while paused | ~0% |
| CPU while running | < 1% on average |
| App size | < 5 MB |
| Third-party dependencies | 0 |

Real measurements will replace these targets once the first version is built.

## Tech

- **Swift + SwiftUI**, using `MenuBarExtra` (macOS 13 Ventura or later).
- **Swift Package Manager only. No Xcode.** The app is built with Apple's Command Line Tools and a small shell script that packages the binary into a `.app` bundle.
- The remaining time is derived from an end date instead of a decrementing counter, so it never drifts and survives sleep.
- A single 1-second timer that only exists while the countdown is running, with tolerance set so macOS can coalesce wakeups.

## Build and install

Coming with the first working version. It will look roughly like this:

```bash
git clone https://github.com/douglasjtds/PomoBar.git
cd PomoBar
./scripts/install.sh
```

Requirements: macOS 13+ and the Xcode Command Line Tools (`xcode-select --install`). The full Xcode app is not needed.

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
- [ ] **Step 6:** final README with real measurements *(current)*
- [ ] **Step 7:** write-up of the journey

## Roadmap

After the MVP, maybe:

- Long break (15 min) every 4 sessions.
- Configurable durations.
- Launch at login.
- Global keyboard shortcut for play/pause.

## A note on the name

"Pomodoro" and "Pomodoro Technique" are registered trademarks of Francesco Cirillo. This project is not affiliated with him. Other apps with similar names exist; this is an independent learning project.

## License

[MIT](LICENSE)
