# Data model: R03-G04-05 — Harmonic Archipelago look

All values are pure Swift, deterministic and never persisted. Ranges are inclusive.

## Shared (VisualCore)

### LookEncoding (VisualCoreMath)

Stateless. `number(_:)` → `%.17g` text (C locale), "nan", "inf", "-inf" for non-finite values; `vector(_:)` → three
numbers joined by one space; `line(_:)` → fields joined by one space plus LF; `digest(_:)` → 64 lowercase hex of the
SHA-256 of the concatenated lines (UTF-8).

### TravellingWave (VisualCoreParameters)

Stateless. `gain(core:wave:length:rhythm:position:beat:period:)` and `maxStep(core:wave:length:rhythm:period:)`
(research D2). Total: degenerate inputs return `core` (gain) or 0 (maxStep).

## Harmonic Archipelago (scene target)

### ArchipelagoLook (one tier)

| Field | Type | Range | Tier 0 / 1 / 2 / 3 |
|---|---|---|---|
| tier | Int | 0 … 3 | 0 / 1 / 2 / 3 |
| light | LitLight | shared | key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35 |
| rimPower | Double | 0.5 … 16 | 2.5 |
| rimIntensity | Double | 0 … 4 | 0.25 |
| membraneCore | Double | 0 … 4 | 1.6 |
| interference | Double | 0 … 1 | 1.0 |
| stormRim | Double | 0 … 1 | 0.5 |
| shimmerLength | Double | 0.05 … 1 | 0.25 |
| shimmerAmplitude | Double | 0 … 0.5 | 0.15 / 0.15 / 0.12 / 0 |
| rhythmAmplitude | Double | 0 … 0.3 | 0.12 / 0.12 / 0.08 / 0.08 |
| beatPeriod | Int | 70 … 700, multiple of 7 | 420 |
| glow | GlowSetting? | shared, softStartAbove 0.26 | (0.55, 0.5, 1.0, 8, 0) / (0.55, 0.5, 0.9, 6, 0) / (0.55, 0.5, 0.8, 4, 1) / nil |

Cross-field rule: shimmerAmplitude + rhythmAmplitude ≤ 0.8. Check order: tier, non-finite numbers in field order,
ranges in field order, the cross-field rule, beat period, then the glow (its error mapped to
`.range(field: "glow.<field>", value:)`).

### ArchipelagoLookError

`tier(Int)`, `range(field: String, value: Double)`, `beatPeriod(Int)`, `interference(bridge: Int)`; `reasonCode` is
`r3-g04.look` for every case.

### ArchipelagoLookTable

`tiers: [ArchipelagoLook]` (4, tier order), `standard` (the values above), `look(tier:)`, `encoded() -> String`
("ha-look 1" line, the shading-constants line, then one line per tier through `LookEncoding.line`), `digest`
(`LookEncoding.digest`).

### ArchipelagoPartClass

`island` (0), `membrane` (1), `stone` (2), `storm` (3); `init(kind: ArchipelagoPartKind)`.

### ArchipelagoInterference

Pure functions (research D5, D6): `lifts(_:bridge:settings:tick:) -> [Int]`, `scale(_:settings:) -> Int` (≥ 4,096),
`values(_:bridge:settings:tick:scale:) -> [Double]`, `membrane(_:values:sides:) throws(ArchipelagoLookError) -> Mesh`,
`island(_:anchor:) -> Mesh`, and `colored(_ snapshot:, level:) -> ArchipelagoColoredScene` (every part with its
coloured mesh, the scale, and per membrane an optional failure reason).

### ArchipelagoMembraneStates

`held: [Bool]` (one per bridge); `init(level:settings:)` from the field (research D7); `allHeld`.

### ArchipelagoShading (twin)

`color(_ class:, role:, normal:, toViewer:, look:, uvx:, uvy:, beat:, held:) -> SIMD3<Double>` (encoded sRGB 0 … 1)
and `linear(…)` before the fit and encode; constants `rockShade` 0.60, `islandCap` 0.26, `membraneAlbedo` 0.12,
`stoneAlbedo` 0.12, `stormAlbedo` 0.05, `stormCap` 0.20, `ghost` (0.32, 0.36, 0.40), `ghostCap` 0.25,
`stormRimColor` (0.5, 0.6, 1.0).

## Harmonic Archipelago (experience target, iOS)

### ArchipelagoLitKey

`kind: ArchipelagoPartKind`, `index: Int` (Hashable, Sendable).

### HarmonicArchipelagoLitDrawing state

Level, setting, tier, beat, Reduce Motion and Reduce Flashing flags; the scene cache; coloured scenes by tick
(≤ 7 for the current setting); membrane states; `LitPartDrawing<ArchipelagoLitKey>`; `EffectScene`; fallback
drawing; `fallbackReason`, `interferenceReason` (Strings, nil when none).

## State transitions

- setting change → states and scale recomputed, coloured scenes cleared, current tick coloured; parts updated.
- beat change → tick may change → coloured scene at the tick (cached) → parts updated; uniforms only otherwise.
- tier change → look and glow graph replaced; snapshot requested at the quality tier (the cache derives the detail tier,
  plan A1).
- build or draw failure → fallback (sticky until `releaseGPU()`).
