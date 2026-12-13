# Magic Touch

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

One-handed browser-tab gestures for the Magic Mouse and trackpad on macOS.
A small menu-bar app, written in Swift.

<p align="center">
  <a href="media/magic-touch.mp4">
    <img src="media/demo.gif" width="800"
         alt="Closing a tab today means steering the cursor up to a tiny ✕ or leaving the trackpad for ⌘W; with Magic Touch the hand stays on the trackpad: rest a finger and tap beside it to switch tabs, slide two fingers down to close one">
  </a>
  <br>
  <a href="media/magic-touch.mp4"><b>▶ Watch with sound</b></a> · 33 s
</p>

| Action | Trackpad | Magic Mouse |
|---|---|---|
| Previous tab | Rest a finger, tap another to its left | Rest middle, tap index to its left |
| Next tab | Rest a finger, tap another to its right | Rest index, tap middle to its right |
| Close tab (⌘W) | Rest index, slide middle + ring down | Swipe index + middle down together |

Only fires when Safari, Firefox, Chrome, Edge, Arc, Brave, Opera, Vivaldi or Zen is frontmost.
Elsewhere, touches behave normally.
On the trackpad, the "resting" index for the close gesture is simply the finger that stays
put (within 5 mm) while the other two slide; it can land at the same time as them. The
slide needs 7 mm of travel within 0.6 s and may be up to ~50° off vertical (for a hand
resting at an angle). The sliding fingers must be, on average, right of the resting finger,
and the nearer one must start within 45 mm of it; a resting thumb during a two-finger
scroll can therefore occasionally be mistaken for this gesture.

## Requirements

- macOS 13 Ventura or later
- Swift 6 toolchain (Xcode 16 or later, or the Command Line Tools)
- A built-in or Magic trackpad, and/or a Magic Mouse

> [!IMPORTANT]
> Magic Touch reads raw finger positions through Apple's **private**
> `MultitouchSupport.framework` (loaded at runtime with `dlopen`). This is the same
> approach used by other macOS gesture tools, but private APIs are undocumented and can
> change or break with any macOS update. The app cannot be distributed on the Mac App Store.

## Install the app

```sh
./scripts/build-app.sh --install   # builds, signs, copies to /Applications, launches
```

A hand icon appears in the menu bar: toggle on/off, see connected devices, open
**Settings…** (devices, tap speed, resting delay, side distance, browser list) and
**Open at Login**. The first launch asks for Accessibility permission for *Magic Touch*.

`build-app.sh` signs with the first Apple Development or Developer ID certificate in your
keychain (override with `SIGN_IDENTITY="…"`), and falls back to ad-hoc signing. With an
ad-hoc signature macOS treats each rebuild as a new app, so you will have to grant
Accessibility permission again after every rebuild.

| Menu-bar icon | Meaning |
|---|---|
| ✋ tap | on |
| ← / → | just switched tab |
| ✋ slash | off |
| ⚠️ | Accessibility permission missing |

## Developer CLI

```sh
swift build
.build/debug/mtprobe touches    # phase 1: see your fingers (mm)
.build/debug/mtprobe gestures   # phase 2: see detected taps, no keystrokes
.build/debug/mtprobe live       # phase 3: actually switch tabs
swift test                      # recognizer unit tests
```

`live` needs Accessibility permission for your terminal app
(System Settings → Privacy & Security → Accessibility).

## Architecture

```
MultitouchListener ─▶ GestureEngine (per device) ─▶ GestureCatalog ─▶ ActionScope ─▶ ActionPerformer
  (raw frames, mm)     ContactTracker + detectors     gesture → action   frontmost app    keystroke
```

| Target | Role | System deps |
|---|---|---|
| `CMultitouch` | C shim that `dlopen`s the private `MultitouchSupport.framework` | yes |
| `GestureKit` | `ContactTracker` (finger history) + `GestureDetector`s (`RestTapDetector`, `RestSlideDetector`) combined by `GestureEngine`. Emits `GestureID`s, knows nothing about actions | **none**: fully unit-tested |
| `MagicTouchCore` | `Action` (what + scope), `GestureCatalog` (bindings + per-device profiles), `SystemActionPerformer` + layout-aware `KeyboardShortcut`, listener, device watcher | yes |
| `MagicTouchApp` | Menu-bar app; settings UI is generated from the catalog | yes |
| `mtprobe` | Developer CLI (`touches`, `gestures`, `live`, `--debug`) | yes |

### Adding a gesture

1. **New action?** Add a case to `Action` (title, symbol, scope) and its shortcut in `SystemActionPerformer`.
2. **New gesture shape?** Write a `GestureDetector` in GestureKit with tests; otherwise reuse
   `RestTapDetector` / `RestSlideDetector` with different parameters.
3. Add the detector to `GestureCatalog.profile(for:)` and a `GestureBinding` per device.

The settings window, enable/disable toggles and catalog consistency tests pick it up automatically.

## Roadmap

- [x] 1. Raw touch probe
- [x] 2. Gesture recognizer + tests
- [x] 3. Browser filter + tab switching
- [x] 4. Menu-bar app (toggle, browser list, sensitivity, launch at login, device hot-plug)
- [x] Close tab gesture
- [ ] More gestures: refresh, reopen tab, open link in new tab, window, Spaces, letters
- [ ] 5. Click suppression, onboarding, Developer ID signing + notarization

## Privacy

Magic Touch makes no network connections. Touch data is processed in memory and never
stored; the only thing it does with it is send a keyboard shortcut (⌘W, tab switching)
to the frontmost browser. Accessibility permission is needed only to send those
keystrokes.

## Contributing

Issues and pull requests are welcome. Gesture logic lives in `GestureKit`, which has no
system dependencies, so most changes can be covered by unit tests (`swift test`). When a
gesture misfires, `mtprobe gestures --debug` prints why each attempt was or wasn't
recognised; including that output in an issue helps a lot.

## License

[MIT](LICENSE) © 2026 davedega.

Not affiliated with or endorsed by Apple. Magic Mouse and Magic Trackpad are trademarks
of Apple Inc.
