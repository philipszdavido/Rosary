# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Rosary Companion: a SwiftUI + SwiftData iOS app for praying the Rosary and other Catholic prayers, with text-to-speech (AVSpeechSynthesizer), manual/auto-guided modes, and user-created custom prayers. No third-party dependencies (no SPM packages, CocoaPods, or workspace).

Targets in `Rosary.xcodeproj`:
- `Rosary` (iOS 18.2+) — the real app, sources in `Rosary/`.
- `RosaryTests` (Swift Testing) / `RosaryUITests` (XCTest) — placeholder tests only.
- `Rosary for Mac` (+ Tests/UITests, macOS 26.0) — an untouched Xcode template ("Hello, world!"); it does not share code with the iOS target. iOS code imports `UIKit` (e.g. `GlobalSettings`, `Speech.swift`), so it won't compile for macOS as-is.

The project uses file-system synchronized groups: new `.swift` files dropped into `Rosary/` are picked up automatically — no need to edit `project.pbxproj`.

## Commands

```sh
# Build (iOS simulator)
xcodebuild build -project Rosary.xcodeproj -scheme Rosary -destination 'platform=iOS Simulator,name=iPhone 16'

# Run all tests (uses Rosary.xctestplan: RosaryTests + RosaryUITests)
xcodebuild test -project Rosary.xcodeproj -scheme Rosary -destination 'platform=iOS Simulator,name=iPhone 16'

# Run a single test
xcodebuild test -project Rosary.xcodeproj -scheme Rosary -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:RosaryTests/RosaryTests/example
```

Pick an installed simulator with `xcrun simctl list devices available`. There is no linter configured. CI (`.github/workflows/ios.yml`) runs `build-for-testing` / `test-without-building` on the first target of the project on any available iPhone simulator, on push/PR to `main`.

## Architecture

### Prayer model: two parallel representations
- `Prayer` (`types/Types.swift`) — a plain `Codable` struct used by all views. `type: PrayerEnum` drives behavior: `.single` (one text), `.series` (ordered list of prayers), `.rosary` (custom rosary), `.bead` (a prayer counted on a bead — Our Father / Hail Mary inside a rosary sequence).
- SwiftData `@Model`s (`types/PrayerSwiftDataItem.swift`) — `CustomPrayer` (a user-created series/rosary container, `isRosary` flag) owning `[PrayerSwiftDataItem]` (its individual prayer steps). Registered in the `ModelContainer` in `RosaryApp.swift`.
- `extensions/Prayer.swift` converts models → `Prayer`. A `CustomPrayer` becomes a `Prayer` of type `.rosary`/`.series` with empty `data` and the **same `id`**; views later re-fetch its steps by matching `CustomPrayer.id == prayer.id` (see `PrayerData.loadPrayersWithId`, `RosaryView2.loadPrayers`). Preserve this id linkage when creating/editing custom prayers (`PrayerData.save` copies `prayer.id` onto the `CustomPrayer` and each step's id onto its item).

### Built-in content
- Prayer texts are hardcoded `static let` strings on `PrayerData` (`utils/PrayerData.swift`); `PrayerData.prayers` / `quickPrayers` are the built-in lists. Underscore-prefixed variants (`_hailMary`, etc.) are short stubs.
- `RosaryUtils.constructRosary()` builds the standard rosary as a flat `[Prayer]` sequence (opening prayers, 5 decades with mystery titles, 1 Our Father + 10 Hail Marys as `.bead`, closing). Mysteries come from `RosaryMystery` (`utils/MysteryUtils.swift`), chosen by weekday.
- `Rosary/prayers.json` and `utils/JSONUtils.swift` (`decode`, `savePrayers`, `loadPrayers`) are currently unused by the app.

### Playback / speech
- `PrayerSpeaker` (`utils/Speech.swift`) is an `ObservableObject` holding a `prayerQueue` and `currentPrayerIndex`; it speaks the current prayer and, in auto mode, advances on `didFinish`. It publishes `currentWordRange` for word highlighting. When "speak aloud" is off it still synthesizes with volume 0 so highlighting keeps working; `speakMute` is a timer-based alternative.
- `RosarySpeaker` subclasses it and tracks `bead` — the index increments/decrements only when the current prayer's type is `.bead`, so bead UI stays in sync with the flat sequence. Rosary and series views (`RosaryView`, `SeriesPrayerView`) own a `RosarySpeaker`; `SinglePrayerView` owns a `PrayerSpeaker`.
- `RosaryType` (`.none` → user picks `.auto` or `.manual`) selects `AutoBottomBar` vs `ManualBottomBar`.

### Settings
- `GlobalSettings` (`utils/GlobalSettings.swift`) is the single `ObservableObject` injected via `.environmentObject` from `RosaryApp`. Each `@Published` property persists itself to `UserDefaults` in `didSet` (colors archived via `NSKeyedArchiver`). `showTabBar` is the exception — runtime-only, used to hide the tab bar during flows.
- Note: `PrayerSpeaker()` creates its own `GlobalSettings()` to read voice/rate/speakAloud at init; it does not observe later changes to the environment object.

### Navigation
`ContentView` is a `TabView`: Prayers (`PrayersViewV2`), Add Prayer (`AddCustomPrayerView` → single/series/rosary editors), Manage Prayers, Settings. `PrayersViewV2` routes each `Prayer` to `RosaryView2` / `SinglePrayerView` / `SeriesPrayerView` by `type`. Several files have `V2` successors (`PrayersViewV2`, `AddCustomRosaryV2`, `RosaryView2`) — the V2 versions are the ones wired into navigation.
