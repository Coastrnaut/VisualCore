# Implementation Plan: R03-G06-05 — Gradient Locksmith: GLSL lighting and post-processing visual signature

**Branch**: `r03-g06-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces go into VisualCore first; the game adds only what is its own.
Lighting (`LitShading`, `vc/lighting.glsl`), the surface terms (`SurfaceShading`, `vc/surface.glsl`: rim and thin
film), the hue wheel (`HueWheel`, `vc/hue.glsl`), the travelling wave (`TravellingWave`, `vc/wave.glsl`), the radial
backdrop (`RadialGradient`, `vc/radial.glsl`), the look encoding (`LookEncoding`), the governor (`FrameTimeGovernor`),
the glow setting (`GlowSetting`), the keyed lit part drawing and its lifecycle (`LitPartDrawing`,
`LitProgramUniforms`, `LitDrawingLifecycle`), `EffectScene.glowWrapped` and the test kits (`FlashCounter`,
`ParityRun`, `StillProbe`, `HueReading`, `ProjectedCoverage.glowBand`) are used unchanged.

- **VisualCore (pure):** `VisualCoreScenes/VertexCode.swift` — the per-vertex part code in uv.x of a mesh copy
  (encode by runs, decode, the capped-tube arc fix; research D1), lifted from Color Alchemy Spires' private copy.
- **VisualCoreRendering:** `GLSL/vc/code.glsl` — `vc_vertexCode`, the GPU twin of `VertexCode.code(uvx:scale:)`,
  with a simulator parity test.
- **Adopter:** Color Alchemy Spires' `SpireBeamShading.swift` forwards its disc-code decode, its code writes and its
  beam cap fix to `VertexCode`; its spire program adopts `vc_vertexCode` only with unchanged still SHA-256 (D1).
- **`GradientLocksmithScene`** (pure):
  - `GradientLocksmithLook.swift` — `LockLook`, `LockLookTable`, `LockLookError` (`r3-g06.look`), `LockPartClass`,
    digest (through `LookEncoding`), glow graph (through `GlowSetting`), governor.
  - `LockPartCodes.swift` — part codes by merge order and exact counts (D3), `LockPinUniforms` (D4).
  - `LockShading.swift` — the CPU twin of the nine part classes and the backdrop (D2).
- **`GradientLocksmithExperience`** (iOS):
  - `GradientLocksmithShaders.swift` — GLSL ES sources, one shading function per program through `GL_PROGRAM`, the
    backdrop.
  - `GradientLocksmithLitDrawing.swift` — a `RenderScene` on `LitPartDrawing` and `LitDrawingLifecycle` with the
    backdrop drawn first, wrapped by `EffectScene.glowWrapped`; falls back to `GradientLocksmithGeometryDrawing` on a
    build or draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `GradientLocksmithScene` gains VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products); its test target gains the same plus
  VisualCoreTestSupport; `GradientLocksmithExperience` gains VisualCoreEffects (iOS only) and its test target
  VisualCoreTestSupport and VisualCoreEffects. No new package or target; no XcodeGen change (the app links the
  experience at X-R03-G06).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter VertexCodeTests`;
  `swift test --package-path Packages/ExperiencesRound03 --filter "GradientLocksmithLookTests|ColorAlchemySpires"`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on VisualCoreRendering
  (`VertexCodeParityTests`, `ShaderBundleTests`) and on ExperiencesRound03 (`GradientLocksmithExperienceTests`: the
  R03-G06-04 still tests plus the new parity and lit still tests; `ColorAlchemySpiresLitStillTests` for the adopter).
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (9 classes × 4,096 cells) and the 200-scene hue, code and state sweep under 5 s on
  the host; coded copies O(part vertices) per changed wheel; pin uniforms O(pins) per offsets change; governor O(1)
  per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel after the fit; glow intensity ≤ 1.5; glow targets within the shared quota;
  lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB,
  two half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coded copies of
  the wheel and pins meshes under 0.8 MB (the largest lock gl-082 has about 9,520 vertices at row 0; one copy per
  part, 72 bytes per vertex at most with the shared stream layout), the backdrop quad 4 vertices.
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier values and expected hues and states are literals or derived
  from the bundled curriculum in the tests (format: the level id and the start or target offsets of the entry).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the existing experience targets and shared packages only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: the vertex code lifted into VisualCore and adopted by Color Alchemy Spires; lighting, surface, hue, wave, radial, encoding, governor, glow, lit drawing lifecycle and test kits reused |
