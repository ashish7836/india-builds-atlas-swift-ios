# India Builds Atlas — native SwiftUI

A native **SwiftUI** rebuild of the India Builds Atlas app, matching the Android (Jetpack Compose)
version screen for screen: same five tabs, same layout, same colours, typography, motion and data.

- **Bundle ID:** `com.indiabuilds.atlas`
- **Deployment target:** iOS 16.0+
- **Language / UI:** Swift 5 + SwiftUI (no third-party dependencies)
- **Data:** bundled JSON — 1,313 projects, 48 sectors, 34 programmes, 33 partnerships,
  225 places, 36 state polygons, fully offline

---

## Which repository holds what

| Repository | Contents |
|---|---|
| **`india-builds-atlas-swift-ios`** ← this one | The **native SwiftUI** app. All Swift code lives here and nowhere else — no Kotlin. |
| [`india-builds-atlas-cmm`](https://github.com/ashish7836/india-builds-atlas-cmm) | The **Compose Multiplatform** project: the same UI written in Kotlin/Compose for iOS + desktop, plus the Android APK |
| [`india-builds-claude-android`](https://github.com/ashish7836/india-builds-claude-android) | The **Android** app (Jetpack Compose) this one mirrors |

Two independent iOS implementations of the same app exist: this SwiftUI one, and the Compose
Multiplatform one in `india-builds-atlas-cmm`. They are kept in separate repositories so neither
mixes into the other.

**Status: written, never compiled.** No Swift toolchain, Xcode or iOS SDK was available on the
machine that produced this code — see §4 for what to expect on the first build.

---

## 1. Layout

```
swiftui/
├── IndiaBuildsAtlas.xcodeproj/
│   ├── project.pbxproj
│   └── xcshareddata/xcschemes/IndiaBuildsAtlas.xcscheme
└── IndiaBuildsAtlas/
    ├── IndiaBuildsAtlasApp.swift   @main, injects the store, sets the colour scheme
    ├── Models.swift                Status, Sector, Project, Programme, Partner, Place, GeoState, Atlas + projection maths
    ├── AtlasLoader.swift           Codable decoding of the three bundled JSON files
    ├── AtlasStore.swift            ObservableObject: loading, filters, search, density, nearby, theme
    ├── Collections.swift           Explore collections and tiles
    ├── Theme.swift                 dark/light palettes, typography scale, environment keys
    ├── Common.swift                GlassCard, pills, donut, project card, count-up, entrance/bounce animations
    ├── AtlasRootView.swift         shell: aurora background, top bar, floating pill nav, loading screen
    ├── HomeView.swift              hero, search, stat tiles, donut, collections, sectors, states
    ├── ExploreView.swift           tiles, collection detail, global deals, national programmes
    ├── ProjectsView.swift          search + status/type filters + list
    ├── MapView.swift               Canvas map: pan/zoom/fit, clusters, routes, density, labels, pick carousel
    ├── Sheets.swift                project detail sheet, filter sheet, mini map, FlowLayout
    ├── MoreView.swift              theme toggle, what is inside, legend, about
    ├── Info.plist
    └── Resources/
        ├── atlas_all.json          440 KB — 1,313 projects
        ├── india_geo.json           72 KB — 36 state polygons
        └── places.json              17 KB — 225 places
```

---

## 2. Build and run

Needs macOS with Xcode 15+. No other setup, no package dependencies.

```bash
open IndiaBuildsAtlas.xcodeproj
```

Select the `IndiaBuildsAtlas` target → **Signing & Capabilities** → choose your Team → **Run** (⌘R).

Command line:

```bash
xcodebuild -project IndiaBuildsAtlas.xcodeproj -scheme IndiaBuildsAtlas \
  -sdk iphonesimulator -configuration Debug build
```

To make an installable `.ipa`: **Product → Archive**, then Organizer → **Distribute App → Ad Hoc / Development → Export**.

---

## 3. Screen-by-screen mapping to the Android app

| Android (Compose) | SwiftUI |
|---|---|
| `AtlasApp.kt` — aurora background, top bar, floating nav | `AtlasRootView.swift` |
| `HomeScreen.kt` | `HomeView.swift` |
| `ExploreScreen.kt` — tiles, `CollectionScreen`, `PartnersScreen`, `ProgrammesScreen` | `ExploreView.swift` |
| `ProjectsScreen.kt` | `ProjectsView.swift` |
| `MapScreen.kt` — Canvas map, clusters, routes, density, labels | `MapView.swift` |
| `MoreScreen.kt` | `MoreView.swift` |
| `Sheets.kt` — `DetailSheet`, `FilterSheet`, `MiniMap` | `Sheets.swift` |
| `Common.kt` — `GlassCard`, `Pill`, `FilterPill`, `Donut`, `ProjectCard`, `entrance`, `bounceClick` | `Common.swift` |
| `Theme.kt` — dark/light schemes, `AppTypography` | `Theme.swift` |
| `Models.kt`, `Geo.kt`, `Collections.kt` | `Models.swift`, `Collections.swift` |
| `AtlasViewModel.kt` | `AtlasStore.swift` (ObservableObject) |
| `org.json` asset loading | `AtlasLoader.swift` (Codable) |
| `android.graphics.Paint` map labels | `Canvas` + `context.draw(Text…)` |
| `geo:` intent / `Intent.ACTION_SEND` | Apple Maps URL / `ShareLink` |

Kept identical: the palette (dark `#07090D` background, saffron `#FF9F43` primary, per-status colours),
the type scale (56/44/28/22/20/16/14 pt with matching weights), card radii, the aurora backdrop, the
floating pill navigation with its badge, the count-up numbers, donut, bars, entrance stagger, spring
press feedback, and the map maths (same linear projection, cluster grid, dash patterns and density
shading).

---

## 4. Verification

**Not compiled.** The environment that produced this code is Linux with no Swift toolchain, no Xcode
and no iOS SDK, so none of it has been type-checked, built or run. What was checked is structural
only: brace/parenthesis balance in all 14 files, the Xcode project file and scheme parse as valid,
the JSON resources are the same files the Android app ships.

**Expect to fix compile errors on the first build.** The likely spots, in order:

1. `Canvas` / `GraphicsContext` calls in `MapView.swift` and `Sheets.swift` (MiniMap).
2. Gesture composition in `MapView.swift` — `MagnificationGesture`, `SpatialTapGesture` and the
   double-tap recogniser interacting.
3. `ShareLink` and `NavigationStack` in `Sheets.swift` (iOS 16 APIs).
4. `@MainActor` isolation of `AtlasStore` with the background loading in `AtlasStore.load()`.
5. `FlowLayout` conformance to the `Layout` protocol.

The UI has not been compared against the Android build on a device — "exactly the same" here means the
same structure, tokens and behaviour translated one-to-one, not pixel-verified.

---

## 5. Data

Bundled snapshot dated **15 December 2026**. No network access: the map is drawn from
`india_geo.json`, there are no tile requests and no API calls. Statuses and figures can change —
verify with official sources before relying on them.
