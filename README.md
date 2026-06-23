# DIY Planner — Bathroom MVP

iOS app for planning bathroom retiles and remodels. Scan your bathroom with an iPhone Pro / iPad Pro (LiDAR), swap materials in 3D, and get an accurate bill of materials.

This repo contains:

- `system-design/diy-planner/` — full system design docs (start here)
- `ios/` — Swift / SwiftUI scaffold of the iOS app
- `ios/project.yml` — XcodeGen spec; generates the `.xcodeproj` on macOS

## Status

This is an early scaffold. It compiles and lays out the architecture from the design doc, but most features are stubbed with `// TODO:` markers showing exactly what to implement.

## Requirements

- macOS 14+ with Xcode 15+
- iPhone Pro 12 / iPad Pro with LiDAR (RoomPlan requires it)
- iOS 17+ deployment target
- [Homebrew](https://brew.sh) for installing XcodeGen

## Quick start (macOS)

```bash
# 1. Install XcodeGen if you don't have it
brew install xcodegen

# 2. Generate the Xcode project
cd ios
xcodegen generate

# 3. Open in Xcode
open DIYPlanner.xcodeproj
```

In Xcode, set the signing team in **Signing & Capabilities** for the `DIYPlanner` target, plug in your iPhone Pro, and run.

## Reading order for the design

1. [`system-design/diy-planner/01-overview.md`](system-design/diy-planner/01-overview.md) — the main doc.
2. [`02-architecture.mmd`](system-design/diy-planner/02-architecture.mmd) — paste into [mermaid.live](https://mermaid.live) to render.
3. [`03-data-flow.mmd`](system-design/diy-planner/03-data-flow.mmd)
4. [`04-entity-model.mmd`](system-design/diy-planner/04-entity-model.mmd)
5. [`05-tech-stack.md`](system-design/diy-planner/05-tech-stack.md)

## Code layout (`ios/DIYPlanner/`)

```
App/                   App entry, app-level state
Features/
  Home/                Project list, "New Project" button
  Capture/             RoomPlan scan flow
  Editor/              3D editor (RealityKit) + material picker
  Bom/                 Bill of materials view
  Export/              PDF + USDZ export
Models/                Codable domain types (Project, Room, Surface, Material, ...)
Services/              SceneStore, CatalogService, ProjectRepository, BomCalculator
Utilities/             Units, formatting, math helpers
Resources/             catalog.json (bundled material catalog)
```

Tests live in `ios/DIYPlannerTests/`. The most important file there is `BomCalculatorTests.swift` — the BoM math is the part of the app users will trust or distrust the app on, so it's tested first.

## Roadmap

| Phase | What |
|---|---|
| **0** | Scaffold (this) — compiles, runs an empty home screen |
| **1** | Wire up RoomPlan capture → save project to Scene Store |
| **2** | Editor: tap surface → pick material → live texture swap |
| **3** | BoM calculator → PDF + USDZ export |
| **4** | Polish, onboarding, TestFlight |

See `system-design/diy-planner/05-tech-stack.md` for time estimates.

## License

MIT — see [LICENSE](LICENSE).
