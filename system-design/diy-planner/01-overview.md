# DIY Bathroom Planner — System Design (MVP)

## 1. Overview

A consumer iOS app that lets a homeowner scan their bathroom with an iPhone Pro / iPad Pro (LiDAR), get a metrically accurate 3D model of the room, and experiment with new tiles, paint, fixtures, and finishes. The output is a believable 3D preview plus a precise bill of materials (tile count, grout, paint cans, etc.) the user can take to a contractor or hardware store.

The MVP is deliberately narrow: **indoor bathrooms only**, **iOS only**, **LiDAR required**. This trades reach for shipping speed and accuracy, because LiDAR + Apple's RoomPlan API solve the two hardest problems (reconstruction + scale) for free.

## 2. Requirements

### Functional Requirements

- Scan a bathroom by walking around it with the phone; show live coverage guidance.
- Produce a 3D model with floors, walls, ceiling, fixtures (toilet, sink, bathtub, vanity) labeled and dimensioned.
- Let the user tap any surface and choose:
  - A tile pattern (with real tile dimensions and grout width)
  - A paint color
  - A simple material override (e.g., "marble", "wood-look LVT")
- Compute a bill of materials with quantity, waste factor, and rough cost.
- Save projects locally; sync optionally to the cloud.
- Export an AR preview (USDZ) and a shareable PDF quote.

### Non-Functional Requirements

