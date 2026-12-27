# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Rosary Companion: a SwiftUI + SwiftData iOS app for praying the Rosary and other Catholic prayers, with text-to-speech (AVSpeechSynthesizer), manual/auto-guided modes, and user-created custom prayers. No third-party dependencies (no SPM packages, CocoaPods, or workspace).

Targets in `Rosary.xcodeproj`:
- `Rosary` (iOS 18.2+) — the real app, sources in `Rosary/`.
- `RosaryTests` (Swift Testing) / `RosaryUITests` (XCTest).
- `Rosary for Mac` (+ Tests/UITests, macOS 26.0) — an untouched Xcode template ("Hello, world!"); it does not share code with the iOS target. iOS code imports `UIKit` (e.g. `Theme.swift`, `AppSettings.swift`), so it won't compile for macOS as-is.

The project uses file-system synchronized groups: new `.swift` files dropped into `Rosary/` are picked up automatically — no need to edit `project.pbxproj`.

## Commands

```sh
# Build (iOS simulator)
xcodebuild build -project Rosary.xcodeproj -scheme Rosary -destination 'platform=iOS Simulator,name=iPhone 16'

# Run all tests (uses Rosary.xctestplan: RosaryTests + RosaryUITests)
xcodebuild test -project Rosary.xcodeproj -scheme Rosary -destination 'platform=iOS Simulator,name=iPhone 16'

# Run a single test
xcodebuild test -project Rosary.xcodeproj -scheme Rosary -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:RosaryTests/BeadMapTests
```

Pick an installed simulator with `xcrun simctl list devices available`. There is no linter configured. CI (`.github/workflows/ios.yml`) runs `build-for-testing` / `test-without-building` on the first target of the project on any available iPhone simulator, on push/PR to `main`.

## Architecture

Folders under `Rosary/`: `DesignSystem/` (look & feel), `Content/` (built-in texts), `Services/` (settings, speech, persistence), `Features/<Screen>/` (views), `types/` (models).

### Design system
Monochrome editorial style (from `images/design.jpg`). `DesignSystem/Theme.swift` defines adaptive colors (`.ink`, `.paper`, `.mist`, `.inkSecondary`, `.hairline`) and `Font.serif(_:)` (New York, Dynamic-Type scaled). `Artwork.swift` draws `Blob`, `DotGrid`, `Hatch` and composed `EditorialArt` with `Shape`/`Canvas` (single draw call each). `Components.swift`: `.primary`/`.secondary` button styles, `SquareCheck`, `ReaderHeader` ("Step x/y" · bookmark · menu), `Chip`, `EditorialEmptyState`, `.toast(_:)`. Sheets must set `.tint(Color.ink)` themselves (they don't inherit the TabView tint).

### Prayer model
- `Prayer` (`types/Types.swift`): plain struct used by all views. `type: PrayerEnum` — `.single`, `.series`, `.rosary`, `.bead` (counted on a bead). Optional `caption` (e.g. mystery fruit/scripture; not persisted).
- SwiftData (`types/PrayerSwiftDataItem.swift`) — **schema unchanged from v1, keep it that way without a migration plan**: a custom single prayer is a `PrayerSwiftDataItem` with `customPrayer == nil`; a series/rosary is a `CustomPrayer` (`isRosary`) owning `PrayerSwiftDataItem`s. The relationship has no cascade rule and the array is unordered: always go through `PrayerStore` (`Services/PrayerStore.swift`), which writes `orderIndex`, sorts on read, and deletes child items explicitly. Lists sort by `orderIndex` descending (new items get max+1).
- The composer edits a `PrayerDraft` value (`DraftStep`s); nothing touches SwiftData until `PrayerStore.save`, which preserves the stored id when editing.

### Built-in content
`Content/PrayerText+*.swift` hold traditional, public-domain texts (keep files small). `PrayerLibrary.all` is the catalogue (`LibraryEntry` with `.text` or `.steps`, slug-based stable ids via `UUID.stable`). `PrayerSeries` builds guided series (Angelus, Divine Mercy Chaplet, routines). `Content/Rosary.swift`: `MysterySet` (weekday assignment, mysteries with fruit/scripture) and `RosaryBuilder` (opening 7 steps, 5 × [mystery, Our Father, 10 Hail Marys, Glory Be, Fatima], closing 3 = 80 steps, 59 beads).

### Reader & speech
- Routes: `PrayerRoute` (`.library(slug)`, `.rosary(MysterySet)`, `.customSeries(id)`, `.customSingle(id)`) → `ReaderDestination` resolves a `ReaderSession` → `ReaderView`. Every tab's `NavigationStack` registers `navigationDestination(for: PrayerRoute.self)`.
- `ReaderView` is the single reader: one step = dot-grid layout; many steps = blob header, `BeadStrip`, prev / play / NEXT STEP. `BeadMap` precomputes bead runs once per session.
- `PrayerPlayer` (`Services/PrayerPlayer.swift`) is `@MainActor @Observable`: steps, `index`, `status`, `wordRange`. Only `HighlightedPrayerText` reads `wordRange`, so per-word updates don't re-render the screen — keep it that way. Playing reads continuously; jumping while playing keeps reading. Silent mode synthesises at volume 0 so highlighting still works. Utterance callbacks are matched by identity to ignore stale ones.

### Settings & favourites
`AppSettings` (`Services/AppSettings.swift`) is `@Observable`, injected with `.environment(settings)` and read via `@Environment(AppSettings.self)`. Each property persists to `UserDefaults` in `didSet` (missing keys fall back to defaults via `object(forKey:)`). Favourites are string keys: `builtin:<slug>`, `rosary`, `custom:<uuid>`.

### Navigation
`ContentView` tabs: Today (`HomeView`), Library, My Prayers, Settings. One app-wide composer sheet (`ComposerSheet`, driven by `ComposerStart`: `.new(kind?)`, `.template`, `.edit(draft)`) is presented from `ContentView`; screens set the `composer` binding. The composer blocks swipe-dismiss while dirty and confirms before discarding.

### Tests
`RosaryTests` (Swift Testing): rosary structure, weekday mysteries, library consistency, `BeadMap`, draft validation, `PrayerStore` round-trips on an in-memory container. `RosaryUITests`: smoke flows (rosary, library, compose); set `TEST_RUNNER_SCREENSHOT_DIR=<dir>` to save screenshots. Buttons using `.textCase(.uppercase)` expose uppercased accessibility labels — query them case-insensitively.