| Public API discipline | pass: `///` docs, API baseline update, documented-API check, two-chunk reference regression |
| Truth separate from picture | pass: hues and states read the core; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; brightness and wheel shapes tell state and kind |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (480 frames, research D7) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/VertexCode.swift                             (agent A) new
Packages/VisualCore/Tests/VisualCoreScenesTests/VertexCodeTests.swift                     (agent A) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/code.glsl                (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/VertexCodeParityTests.swift   (agent A) new
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/SpireBeamShading.swift               (agent B) forwards
Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift (agent B) decode (gated)
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift       (lead) list gains code
Packages/VisualCore/README.md, Packages/VisualCoreRendering/README.md, docs/api/*         (lead) docs and baseline
Packages/ExperiencesRound03/Package.swift                                                 (lead) dependencies
Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithLookProbeTests.swift (lead) probe
Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithLook.swift           (agent C) new
Packages/ExperiencesRound03/GradientLocksmith/Scene/LockPartCodes.swift                   (agent C) new
Packages/ExperiencesRound03/GradientLocksmith/Scene/LockShading.swift                     (agent C) new
Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithLookTests.swift (agent D) new
Packages/ExperiencesRound03/GradientLocksmith/Experience/GradientLocksmithShaders.swift   (agent E) new
Packages/ExperiencesRound03/GradientLocksmith/Experience/GradientLocksmithLitDrawing.swift (agent E) new
Packages/ExperiencesRound03/GradientLocksmith/ExperienceTests/GradientLocksmithLookParityTests.swift (agent F)
Packages/ExperiencesRound03/GradientLocksmith/ExperienceTests/GradientLocksmithLitStillTests.swift   (agent F)
docs/apps/gradient-locksmith/stills-lit/<ios27|ios26>/gl-0X1.png                           (lead) evidence
docs/apps/color-alchemy-spires/package-manifest.json (a hashed file changed)                    (lead) --write
```

## Architecture and data flow

```text
                    VisualCore (shared)                                 Gradient Locksmith
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ GradientLocksmithShaders (GL_PROGRAM 0…3)
 SurfaceShading ◀──────────────────▶ vc/surface.glsl ◀──────────── (glass rim, thin-film sheen)
 HueWheel.z12 ◀────────────────────▶ vc/hue.glsl ◀──────────────── (block tints, peg rings, dim pegs)
 TravellingWave ◀──────────────────▶ vc/wave.glsl ◀─────────────── (pulse along uv.y of the belts)
 RadialGradient ◀──────────────────▶ vc/radial.glsl ◀───────────── (backdrop quad)
 VertexCode ◀─ parity (new) ───────▶ vc/code.glsl ◀─────────────── (block spoke, peg index from uv.x)
 LookEncoding ─▶ LockLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ LockLookTable.look ─▶ LockLook ─▶ GlowSetting.graph ───────┐
                                                                                                        ▼
 GradientLocksmithLock.judge / shown ─▶ LockPinUniforms (held, glow, dim, open, wheel hues) ─┐    EffectScene
 LockSceneSnapshot (R03-G06-04) ─▶ LockPartCodes ─▶ VertexCode (coded wheel, pins, belt copies) ┤ (emissive
                                                                                             ▼   [+ flash limit])
        GradientLocksmithLitDrawing ── backdrop quad, then LitPartDrawing<LockLitKey> (depth, blit) ──▲
          └─ build/draw failure ─▶ GradientLocksmithGeometryDrawing (Lambert), reason recorded
 Color Alchemy Spires: SpireDiscCodes / SpireBeamShading ─▶ VertexCode (adoption, stills unchanged)
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
VisualCoreScenes keeps its dependencies (VisualCoreMath); VisualCoreTestSupport stays test-only.

## Boundary APIs (Swift ↔ GLSL)

- Shared Swift and game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: `int vc_vertexCode(highp float uvx, int scale)`; reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`,
  `vc_rimEmission`, `vc_thinFilm`, `vc_hueWheel`, `vc_travellingGain`, `vc_radialGradient`, `vc_srgbEncode`, the fit.
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms (`LitProgramUniforms.lightDeclarations`), `u_rim` (power,
  intensity), `u_film` (thickness, index, strength), `u_tint`, `u_wheel` (`HueWheel.z12.uniforms`), `u_hues[12]`,
  `u_metal`, `u_pins[60]`, `u_open`, `u_wave` (length, amplitude, rhythm, period), `u_core` (peg, hub, belt),
  `u_beat`, the class constants of `LockShading`; backdrop: `u_centre` (projected lock centre in pixels),
  `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` (radius, falloff).
- Fail-closed paths: invalid look → `LockLookError` at table build; a part whose codes cannot be built → that part
  draws lit untinted (all code 0) and `codeReason` is set; shader build or draw error → Lambert fallback with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`; a shared
  `VertexCodeError` never reaches the drawing (mapped to `.codes(part:)`).

## Context lifecycle

- **Threads:** codes, uniforms, states and twin are pure, built on the caller's thread; every GL object is made, used
  and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per program class; the
  backdrop renderer is a 4-vertex quad drawn first with depth writes off (`LitDrawingLifecycle` owns setup, memory
  warnings and teardown).
- **Draw:** owned depth target cleared black; backdrop; programs in order wheel, pins, belt, hub; blit;
  `EffectScene` glows.
- **Update:** an offsets change re-compiles the snapshot through the R03-G06-04 cache; wheel parts whose mesh changed
  get new coded copies (pins, belts and hub keep their meshes); wheel hues, pin states, open flag and beat are
  uniforms.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop and the depth target;
  retire limit 16 (shared).
- **Failure:** program failure hands drawing to the Lambert drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Codes, uniforms, states, twin, look and governor are pure Swift in the scene target and VisualCore; no GL type crosses
into them. The drawing reads `LockSceneSnapshot`, `LockLook`, coded meshes and `LockPinUniforms` only, and never
writes play state.

## Numeric stability

- Hue steps are integers 0 … 11 passed as floats (exact); codes are multiples of 1/16 or 1/64 (exact in float); the
  decode rounds, so interpolation across a triangle of one run returns its code on CPU and GPU.
- The head ring test is y ≥ 0.27 on the interpolated world height, 0.01 below the lowest head vertex (0.28) and
  0.01 above the highest stem vertex (0.26), so rasterisation cannot move a vertex across it.
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Wave phase reduced mod 1 before `sin` (shared); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the failure looks like this: six rings of up to twelve tinted blocks each turn into a rainbow disc where
neither a spoke nor a pin reads; adjacent hues (one step apart) look alike; the thin-film sheen paints every block the
same orange (Color Alchemy Spires' research I7); the glow of ten held pegs and an open hub fuses into one white blob;
dim pegs are so dark that the hue they ask for cannot be read; belt pulses, crossing the rings, draw the eye away from
the pins; the radial backdrop lifts the black and the rings lose contrast.

Mitigations: only held pegs (their head ring, not the stem) and the open hub emit, and the glow radius is ≤ 8 px at
tier 0; blocks fill 90 % of their sector with gaps between them, and pegs stand in the seams between rings, so each
pin reads against its two neighbouring blocks; the hue wheel is the shared perceptually spaced OKLCh
`HueWheel.z12`; the sheen is weighted by (1 − cosθ)^8 so block faces keep their hue; dim pegs keep their hue up to the
0.25 cap; belts are thin (radius 0.035), capped below the soft start and pulse slowly (8 s period); the backdrop stays
below 0.05 luminance at its centre. Early warning: the stills of gl-081 (six rings) and the per-block hue check of
SC-002.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ShaderBundleTests` list, READMEs, API baseline, docs, probe, stills, manifests, ledger | dependencies, probe, runs, ticks, commits |
| Agent A | `VertexCode.swift`, `VertexCodeTests.swift`, `vc/code.glsl`, `VertexCodeParityTests.swift` | shared vertex code |
| Agent B | `SpireBeamShading.swift`, `ColorAlchemySpiresShaders.swift` | adoption by Color Alchemy Spires |
| Agent C | `GradientLocksmithLook.swift`, `LockPartCodes.swift`, `LockShading.swift` | look, codes, uniforms, twin |
| Agent D | `GradientLocksmithLookTests.swift` | host tests |
| Agent E | `GradientLocksmithShaders.swift`, `GradientLocksmithLitDrawing.swift` | GLSL and lit drawing |
| Agent F | `GradientLocksmithLookParityTests.swift`, `GradientLocksmithLitStillTests.swift` | simulator tests |

The lead first runs the probe: the twin's luminance per class at the proposed constants on a fixed normal set, to fix
the class constants and tier values before agents draft against them. Agent A starts first (contract fixed); B waits
for A's file to be installed; C–F draft against the contract at the same time and are installed after A. Agents draft
in isolated scratchpad copies, never build, commit or push; the lead installs, builds, retests, ticks and commits.

## Analysis amendments

`/speckit-analyze` on 2026-12-05 cross-checked spec, plan, research, data model, contract, quickstart, checklist and
tasks against the source (`GradientLocksmithSceneCompiler.wheelMesh` merges S block prisms with sector j at spoke
(j + offset) mod S, then the handle sphere at spoke offset mod S or S tooth prisms; `pinsMesh` merges one translated
revolution per pin; `beltMesh` merges two capped two-point tubes; `SceneMeshBuild.closed` validates without changing
vertices; `LockSceneCache`, `LockPinState` (`inner`, `outer`, `holds`), `LockJudgement.isOpen`,
`EffectScene.glowWrapped`, `ParityRun`, `StillProbe`, `HueReading`, `LitProgramUniforms.vertex` with `v_world` and
`scripts/compare_stills.py` exist; Color Alchemy Spires' package manifest exists). Four issues were found and resolved
in place; no blocker remains.

- **A1 (medium):** clarification 1 kept "code ÷ 16" and "the total divided by S or P" for both parts, while research
  D3 uses exact counts of one reference block or peg and the pins' scale 64 (the level format's 60 pins); the
  clarification now says so.
- **A2 (low):** the resize edge case rebuilt "coded mesh copies"; they are CPU data kept across a resize, only their
  GPU buffers are rebuilt; spec reworded.
- **A3 (low):** plan §Project Structure listed the Color Alchemy Spires manifest as "when present"; it is present, so
  T-006 rewrites it whenever a hashed file changes.
- **A4 (low):** the scene compiler's header says the handle sits on "sector 0's spoke"; its code places it at spoke
  offset mod S (sector 0 after the turn). The handle carries code 0 either way; noted for the T-013 angle cross-check,
  which skips code-0 vertices.

Unique mechanic and shader signature: concentric wheels whose spoke hues turn together, geared wheels following their
drivers through belts, pins between rings judged by the edge transfer h_next = (h + δ) mod 12 (R03-G06-01); the
signature is rings of glass blocks tinted with the hue shown at their spoke, held pins as light rings in the outer
hue beside dim pegs showing the hue they ask for, belts with a travelling pulse from driver to follower, and a hub
that blazes when the lock opens, over a radial backdrop. No other experience lights a seam pin by a rule verdict.

Stale assumptions to verify before execution: every block of a wheel has the same vertex count at a detail row (one
annular-sector outline per sector with equal angle and steps); the head ring threshold 0.27 between the stem top 0.26
and head bottom 0.28; the dim and belt caps 0.25 below the soft start 0.275; ring peak sRGB luminance ≥ 0.6 for every
hue (the probe T-002); 60 + 12 hue floats within the fragment uniform limit on ANGLE Metal on both runtimes; Color
Alchemy Spires' stills unchanged by the adoption.

## Implementation decisions

Constants of `LockShading` as fixed by the probe (T-002, run-check `probe`, 2026-12-05), the proposals of research D2
unchanged: glassWhite (0.90, 0.90, 0.95), glassAlbedo 0.30, glassCap 0.25, sheenEdgePower 8; silverColor (0.78, 0.80,
0.85), goldColor (1.00, 0.80, 0.40), metalAlbedo 0.30, metalCap 0.18; pegAlbedo 0.30, pegCore 1.6, dimLevel 0.5,
dimCap 0.25; amber (1.00, 0.70, 0.35), beltAlbedo 0.15, beltCore 0.15, beltCap 0.25; warm (1.00, 0.92, 0.75), hubCore
2.0; headHeight 0.27. Probe means over 64 normals: open hub 1.970, held ring 0.606 … 0.695 (peak sRGB luminance
0.875 … 0.915), glass ≥ 0.113 (max at the 0.25 cap), silver 0.093, gold 0.094 (max at the 0.18 cap), dim peg 0.214 …
0.234 (max 0.25), belt at a pulse crest 0.189 (max 0.249), backdrop centre 0.026 — the SC-002 order holds for every
hue.

Implementation log (2026-12-05):

- metalCap 0.18 → 0.07 (T-022, run-check `lit-27b`): on the lit frame the handles' and teeth's highlights averaged
  0.124 (gl-001) and 0.125 (gl-021) over 92 … 139 measured pixels, above the glass's 0.083 … 0.090, breaking SC-002's
  glass > metal. At 0.07 the metal reads 0.036 … 0.064 (`lit-27c`); the twin's silver and gold means become 0.052
  (`PROBE twin-order`). The look digest was re-pinned (host-look-pin2). metalAlbedo stays 0.30 (the open hub's lit
  term uses it).
- The lit still masks: a held ring and a metal handle or tooth stand on a glass block, so their measured cells are
  those no layer but the glass covers (`aboveGlass`), rings not eroded (a few cells at 256 px on gl-081); the dim-peg
  cells likewise. `exclusive(depth:)` left no ring cell and 2 metal cells.
- A wheel's vertices after its S blocks must be exactly the handle sphere (free) or S teeth (geared)
  (`LockPartCodes.tailVertices`), so a wheel missing one vertex is refused (T-013).
- Color Alchemy Spires: the GLSL decode `vc_vertexCode(v_uv.x, 8)` was kept: the five stills equal the committed PNGs
  on both runtimes (`spires-27-glsl`, `spires-26-glsl`); its nine fragment pins were re-pinned.
- Convergence rounds 1 and 2 lifted every body the two lit games held twice into VisualCore (T-030 … T-038): the
  lifted functions keep the games' arithmetic byte for byte, so the look digests, GPU pins and ten stills did not move
  (`lifts-27`/`lifts-26`, `lifts2-27`/`lifts2-26`). Two agent test expectations were corrected, not the code:
  `GlassShading.tint` at share 1 equals the colour within 1e-15 (the games' `white + (colour - white) × share`), and
  `RadialBackdropFrame.vertexSource` ends in a single newline after `}`.
- Round 3 (T-040 … T-044) moved the glass composition into `GlassShading.colour` and `vc/glass.glsl`, the backdrop
  q and uniform writers into `RadialBackdropFrame` and `vc_radialBackdropQ`, the uncoded mesh into
  `VertexCode.uncoded` and the backdrop refusal into `RadialGradientError.prefixed`. The GLSL text changed, so the
  nine Spires fragment pins were re-pinned; the ten lit stills and every golden frame stayed byte-equal on both
  runtimes (`lifts3-27`, `lifts3-26`).
- Round 4 (T-046, T-047) moved the program-source expansion into `LitProgramSource.expanded` and the backdrop's
  digest fields into `RadialGradient.encodingFields`. The look-table accessors shared by all six round-three games
  and the Lambert fallback drawing (R03-G06-04) were left: one-line forwarders or a recorded gate's code.

## Complexity Tracking

None.
