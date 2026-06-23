# Tech Stack Recommendations

| Layer | Technology | Why |
|---|---|---|
| App framework | **Swift 5.10 + SwiftUI** | Native iOS, best AR integration, modern declarative UI |
| Capture | **Apple RoomPlan** + ARKit | Parametric room scans with metric scale for free; built for exactly this use case |
| 3D rendering | **RealityKit 2** | Apple's modern engine; native USDZ; AR + non-AR views from one scene graph |
| Local DB | **SQLite via GRDB.swift** | Lightweight, type-safe Swift wrapper; far better than raw SQLite or Core Data for a small app |
| File format | **USDZ** (geometry) + JSON (metadata) | USDZ is Apple's AR format and is shareable everywhere; JSON keeps logic debuggable |
| PDF export | **PDFKit** | Built-in, fine for one-page quotes |
| Networking (v1.1) | **URLSession + async/await** | No need for Alamofire |
| Backend (v1.1) | **Supabase** (self-hostable Postgres + Auth + Storage) | Open-source, free tier, RLS for clean per-user isolation, can self-host later |
| CDN for catalog | **Cloudflare R2** | Cheap, S3-compatible, no egress fees |
| Crash + perf | **Sentry** | Open-source, generous free tier |
| Analytics (optional) | **PostHog** | Open-source, self-hostable, privacy-friendly |
| Project generation | **XcodeGen** | Define Xcode project in YAML; keeps the repo clean |
| CI | **GitHub Actions + Xcode Cloud** | Free for small projects |

## Alternatives Considered

### SceneKit vs RealityKit

SceneKit is older and more flexible (you can write GLSL shaders, fine-grained scene-graph control). RealityKit's tighter ARKit integration and first-class USDZ matter more for this app — and for an MVP, "less rope" is a feature.

### Custom photogrammetry vs RoomPlan

Rolling your own (COLMAP, Gaussian Splatting) gives prettier visuals but solves the wrong problem. RoomPlan gives you *semantic* walls and fixtures, which is what you need to swap materials. Save photogrammetry for the outdoor v2.

### Firebase vs Supabase

Firebase is slicker out of the box but ties you to Google, has analytics defaults that hurt user privacy, and Firestore's data model is awkward for relational catalog data. Supabase wins on portability and you can self-host later.

### Three.js / WebXR

Tempting for cross-platform, but you'd lose LiDAR's free metric scale and rebuild a lot of what ARKit gives you. Wait until you ship iOS.

### Core Data vs GRDB

Core Data is Apple's official ORM but its concurrency model is a footgun and migrations are painful. GRDB is simpler, type-safe, plays well with Codable, and supports observation natively.

### Tuist vs XcodeGen

Both generate Xcode projects from a spec. XcodeGen is YAML and simpler. Tuist is Swift and more powerful for multi-module workspaces. For an MVP, XcodeGen wins.

## Suggested Learning Path (~2 weekends, for someone new to AR/3D)

1. Apple's **RoomPlan sample app** — clone, run, scan your own bathroom. You'll see immediately what RoomPlan gives you.
2. Apple's **"Building an Immersive Experience with RealityKit"** session from WWDC.
3. Walk through one **Three.js** PBR tutorial (concepts transfer to RealityKit).
4. Then start the MVP.

## Realistic Timeline (solo dev, nights/weekends)

| Milestone | Calendar time |
|---|---|
| Phase 0: Scan + display a room | 1–2 weeks |
| Phase 1: Tap surface → swap material → re-tile with real dimensions | 2–3 weeks |
| Phase 2: BoM math + PDF/USDZ export | 1–2 weeks |
| Phase 3: Polish, onboarding, App Store submission | 2–3 weeks |
| **Total to first TestFlight** | **6–10 weeks** |
