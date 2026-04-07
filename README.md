# SlapMac

**SlapMac** is a native macOS utility that listens for physical interaction with your MacBook (taps, slaps, movement cues) and responds with layered audio, screen effects, and optional automations. It runs from the menu bar with no Dock icon, tuned for low latency and a polished SwiftUI experience.

## Features

- **Impact detection** — High-pass filtering, adaptive baseline, MAD spike threshold, optional CUSUM change detection, peak width checks, and configurable cooldown to reduce false triggers from typing or desk bumps.
- **Reactions** — Layered sounds (system or custom), optional screen shake and cumulative crack-style overlay.
- **Personalities & sound packs** — Presets (e.g. Angry, Funny, Anime, Corporate) with different sound layers and reaction styles.
- **Menu bar UI** — Live intensity meter, waveform preview, slap stats, sensitivity and volume controls.
- **Automation** — Shortcuts (`shortcuts run`), shell commands, appearance toggle, Music/Spotify next track (where configured).
- **Extra triggers** — Sleep/wake, AC vs battery changes, strong tilt (optional).
- **Rage mode** — Escalates effective sensitivity after rapid hits.

## Requirements

- macOS **14** or later  
- **Xcode 15+** (tested with Xcode 15 / Swift 5)  
- Apple Silicon MacBook recommended for built-in accelerometer access via HID (see below)

## Motion hardware

`CMMotionManager` is **not** available on macOS. SlapMac reads the laptop IMU through **IOKit HID** (vendor usage page `0xFF00`, usage `3`), consistent with how Apple Silicon MacBooks expose the MEMS sensor. If no matching device is found, the app falls back to a **demo** motion source; you can still test reactions with **⌥⌘S** (Option-Command-S).

> Report layouts and driver behavior can vary by OS and hardware. Validate on your target machines before shipping a production build.

## Building

```bash
cd SlapMac
xcodebuild -scheme SlapMac -configuration Release -destination 'platform=macOS' build
```

Or open `SlapMac/SlapMac.xcodeproj` in Xcode, select the **SlapMac** scheme, and build (⌘B).

### Where is the UI?

SlapMac is a **menu bar app** (`LSUIElement`): there is **no Dock icon** (that is intentional). On launch, a **welcome window** explains where to look. The main controls live behind the **hand icon** in the **top-right of the screen** (menu bar). If the icon is hidden, your menu bar may be full — use the system chevron to reveal overflow icons. Use **Open Settings…** / **Settings…** in the app; those controls use SwiftUI’s `SettingsLink` (required on current macOS — do not use legacy `showSettingsWindow:`). To open SlapMac at login, use **System Settings → General → Login Items & Extensions** (not inside SlapMac’s settings).

## Project layout

| Area | Description |
|------|-------------|
| `Core/` | Motion sampling, detection DSP, audio, reactions, settings, app view model |
| `Models/` | Impact types, personalities |
| `Features/` | Stats, triggers, system monitors, rage mode |
| `UI/` | Menu bar panel, onboarding, settings, meters, overlays |

## Privacy

No microphone requirement for core motion. Custom sounds are stored under **Application Support** when imported. Review entitlements in `SlapMac.entitlements` before App Store distribution (sandboxing will require adjustments).

## License

See [LICENSE](LICENSE).

## Contributing

Issues and pull requests are welcome. Please keep changes focused and match existing Swift style. For behavior changes to detection, include notes on the Mac model and macOS version tested.