- **Accuracy**: surface dimensions within ±2 cm (LiDAR's realistic tolerance).
- **Latency**: surface re-texturing feels instant (<100 ms).
- **Offline-first**: scanning, editing, and BoM work with no network.
- **Privacy**: room scans never leave the device unless the user opts in to cloud sync; encrypted at rest and in transit.
- **Cost to run (v1)**: < $50/mo at low user counts. No GPU servers in MVP.

### Assumptions

- iOS 17+ (RoomPlan requires it).
- Hardware: iPhone Pro 12 or newer, or iPad Pro with LiDAR.
- Single-user app — no collaboration in v1.
- US market first; imperial + metric toggle. Regional pricing data is a stretch goal.
- No real e-commerce / checkout in v1 — just BoM export.

### Explicitly out of scope for v1

- Outdoor / paving scenarios
- Android, web
- Object replacement (swap one toilet for another from a catalog) — preview by hiding only
- Photoreal global illumination
- Contractor marketplace

## 3. High-Level Architecture

Because this is a single-user mobile MVP, the right shape is a **modular monolith on the device** with a thin optional cloud backend. No microservices, no message broker, no Kubernetes. See `02-architecture.mmd` for the diagram.

The app is structured around five internal modules that exchange typed Swift values:

1. **Capture** — drives RoomPlan and produces a `CapturedRoom`.
2. **Scene Store** — persists projects (USDZ + JSON metadata) on disk.
3. **Catalog** — provides typed material records (tiles, paints, finishes).
4. **Editor** — renders the room in RealityKit and applies materials.
5. **BoM Calculator** — pure-Swift logic that turns surfaces + assignments into a quote.
6. **Export** — produces USDZ AR previews and PDF quotes.

A thin **Cloud Backend** (Supabase) is added in v1.1 for account-based project sync and over-the-air catalog updates, but the v1.0 app works fully offline.

## 4. Component Breakdown

### 4.1 Capture Module

- **Purpose**: drive a `RoomCaptureSession` (Apple RoomPlan), give live guidance ("scan that corner"), and emit a `CapturedRoom` object.
- **Inputs**: live ARKit frames, LiDAR depth, user gestures.
- **Outputs**: `CapturedRoom` (parametric walls/floors/openings/objects) + a USDZ mesh + a coverage-quality score.
- **Key decisions**:
  - Use **RoomPlan**, not raw ARKit scene mesh, because it returns *parametric* surfaces — walls are rectangles with dimensions, not arbitrary triangle soup. That makes "apply a tile pattern to this wall" trivial.
  - Capture session is single-room. Multi-room is post-MVP.

### 4.2 Scene Store

- **Purpose**: source of truth for a "project" — geometry, surface assignments, and metadata.
- **Inputs**: `CapturedRoom` from capture, user edits from editor.
- **Outputs**: a `Project` document (one folder per project) containing:
  - `room.usdz` — the captured geometry
  - `room.json` — RoomPlan's structured output (walls, openings, objects with dimensions)
  - `assignments.json` — `{ surfaceId → materialId + parameters }`
  - `thumbnail.png`
- **Key decisions**: filesystem-backed, not heavy DB. SQLite indexes projects for the home screen but the project payload is files (easier to sync, version, and debug).

### 4.3 Material Catalog

- **Purpose**: the library of tiles, paints, and finishes the user can choose from.
- **Inputs**: a bundled JSON catalog (v1); optionally refreshed from CDN.
- **Outputs**: typed material records.
- **Key decisions**: ship ~30 curated materials in v1 (10 floor tiles, 10 wall tiles, 10 paints). Catalog quality matters more than quantity for an MVP.

### 4.4 Editor Module

- **Purpose**: render the room in 3D, accept surface taps, swap materials, recompute UVs at real-world scale.
- **Inputs**: scene from Scene Store, materials from Catalog, user input.
- **Outputs**: updated `assignments.json`, live preview.
- **Key decisions**:
  - Render with **RealityKit** (not SceneKit, not Three.js). It's Apple's modern engine, integrates with ARKit, and ships USDZ natively.
  - Tile UVs are computed at real-world scale: `uv = worldPosition / tileSize`. This is the only way "12×24" tiles look like 12×24 tiles, not stretched textures.
  - Provide both an "in-room AR" view (looking through the camera) and a "doll-house" orbit view.

### 4.5 BoM Calculator

- **Purpose**: turn `surface area + material spec` into "buy this many boxes, this much grout, this many paint cans".
- **Inputs**: surface dimensions, assigned materials, waste factor (default 10%, user-adjustable).
- **Outputs**: structured BoM with line items, totals, and cost (if catalog has prices).
- **Key decisions**: pure Swift, fully unit-testable, no rendering dependency. This is the *trustworthy* part of the app — invest in tests.

### 4.6 Export Module

- **Purpose**: generate (a) a USDZ AR preview the user can open in Messages / Quick Look, (b) a PDF quote with measurements + BoM, (c) a JSON dump for power users.
- **Inputs**: scene + assignments + BoM.
- **Outputs**: shareable files via `UIActivityViewController`.

### 4.7 Cloud Backend (v1.1, optional)

- Only needed for: account-based project sync, catalog updates without app releases.
- **Recommended stack**: **Supabase** (open-source Postgres + Auth + Storage). Self-hostable later, very low MVP cost, RLS for per-user data isolation.
- Skip entirely for v1.0 if you want to ship faster.

## 5. Data Flow

See `03-data-flow.mmd` for the three primary flows:

1. **Capture → Project**: user scans → RoomPlan emits `CapturedRoom` → Scene Store persists.
2. **Material assignment → BoM**: user taps a surface → picks material → Editor applies it → BoM recomputes.
3. **Export**: user shares → Export module bakes USDZ / renders PDF.

## 6. Security & Privacy

- **On-device by default**: room scans never upload unless the user explicitly enables cloud sync. Make this obvious in the UI.
- **Encryption at rest**: SQLite + project files live in the app's sandboxed Documents directory, encrypted by iOS when the device is locked (`NSFileProtectionComplete`).
- **Cloud sync (when enabled)**:
  - Auth: Supabase Auth (email + Sign in with Apple).
  - Authorization: Postgres Row-Level Security keyed on `auth.uid()`.
  - Storage: Supabase Storage buckets with per-user prefixes.
  - All transport over TLS.
- **No third-party SDKs slurping data**: avoid Firebase Analytics. Use PostHog or skip analytics in v1.
- **Privacy nutrition label** (Apple): be honest about Camera + LiDAR usage. Declare "Photos and Videos: not collected" if you stay on-device.
- **No HIPAA / GDPR-heavy concerns**, but if you ship in the EU, include a privacy policy and a "delete my data" button (clears local + cloud storage).

## 7. Scalability & Reliability

- **Single-user scaling**: All hot work is on-device. The cloud backend only stores small JSON + USDZ files (a few MB per project). Supabase free tier handles thousands of users.
- **Catalog updates**: ship via CDN (Cloudflare R2) with a `catalog.json` versioned by hash. App caches locally; refresh weekly.
- **Failure modes**:
  - Scan interrupted → autosave partial `CapturedRoom`, allow resume.
  - Sync conflict → last-write-wins on whole project; show a warning if the cloud version is newer.
  - Material missing (deleted from catalog) → preserve assignment, show "material no longer available" in BoM.
- **Crash reporting**: Sentry (open-source self-hostable, generous free tier).

## 8. Open Questions

1. **Material catalog sourcing.** Do you handcraft 30 PBR textures (~1–2 weeks) or partner with a brand (Daltile, Floor & Decor) for a real catalog with SKUs and pricing?
2. **Pricing data.** Hardcoded MSRP is fine for v1, but if accuracy matters you'll want either user-entered prices or a scraper for a hardware-store site.
3. **Object replacement strategy.** For v2, do you procedurally remove the existing toilet (hard — inpainting) or just visually overlay a new one? The latter is much simpler and usually enough.
4. **Lighting consistency.** Tile previews in the captured environment will inherit the scan's lighting. Do you (a) ship and accept this, (b) extract an environment map and relight, or (c) only show the swapped material in a clean "doll-house" view?
5. **Monetization.** Free + paid catalog tiers? One-time purchase? Per-project export fee? Shapes some architectural choices (e.g., StoreKit integration timing).
6. **Beta strategy.** TestFlight with 20 actual DIYers in week 4 will teach you more than any architecture decision. Plan for it.
