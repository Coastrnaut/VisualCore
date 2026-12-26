# Implementation Plan: R03-G17-05 — Photon Orchard: GLSL lighting and post-processing visual signature

**Branch**: `r03-g17-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-26 | **Spec**: [spec.md](spec.md) (clarified 2026-12-26, Q1 … Q5; sources re-read at `55bc531ba`, research
§0)

## Summary

Photon Orchard gets its lit look on the shared OpenGL ES → ANGLE → Metal path: a soil-and-leaf orchard under one key
light, steel lanterns that emit their hue, frosted glass prisms that glow when a beam enters and stay dark when none
does, pointers that are soft lamps when turnable and steel when pinned, glass crystals that flare at their target hue
when ripe, stay smoked when dark and turn the warn red when bruised, crowns held below the glow until the orchard is
solved and then blaze, beams whose colour sweeps along the wheel inside each prism by that prism's shift and carries
a travelling pulse, lost beams that fade on their last leg, five palette backdrops, the shared safe glow and four
quality tiers. Everything generic is reused (research §0); one piece is lifted (clarify Q1): the levelled colour
`colour ÷ Y(colour) · L`, which Color Vaults' pool writes inline and Photon Orchard's crystals need (research D0).

- **Lift (VisualCore, VisualCoreRendering)**: `LitShading.levelled(_:luminance:)` in a new file
  `LitShading+Levelled.swift` (VisualCoreShaderSource; API baseline +1 line, 6,551 → 6,552 declarations) and its GLSL
  twin `vc_litLevelled` in a new include `GLSL/vc/level.glsl` (no existing include or expanded source changes), with
  host tests, a GPU parity grid on both simulator runtimes and the reference regression in two chunks
  ([contracts/level.md](contracts/level.md)).
- **Adoption**: Color Vaults' CPU twin (`VaultShading.pool`) calls the lift, bit for bit (its pinned look digest
  `5c9ae0cc…0b30` and every parity grid unchanged); its GLSL `cv_pool` calls `vc_litLevelled` only if its ten stored
  lit stills redraw byte-equal on iOS 27.2 and 26.5 (clarify Q1, research D10).
- **`PhotonOrchardScene`** (pure, host-tested):
  - `PhotonOrchardLook.swift` — `OrchardLook`, `OrchardLookTable` (digest through `LookEncoding`), `OrchardLookError`
    (`r3-g17.look`), `OrchardPalette`, `OrchardVariety`, `OrchardPartClass`, `OrchardProgram`.
  - `OrchardPartCodes.swift` — run builders by merge order and exact counts (research D1), coded copies through
    `VertexCode` (scale 16), `OrchardBeamKnots` from the records and the tube's uv.y (D4), `OrchardStateUniforms` (D2).
  - `OrchardShading.swift` — the CPU twin of the 14 surface classes and the backdrop (D3, D5) on the shared terms.
- **`PhotonOrchardExperience`** (iOS):
  - `PhotonOrchardShaders.swift` — GLSL ES 3.00 sources, one program per part kind plus the backdrop, built once by the
    shared `LitProgramSource.table` and looked up with `LitProgramSource.lookup`.
  - `PhotonOrchardLitDrawing.swift` — a `LitPartRenderScene` on `LitPartDrawing`, `LitDrawingLifecycle` and
    `CodedPartCache`, the backdrop first, wrapped by `EffectScene.glowWrapped` (`GlowLitScene`); falls back to the
    flat `PhotonOrchardGeometryDrawing` of R03-G17-04.
- **Model**: the g1705 model (research, header) reproduces Color Vaults' pinned digest and R03-G17-04's records digest
  before it predicts; prediction digest `d354a4b79a9929271cd6103a93aa16cf81da9b1c9159859a5b3eaeac0f44a2f0`.
- **Simulators** (2026-12-26 environment): every simulator check runs from a `git archive` export of HEAD outside
  ~/Documents and the reference chunk 2 from an APFS clone, as R04-F03 ran them (research D13).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 through the shared include expansion
  (`ShaderBundle.visualCoreIncludes`; every `GLSL/vc/*.glsl` file is bundled by `resources: [.copy("GLSL")]`). No game
  source and no include carries a `#version` line: the shared `ShaderLibrary` writes `#version 300 es` first.
- **Deployment:** iOS 26.0 and macOS 15.0 (`platforms` of the three packages); simulator evidence on the runtimes
  `sim-27.2` and `sim-26.5`.
- **Primary dependencies (edits to `Packages/ExperiencesRound03/Package.swift`, lead only):**
  - `PhotonOrchardScene` (:269 … :273, today PhotonOrchardCore, VisualCoreScenes, VisualCoreMath) and
    `PhotonOrchardSceneTests` (:275 … :280) gain VisualCoreShaderSource, VisualCoreEffectsGraph, VisualCoreParameters
    and VisualCoreDiagnostics (pure VisualCore products, as `ColorVaultsScene` at :308 … :361); the scene tests also
    VisualCoreTestSupport.
  - `PhotonOrchardExperience` (:282 … :288) gains VisualCoreEffects (VisualCoreRendering package, iOS only) and the
    same pure products; `PhotonOrchardExperienceTests` (:289 … :295) gains them plus VisualCoreTestSupport.
  - No new package, target, scheme, bundle identifier or store listing (canonical override: experience R03-G17 in the
    single app). **XcodeGen:** no link and no `project.yml` change (the experience is registered as a candidate at
    R03-G17-10 and linked by the app at X-R03-G17). Premium entitlement stays with the shared purchase controller.
- **Storage:** none. The look table is code; stills are written only when `VC_WRITE_STILLS` names a folder
  (`TEST_RUNNER_VC_WRITE_STILLS` in the shell environment, never in a run-check argv).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLook` (look, codes,
  knots, states, twin, refusals, governor, probe); `swift test --package-path Packages/VisualCore --filter
  LitLevelledTests`; `--filter ColorVaultsLook` (adoption).
- **Simulator testing (iOS 27.2 and 26.5, by runtime):** the export's `scripts/xcodebuild_package.py` on
  ExperiencesRound03 (`PhotonOrchardSceneTests`, `PhotonOrchardExperienceTests`; Color Vaults' parity and lit still
  suites for the GLSL adoption) and on VisualCoreRendering (`LevelledParityTests`, `ShaderBundleTests`,
  `LitProgramSourceExpandedTests`, `LampParityTests`).
- **Target platforms:** iOS 26+ (app); macOS 15 host for the pure targets (the Experience targets are empty there).
- **Performance goals (host):** the 200-scene code, knot and state sweep at row 0 (579,504 coded vertices, 326 beams,
  438 elbows; model) plus 19 twin grids of 4,096 cells in at most 30 s of new test time (prediction 5 … 12 s,
  research D11); coded copies O(part vertices) per changed part; knots O(bends) and states O(records) per setting;
  governor O(1) per frame; GPU cost is device-only.
- **Constraints:** colour ≤ 1 per channel after the shared fit; glow intensity ≤ 1.5, never scaled by a variety;
  uniform vectors per program at most 25 by the model (ground 16, foliage 16, emitters 20, prism 17, fruits 22, beam
  25, flares 22, backdrop 5), asserted ≤ 32 per program on both runtimes (`PROBE uniform-vectors`), inside the GLSL
  ES 3.0 minimum of 224 fragment vectors, counted as R03-G16-05 counted them; lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth target about
  29 MB, two half-size blur targets at tier 0 about 14 MB (tier 2 quarter size about 3.6 MB, tier 3 none), coded
  copies at most 11,724 vertices × 32 bytes = 375,168 bytes at the rules maximum (largest curriculum scene 6,616
  coded vertices, po-092 target; model), the backdrop quad 4 vertices; uniforms ≤ 25 vectors per program; all GPU
  objects released on a memory warning.
- **Fixtures:** none on disk (research D12): the bundled curriculum gives every level, its start and stored target
  settings, palette and variety; parity cells derive from (x, y) in the test text; nothing is random, so no seed.
- **Device automation:** prepared but disabled. Frame time per tier, thermal behaviour, memory and the look on D1 →
  D2 → D3 belong to the device campaign after `python3 scripts/migration_ledger.py guard-device`
  (ImplementationLock-100); no device task here (the items are listed in tasks.md's header). D3 is never updated
  from iPadOS 26.5.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: `LitPartDrawing`, `EffectScene` and the shared GL path; no second renderer; nothing in `Vendor/angle` or `External/projectm-ios` changes (the export holds an APFS clone of the ANGLE build output, read only) |
| II App-neutral public API | pass: `LitShading.levelled` and `vc_litLevelled` name no game; game types stay in ExperiencesRound03 |
| II-a Preserve the reference | pass: `reference-1`, `reference-2` (seven steps in two chunks) because VisualCore and VisualCoreRendering change |
| III GPU lifecycle and thread ownership | pass: every GL object made, used and released on the main actor with its context current; released on teardown, memory warning and context loss through `LitDrawingLifecycle` |
| IV Host-testable, test-first | pass: look, codes, knots, states and twin are pure and host-tested; tests drafted with the code they prove |
| V Implementation before devices | pass: no device work; simulator runs only |
| VI Evidence over assertion | pass: every number from the g1705 model (prediction digest `d354a4b7…a2f0`, two reproductions first), re-measured by the probe and asserted by tests |
| VII Accessible UI | pass: states differ in brightness, glow, shape (pinned cubes, crowns, marks) and position, never in hue alone; Reduce Motion holds the beat, Reduce Flashing lowers the glow and adds the flash limit |
| VIII Public Apple APIs, privacy | pass: no network, tracking, purchase or advertising code |
| IX Bounded untrusted input | pass: look, variety, codes and knots checked before any GL call (`r3-g17.look`); arrays bounded by the rules maxima (4 emitters, 6 fruits, 8 prisms, 8 knots) |
| X Licensing and provenance | pass: shaders and look written in code over the shared library; no asset, texture or third-party shader |
| XI One app | pass: sources in the existing Photon Orchard targets; no app target, bundle id, scheme or store listing |
| XII One purchase, no ads | pass: premium entitlement untouched; no ad or tracking code |
| XIII Code-driven visuals and reuse | pass: every shared lit piece reused (research §0); the levelled term lifted and adopted by Color Vaults (D0, D10) |

Re-check after design: unchanged (pass). No complexity exception. The iOS 26.5 runs and the reference regression run
in this phase gate although CLAUDE.md rule 7 keeps them for X gates otherwise: the lift changes VisualCore and
VisualCoreRendering (rule 13 and II-a ask for the reference regression with every such change) and SC-001 and SC-008
name both runtimes (the round-three -05 standard; open point O4).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g17-05-glsl-lighting-and-post-processing-v/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  contracts/look.md  contracts/level.md
  checklists/  tasks.md (next step)  analysis.md (analyze step)
.autonomy/private/lead-scripts/g1705/   the model (lead installs; not committed: .autonomy/private is ignored)
```

### Source code and evidence (repository root; owner per file)

```text
Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading+Levelled.swift              (agent A) new
Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitLevelledTests.swift               (agent A) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/level.glsl                (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LevelledParityTests.swift      (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift        (lead) +1 include line
Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift                           (agent A draft, lead) pool
Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift                (agent A draft, lead) cv_pool
docs/api/visualcore-public-api.txt                                                         (lead) +1 line
Packages/ExperiencesRound03/Package.swift                                                  (lead) dependencies
Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookProbeTests.swift     (lead) probe
Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardLook.swift                    (agent B) new
Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardPartCodes.swift                     (agent B) new
Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardShading.swift                       (agent B) new
Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookTests.swift          (agent C; lead: pin) new
Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift            (agent D) new
Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardLitDrawing.swift         (agent D) new
Packages/ExperiencesRound03/PhotonOrchard/ExperienceTests/PhotonOrchardLookParityTests.swift (agent E) new
Packages/ExperiencesRound03/PhotonOrchard/ExperienceTests/PhotonOrchardLitStillTests.swift (agent E) new
docs/apps/photon-orchard/stills-lit/ios27/, ios26/  po-0X1.png ×5 + SHA256SUMS each          (lead) evidence
.github/workflows/ci.yml                                                                   (lead) only if D11 moves
README.md, docs/automatedtesting.md, Packages/VisualCore/README.md,
Packages/VisualCoreRendering/README.md                                                     (lead) docs
```

`PhotonOrchardLookTests.swift` holds two suites, `PhotonOrchardLookTests` and `PhotonOrchardLookPinTests`; the pin
literal in the second is written only by the lead, after agent C's hand-off (one writer at a time). The two Color
Vaults files are shared with R03-G16-06 (planned 2026-12-26: `VaultShading.swift` lead, `ColorVaultsShaders.swift`
agent F): the adoption touches only `pool` (VaultShading.swift:97 … :101) and `cv_pool` (ColorVaultsShaders.swift:255
… :256), is installed by the lead alone in a window in which no R03-G16-06 agent holds those files, and is re-read
against HEAD at install (open point O3).

RECORD rule (the R03-G09-05 practice): the pin literal is the string "RECORD" until two exit-0 host runs on one tree
(`host-look`, `host-look-a2`, both skipping the pin suite) print the same `PROBE po-look-digest <hex>`; while it is
"RECORD", `PhotonOrchardLookPinTests` prints the digest and fails; the lead then writes the agreed hex, and
`host-look-pin`, `sim-27` and `sim-26` prove the digest equal on the host and both runtimes. Any later change to the
look table's values or encoding resets the literal to "RECORD" and repeats the two runs (`host-look-a3` …). Model at
the proposed values: `d933e535258ce1b503de6bbcb0f6ebe98deb9bec0de60666f176fe21511fdaa5` (changes with any tuning).

## Architecture and data flow

```text
 VisualCore (pure, shared)                          VisualCoreRendering (GL, shared)      Photon Orchard
 LitLight, LitShading ◀──── parity 2/255 ────▶ vc/lighting.glsl, vc/fit.glsl ◀─ #include ─ PhotonOrchardShaders
 LitShading.lamp ◀────────── parity 2/255 ───▶ vc/lamp.glsl vc_litLamp ◀──────── #include ─  (programs 0 … 7)
 LitShading.levelled (NEW) ◀ parity 2/255 ───▶ vc/level.glsl vc_litLevelled (NEW) ◀──────  crystals, crowns
 GlassShading ◀─────────────────────────────▶ vc/glass.glsl, vc/glassfilm.glsl ◀──────────  prism glass, crystals
 HueWheel.z12 ◀─────────────────────────────▶ vc/hue.glsl vc_hueWheel ◀───────────────────  hues, beam sweep
 TravellingWave ◀───────────────────────────▶ vc/wave.glsl ◀──────────────────────────────  beam pulse
 RadialGradient ◀───────────────────────────▶ vc/radial.glsl, RadialBackdropFrame ◀───────  backdrop
 VertexCode ◀───────────────────────────────▶ vc/code.glsl ◀──────────────────────────────  lantern/crystal/crown codes
 LookEncoding, LookConstant ─▶ OrchardLookTable.digest (pinned, host = iOS 27.2 = iOS 26.5)
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ OrchardLookTable.look(tier:) ─▶ OrchardLook ─▶ GlowSetting.graph ──┐
                                                                                                              ▼
 PhotonCurriculumEntry (palette, variety) ─▶ OrchardPalette, OrchardVariety ─┐                          EffectScene
 PhotonSceneSnapshot records (beams + bends, prisms, fruits, judgement)      ├─▶ OrchardStateUniforms ┐  (emissive
   of R03-G17-04's PhotonSceneCache                                          │   + OrchardBeamKnots   │  [+ flash
 PhotonSceneSnapshot parts (ground, foliage, emitters, prism k, fruits, ─────┴─▶ OrchardPartCodes ────┤   limit])
   beam e, flares)                                              (CodedPartCache per key)              ▼       ▲
        PhotonOrchardLitDrawing ── backdrop quad, then LitPartDrawing<OrchardLitKey> (depth, blit) ───────────┘
          └─ program build or draw failure ─▶ PhotonOrchardGeometryDrawing (flat roles), fallbackReason recorded
 PhotonOrchardPlay / PhotonOrchardField (truth) ─▶ snapshot only; nothing flows back (fingerprint unchanged)
```

Call flow per frame: governor step (shared) → `look(tier:)` on a tier change (new glow graph through
`GlowLitScene.apply`; a new snapshot at that detail row) → `update(setting:)` only when the setting changed (cache
snapshot → coded copies of changed parts → knots and state uniforms) → `render`: backdrop, then programs ground,
foliage, emitters, prisms, fruits, beams, flares with the look, state, knot and beat uniforms → blit → `EffectScene`
glow (and the flash limit under Reduce Flashing).

## Package dependency graph

```text
 VisualCoreMath ◀─ VisualCoreParameters ◀─┐            (VisualCore package; nothing points back)
 VisualCoreMath ◀─ VisualCoreShaderSource ◀┤  LitShading+Levelled.swift (NEW) lives here
 VisualCoreEffectsGraph, VisualCoreDiagnostics, VisualCoreScenes, VisualCoreSimulation
        ▲                                   ▲
        │                                   └──── VisualCoreRendering (package): VisualCoreRendering
        │                                          (GLSL/vc/level.glsl NEW), VisualCoreEffects — iOS only
 PhotonOrchardCore ◀─ PhotonOrchardScene (+ShaderSource, EffectsGraph, Parameters, Diagnostics)
                           ◀─ PhotonOrchardExperience (+VisualCoreRendering, VisualCoreEffects: iOS only)
 VisualCoreTestSupport ◀─ PhotonOrchardSceneTests, PhotonOrchardExperienceTests (test targets only)
 ColorVaultsScene ─▶ VisualCoreShaderSource (already; gains one call)   ColorVaults ◀/▶ Photon Orchard: none
```

`PhotonOrchardCore` gains nothing; no look type enters the core; `VisualCoreTestSupport` stays test-only; ProjectM
types stay out (no denylisted name is used as a type name; every new type starts with `Orchard` or `PhotonOrchard`).

## Decisions (ADR summary)

No repository ADR is needed: the feature changes no architecture, only adds a shared function and a game look, as
every earlier round-three -05 gate did. The decisions are recorded in research.md:

| Decision | Choice | Record |
|---|---|---|
| Copy check | lift the levelled colour only; Color Vaults adopts it | D0, clarify Q1 |
| Part codes | `VertexCode` scale 16, runs by merge order and exact counts; ground, foliage, beams uncoded | D1, clarification 1 |
| State uniforms | from the snapshot's records and judgement only; a turn changes uniforms and the changed meshes | D2, clarification 2 |
| Classes and constants | 14 surface classes plus the backdrop; probe fixes constants first; caps never tuned | D3 |
| Beam sweep and fade | knots (s_in, s_out, step, δ) from the tube's uv.y; linear step inside each elbow; lost last leg fades to tailLevel, capped from its midpoint | D4, Q2, Q3 |
| Crystals and crowns | levelled hue · fruitLevel, lamp albedo 0.15; crowns capped until solved | D5, Q1 |
| Programs | one per part kind plus backdrop through `LitProgramSource.table`/`lookup` | D6 |
| Safety and tiers | shared glow, flash limit, governor; one beat period at 128 × 128 | D7 |
| Stills | five target stills per runtime under `stills-lit/<runtime>/` with `SHA256SUMS`; two starts measured, not stored | D8, Q5 |
| Encoding and refusals | "po-look 1", constants line, one line per tier; first failure named | D9 |
| Color Vaults adoption | CPU twin always; GLSL only if its lit stills stay byte-equal | D10, Q1 |
| CI group a | ≤ 30 s new test time; mirror alone after install; move rule past 459 s | D11 |
| Simulator route | `git archive` export outside ~/Documents, ANGLE frameworks cloned in; reference chunk 2 from an APFS clone | D13 |

## Swift ↔ GLSL boundary and fail-closed paths

- Game Swift API: [contracts/look.md](contracts/look.md); the lift: [contracts/level.md](contracts/level.md).
- Reused GLSL: `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, `vc_litLuminance` (`vc/lighting.glsl`),
  `vc_glassColour`, `vc_glassTint` (`vc/glass.glsl`), `vc_glassFilmFlat` (`vc/glassfilm.glsl`, film edge power 0),
  `vc_hueWheel` (`vc/hue.glsl`), `vc_travellingGain` (`vc/wave.glsl`), `vc_radialGradient` and `vc_radialBackdropQ`
  (`vc/radial.glsl`), `vc_vertexCode` (`vc/code.glsl`), `vc_litLamp` (`vc/lamp.glsl`), `vc_fitLuminance`
  (`vc/fit.glsl`), `vc_srgbEncode` (`vc/color.glsl`) and the new `vc_litLevelled` (`vc/level.glsl`). Game GLSL defines
  only `po_` functions (`po_ground`, `po_leaf`, `po_lantern`, `po_badge`, `po_prism`, `po_pointer`, `po_crystal`,
  `po_crown`, `po_warn`, `po_beamStep`, `po_beamFade`, `po_beam`, `po_shadeLinear`); `po-no-vc-copy` proves no `vc_`
  function is defined in the game file.
- Uniforms (names in `PhotonOrchardShaders.Uniform`): the shared `u_mvp`, `u_eye` and six light uniforms
  (`LitProgramUniforms`); `u_wheel` (`HueWheel.z12.uniforms`); `u_glass` (lanternTint, prismTint, warnTint, filmShare ·
  glassSheen ≤ 1); `u_core` (fruitLevel, crownLevel, beamCore, pointerCore); `u_level` (badgeCore, tailLevel, 0, 0);
  `u_film` (filmMin, filmMax, filmIndex, 0); `u_wave` (pulseLength · beamPulse, pulseAmplitude, rhythmAmplitude,
  beatPeriod); `u_beat`; `u_solved`; `u_counts` (emitters, fruits, crowns, prisms); per program: emitters
  `u_emitters[4]` (hue), prism `u_prism` (entered, pinned, shift, centre y), fruits `u_fruits[6]` (target, state),
  beam `u_knots[8]` (s_in, s_out, step, δ) and `u_beam` (h_0, bends, s_L, arrives), flares `u_crowns[6]` (target,
  state); backdrop: the shared `RadialBackdropFrame` uniforms with the palette's gradient. Arrays are padded by the
  shared `UniformArrayPadding.padded(_:count:)` and uploaded through `ShaderProgram.setIfPresent(_:vec4Floats:)`,
  `(_:vec2Floats:)` and `(_:floats:)`; constants and caps are written into the source from `OrchardShading` (one
  owner).
- Fail-closed paths:
  - an invalid look, variety or tier → `OrchardLookError` (`r3-g17.look`, first failing field) at construction,
    before any GL call; `look(tier: 4)` → `.tier(4)`; an entry with a refused variety → `.neutral`;
  - a part whose run totals differ from its vertex count → that part drawn lit with `VertexCode.uncoded` and its
    kind's entry of `u_counts` written 0, so every vertex takes the part's non-emitting case (lantern of hue 0 unlit,
    warn for fruits and flares, prism body) and never borrows emitter 0's, fruit 0's or crown 0's state; `codeReason`
    names it; the shared `VertexCodeError` is mapped to `.codes(part:)`; a test forces it and asserts the uncoded
    part's pixels stay at or below linear luminance 0.25 (`PROBE lit-code`);
  - a beam part whose vertex count is not (m + 2)(n + 1) → `.knots(beam:)`: that beam drawn at its emitter's hue with
    no sweep and no fade (`u_beam.y` = 0), `codeReason` set (cannot fire over 200 scenes × 4 rows; forced in a test);
  - a code at or past its count → the part's non-emitting case — never a false glow;
  - program build or draw failure → `fallbackReason`, every lit GPU object released, the flat
    `PhotonOrchardGeometryDrawing` draws (a failure there draws the clear colour only); an unknown program class →
    the `#error` fragment of `LitProgramSource.lookup` names "Photon Orchard";
  - a later snapshot the cache refuses (`PhotonOrchardSceneError`) → `sceneReason`, the previous picture stays;
  - a glow graph over the effect quota → `EffectScene` passes the scene through and records `lastError`; at 2,048 ×
    2,732 px every tier's graph fits the default quota (host test).

## Context lifecycle

- **Threads:** look, codes, knots, states and twin are pure, built on the caller's thread; every GL object is made,
  used and released on the main actor (`RenderScene` callbacks of `RenderHost`) with its context current.
- **Setup:** `LitDrawingLifecycle.setup` clears an earlier `fallbackReason`, observes the memory warning and builds the
  unlit fallback lazily; renderers are built on the first frame by `LitPartDrawing` (one per `OrchardLitKey` (kind,
  index)), programs cached per class from the `LitProgramSource.table` built once per process.
- **Draw:** owned depth target cleared black; backdrop quad (depth writes off, centre the projection of the snapshot's
  bounds centre through `RadialBackdropFrame`); programs in part order; blit; `EffectScene` glow (tier 3: none).
- **Update:** `update(setting:)` asks R03-G17-04's `PhotonSceneCache` for the snapshot at the look's tier;
  `CodedPartCache.code` recodes only coded parts whose mesh changed (the turned prism, the flares); beams, whose
  meshes change with their chains, are uncoded and get new knots; states and the beat are uniforms.
- **Resize:** follows the context size (depth target, glow targets); nothing CPU-side changes.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop, the depth target and
  the glow targets (`releaseGPU()`); coded copies are CPU data and kept; retired renderers bounded by the shared
  `LitPartDrawing.retiredLimit` (16).
- **Failure:** terminal for the context (flat fallback) until the next `setup` on a new context.

## CPU and renderer isolation

`OrchardLook`, `OrchardPartCodes`, `OrchardBeamKnots`, `OrchardStateUniforms` and `OrchardShading` live in the pure
`PhotonOrchardScene` target (no GL, UIKit or time); the drawing reads `PhotonSceneSnapshot`, `OrchardLook`, the coded
meshes and the state uniforms only and never writes play state. States come from the records
(`PhotonBeamRecord.end`, `finalHue`, `bends`; `PhotonPrismRecord.shift`, `pinned`, `entries`; `PhotonFruitRecord.state`,
`target`; the judgement text); GLSL never traces a beam, reduces a judgement or decides ripeness. A test draws 10 lit
frames and compares `PhotonOrchardPlay.fingerprint` (PhotonOrchardPlay.swift:192) before and after.

## Numeric stability

- **Codes:** code ÷ 16 is exact in Float; the decode rounds and clamps (`VertexCode.code(uvx:scale:)`,
  `vc_vertexCode`); the largest code over the curriculum is 5 (emitters, fruits), 11 at the rules maximum (model),
  below 16.
- **Knots:** s_in, s_out ∈ (0, 1), s_in < s_out for all 438 elbows on rows 0 … 3 (model); the sweep divides by
  s_out − s_in ≥ the smallest elbow fraction (no zero division; the GLSL also guards with `max(…, 1e-6)`); the
  unreduced step ≤ 29 in the curriculum and ≤ 99 by the rules, exact in Float; `vc_hueWheel` reduces it once.
- **Levelled hue:** Y(h) ∈ 0.347688 … 0.399212 over the 12 steps, so h ÷ Y(h) ≤ 2.517377 per channel at level 1
  (model); the CPU guard y > 0 and the GPU guard max(Y, 1e-5) agree for every hue; the ripe crystal's luminance
  stays ≤ 0.991054 < 1 so the shared fit never whitens it; where a channel exceeds 1, `LitShading.fitted` /
  `vc_fitLuminance` keep hue angle and luminance (twin and GPU apply the same fit).
- **Fade:** linear in s on the last leg, (s − s_L) ÷ (1 − s_L) with s_L < 1 for every lost beam (model); the 0.25 cap
  from (s_L + 1) ÷ 2 is a comparison, not a division.
- **Beat:** an integer reduced modulo the period (60 … 720) on the CPU before the uniform; the wave phase is reduced
  modulo 1 before `sin` (shared); Reduce Motion writes 0; largest per-beat gain step 0.009163.
- **Caps:** `capLuminance` divides by `max(luminance, 1e-5)`; normals and views below squared length 1e-20 take the
  shared zero guards; the glass film uses `vc_glassFilmFlat` so `pow(0, 0)` is never evaluated on the GPU.
- **Twin vs GPU:** twin in Double, GPU in highp float; bound 2/255 per 8-bit channel; zero-vector cells tested
  separately; the lift is bit-identical to Color Vaults' inline Swift (same operations in the same order; Swift does
  not contract floating-point operations), asserted by `LitLevelledTests.matchesTheInlinePoolFormula`.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the failure looks like this: twelve hues of lanterns, beams, crystals and crowns read as rainbow noise,
so the player cannot tell which hue reached which fruit; the sweep inside a prism reads as a gradient glitch rather
than the prism's turn; a beam that reverses to its own lantern (18 starts) looks like it reached something; a lost
beam fading out is mistaken for a dim but arriving beam; the bruised red is confused with wheel hue 0 or 11, so a red
ripe crystal looks like a failure; ripe crystals of different hues glow unequally, so a yellow fruit seems "more
ripe" than a blue one; held crowns compete with the beam glow before the orchard is solved; at tiers 2–3 the
elbows' sweep collapses into a hard step and thin tubes alias.

Mitigations: hue is never the only signal — ripeness is glow at equal luminance (the levelled hue: spread 2.2e-16
over the 12 hues, model) against smoked glass capped 0.07, bruised fruit is the capped warn class with a broken crown
shape, never a glowing hue; the sweep starts exactly at the entering step and ends at the step plus δ inside the
elbow only (0 leg-hue mismatches, 0 fruit-end mismatches over 438 elbows and 174 fruit-ending beams), and the pulse
travels emitter → end, so it reads as travel; lost beams fade to tailLevel and are capped at 0.25 from the last
leg's midpoint, so they never reach the glow threshold; a reversal keeps its emitter's hue (no sweep without a drawn
elbow); crowns are capped at 0.25 until solved (glow soft start 0.275 above every cap); pinned pointers are steel
cubes; tiers 2–3 drop film and pulse first and keep hues, knots and crown states; elbow samples stay ≥ 2 per bend on
row 3 (model: ordered knots on every row). Early warnings: the po-021 still (3 knots, steps 11 → 21 → 28 → 29, 3
pinned pointers, 1 dark prism), the po-047 start check (a bruised crystal, a broken crown and a lost beam) and the
po-025 start check (a reversal with no knot) and SC-002's class order.

## Color Vaults adoption path (clarify Q1)

1. Agent A drafts the CPU edit (`VaultShading.pool`'s last three lines → one `LitShading.levelled` call) and the GLSL
   edit (`cv_pool` → `vc_litLevelled(h, u_pool.x) * cv_poolWeight(q)`, plus `#include "vc/level.glsl"` after the lamp
   include at ColorVaultsShaders.swift:205) as two separate hand-off files.
2. CPU checks (host, all must exit 0; else the CPU edit is reverted by a new commit and research D10 records why):
   `cv-no-level-copy` (no `h / y *` left in `VaultShading.swift`), `cv-unchanged` (`--filter ColorVaultsLook`: every
   suite passes, `PROBE cv-look-digest 5c9ae0cc…0b30`), `cv-pin-line` (line 82 of `ColorVaultsLookTests.swift` equal
   to `55bc531ba`).
3. GLSL checks (from the export, after the commit): `cv-sim-27`, `cv-sim-26` (Color Vaults' parity tests and its lit
   still tests with the write switch pointing into the export's `.autonomy/private/r03g1705-cv/<runtime>`; parity ≤
   2/255) and `cv-stills-27`, `cv-stills-26` (`compare_stills.py --limit 0` against the stored
   `docs/apps/color-vaults/stills-lit/<runtime>`), `cv-stills-untouched` (the stored folders unchanged). Any failure
   → `cv-glsl-revert`: `git checkout <pre-adoption commit> --
   Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift` and a new commit (no history rewrite),
   then `git diff --exit-code --stat <pre-adoption commit> -- <that file>`; the CPU adoption stays.
4. The lift, its tests, the `ShaderBundleTests` line, the baseline line, the two package README paragraphs and the
   Color Vaults edits are one commit (API baseline with the source); it is pushed only after `host-rendering-parity`,
   `-26` and the GLSL checks (or the revert) pass, after `prepush_scan.py`.

## CI group a timing plan

- Group a filter today (`.github/workflows/ci.yml:296`): `BesselFountain|GradientLocksmith|ColorAlchemySpires|
  HarmonicArchipelago|PhotonOrchard|AuroraGeode|SnowflakeFoundry|GeodeLocksmith`; last local mirrors 379.7 s
  (`R03-G23-02.ci-mirror-a`), 344.1 s (`R03-G24-02`), 335.4 s (`R03-G25-02`).
- New host test time in group a: the Photon Orchard look suites, predicted 5 … 12 s, budget 30 s (research D11).
  `LitLevelledTests` (< 0.1 s) run in the VisualCore job; Color Vaults' adoption adds no test to group d.
- `ci-mirror-a` runs alone after the install (no other swift, xcodebuild or script-tests run; `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` first). Predicted 345 … 400 s.
- 432 … 459 s: research records a warning; nothing moves. Above 459 s: one `ci-time-<game>` run per game of group a's
  committed filter (conditional), the heaviest game moves (research D11: to group e when e's mirror plus the game
  stays ≤ 432 s, else to a new group at the next free letter), with a dated comment, its mirror and `ci-mirror-a-r2`;
  never to b, c or d; tests are never shortened to fit. ci.yml is edited only in a window in which no other gate's
  ci.yml task is open (R03-G20-04 plans a group-e change; R03-G24/G25 add group-a suites).

## Host SwiftPM commands, simulator matrix and device automation

- Host (in the repository): `swift test --package-path Packages/VisualCore --filter LitLevelledTests`; `--filter
  VisualCoreShaderSourceTests`; `swift test --package-path Packages/ExperiencesRound03 --filter
  PhotonOrchardLookProbeTests`; `--filter PhotonOrchardLook --skip PhotonOrchardLookPinTests` (RECORD runs);
  `--filter PhotonOrchardLookPinTests`; `--filter PhotonOrchardSceneTests` (the whole target: scene, scene probe,
  look, look pins and look probe); `--filter ColorVaultsLook`.
- `--filter` is a regular expression over `<target>.<suite>/<test>`: `PhotonOrchardLook` selects the suites
  `PhotonOrchardLookTests`, `PhotonOrchardLookPinTests` and `PhotonOrchardLookProbeTests` of target
  `PhotonOrchardSceneTests` (the experience suites are empty on macOS); the 200-scene sweep is one `static let` of
  `PhotonOrchardLookTests` (one computation per process). The probe is single-phase: installed before C's file, it
  reads only committed shared and R03-G17-04 code and prints run lengths and class luminances; `PROBE codes`, `PROBE
  knots` and `PROBE classes` come from C's suite.
- **Simulator route (research D13).** `<export>` and `<clone>` stand for relative paths from the repository root to a
  `git archive HEAD` export and an APFS clone kept outside ~/Documents in the lead's scratch area; the exact path is
  recorded in each attestation's argv, never in these documents.
  1. Commit the sources and tests first (the export is of HEAD); push waits for the checks of that commit.
  2. First export: extract `git archive HEAD` into an empty `<export>`; APFS-clone
     `External/projectm-ios/Build/ANGLEFrameworks` into the same relative place (`cp -c -R`, no symlink back into
     ~/Documents; open point O1); write the exported commit into `<export>/.export-head`.
  3. Refresh (later commits): extract only the files changed since `.export-head` (`git diff --name-only
     <exported>..HEAD`, then `git archive HEAD -- <paths> | tar -x -C <export>`; deleted paths removed), so the build
     stays incremental (open point O2); update `.export-head`; the tick records it.
  4. `sim-build-27`, then `sim-build-26`: `--action build-for-testing` once per runtime (DerivedData per destination
     inside the export); a run that hits 540 s is continued by `-r2` (xcodebuild keeps finished products).
  5. Tests with `--action test` and `--only-testing` from the export's script by its relative path; runtimes one after
     the other (R04-F03: parallel runs timed out preparing the runner).
  6. Stills: `TEST_RUNNER_VC_WRITE_STILLS` in that run's shell only, the absolute path of the export's own
     `docs/apps/photon-orchard/stills-lit/<runtime>` (created first); the five PNGs are copied into the repository's
     folder and the copy is proved byte-equal (`stills-copied-27`, `-26`).
  7. `reference-2` from `<clone>` (an APFS clone of the working tree, `cp -c -R`), as `R04-F03.reference-2-x`.
- Replay proof: `PhotonOrchardLitStillTests` replays each still level's stored turns from its start through
  `PhotonOrchardReplay`, asserts the reached setting equals the stored target and that the still drawn from it has the
  same PNG digest as the stored-target still (`PROBE replay-still <id> sha256=<hex>`).
- Simulator matrix: iOS 27.2 (`sim-27.2`) and iOS 26.5 (`sim-26.5`); no system accessibility audit (`VC_RUN_AUDITS`
  unset); every run bounded by run-check `--timeout 540`.

| Run | Package | Only-testing | Write switch |
|---|---|---|---|
| `sim-build-27`, `-26` | ExperiencesRound03 | none (`build-for-testing`) | none |
| `host-rendering-parity`, `-26` | VisualCoreRendering | `LevelledParityTests`, `ShaderBundleTests`, `LitProgramSourceExpandedTests`, `LampParityTests` | none |
| `cv-sim-27`, `cv-sim-26` | ExperiencesRound03 | `ColorVaultsLookParityTests`, `ColorVaultsLitStillTests` | `<export>/.autonomy/private/r03g1705-cv/<runtime>` |
| `sim-27`, `sim-26` | ExperiencesRound03 | `PhotonOrchardSceneTests`, `PhotonOrchardExperienceTests` | none (the flat still suite writes `po-0X1.png` too) |
| `stills-27`, `stills-26` | ExperiencesRound03 | `PhotonOrchardExperienceTests/PhotonOrchardLitStillTests` alone | `<export>/docs/apps/photon-orchard/stills-lit/<runtime>` |

The stored lit stills are the final render (backdrop, parts, tier-0 glow); the class order of SC-002 is measured on a
second draw of the same frame before the glow pass. The po-047 and po-025 start checks are drawn and measured in
`PhotonOrchardLitStillTests` and printed, never stored (`PROBE lit-start`).

- Device automation: prepared, disabled (Technical Context).

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G17-05 --name <name> [--timeout 540] --
<argv>` with exactly this argv: argument lists only (no `bash -c`, `python3 -c` or pipe), relative paths only, the
write switches in the shell environment. A check whose argv does not start with `timeout 540` takes run-check's
`--timeout 540`, except the three script-test runs, which take `--timeout 900` (no build; the R03-G16-05 practice).
The `|` inside a `--filter` value is regular-expression alternation inside one argument (escaped in the table).
Absence checks use `git grep --no-index -L` (exit 0 exactly when the file lacks every pattern). `<export>` and
`<clone>` are the relative paths of §Simulator route. Reruns take the next free `-rN`; RECORD reruns take
`host-look-a3` …; `catalog` is last. 53 planned checks (plus conditional ones, below). Times are estimates from the
recorded runs of R03-G17-04, R03-G16-05 and R04-F03.

| # | Name | Argv | Expected | Est. s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 55bc531ba -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources/VisualCoreShaderSource Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift docs/apps/photon-orchard docs/apps/color-vaults docs/api` | exit 0, no output (else read the diff, re-base the hunks named here; `baseline-r2` on the new commit) | < 1 |
| 2 | `model` | `python3 -I .autonomy/private/lead-scripts/g1705/run_all.py` | 9 "reproduced yes"; `prediction digest d354a4b7…a2f0` | < 1 |
| 3 | `api-before` | `python3 scripts/check_public_api.py` | "public declarations: 6551; undocumented: 0" | 0.5 |
| 4 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1705-po-api-before.txt --update` | prints the count before (302; gitignored file) | 0.1 |
| 5 | `host-shader-source` | `timeout 540 swift test --package-path Packages/VisualCore --filter LitLevelledTests` | 5 tests pass | 20 … 60 |
| 6 | `host-shader-source-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | every shader-source test passes | 20 … 60 |
| 7 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreShaderSource` | 0 undocumented | 1 |
| 8 | `documented-api-rendering` | `python3 scripts/check_documented_api.py --sources Packages/VisualCoreRendering/Sources/VisualCoreRendering` | 0 undocumented | 2.5 |
| 9 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 40 |
| 10 | `api-update` | `python3 scripts/check_public_api.py --update` | baseline rewritten; diff +1 line (`levelled`), none removed | 0.5 |
| 11 | `api` | `python3 scripts/check_public_api.py` | "public declarations: 6552; undocumented: 0" | 0.5 |
| 12 | `cv-no-level-copy` | `git grep --no-index -L -F -e "h / y *" -- Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift` | exit 0 (file listed: no inline term left) | < 1 |
| 13 | `cv-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLook` | every suite passes; `PROBE cv-look-digest 5c9ae0cc…0b30` | 30 … 120 |
| 14 | `cv-pin-line` | `python3 scripts/compare_line_range.py 55bc531ba Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift 82 82` | exit 0 | < 1 |
| 15 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLookProbeTests` | run lengths per kind and row; class luminances inside research D3's acceptance | 40 … 150 |
| 16 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds | 30 … 120 |
| 17 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLook --skip PhotonOrchardLookPinTests` | all pass; `PROBE po-look-digest <hex>`, `PROBE codes 200 579504 0`, `PROBE knots 326 438 0 0` | 25 … 120 |
| 18 | `host-look-a2` | as 17 | same digest as 17 (RECORD rule) | 25 … 120 |
| 19 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLookPinTests` | pinned digest equal, no RECORD | 15 … 60 |
| 20 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` | scene, scene probe, look, look pin and look probe suites pass | 90 … 200 |
| 21 | `po-pins` | `python3 scripts/compare_line_range.py 55bc531ba Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` | exit 0 (R03-G17-04's five scene pins unchanged) | < 1 |
| 22 | `po-no-level-copy` | `git grep --no-index -L -F -e "/ LitShading.luminance(" -- Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardShading.swift` | exit 0 (no inline levelled term) | < 1 |
| 23 | `po-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift` | exit 0 (no shared GLSL function redefined) | < 1 |
| 24 | `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds (cold) | 300 … 540 |
| 25 | `sim-build-26` | as 24 with `sim-26.5` | builds (cold) | 300 … 540 |
| 26 | `host-rendering-parity` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r03g1705-level-27 --only-testing VisualCoreRenderingTests/LevelledParityTests VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramSourceExpandedTests VisualCoreRenderingTests/LampParityTests` | `PROBE level-parity` ≤ 2/255; `vc/level.glsl` bundled and compiles alone and together; 0 leaks | 60 … 180 |
| 27 | `host-rendering-parity-26` | as 26 with `sim-26.5`, `--result-name r03g1705-level-26` | as 26 | 60 … 180 |
| 28 | `cv-sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name r03g1705-cv-27 --only-testing ColorVaultsExperienceTests/ColorVaultsLookParityTests ColorVaultsExperienceTests/ColorVaultsLitStillTests` (write switch: `<export>/.autonomy/private/r03g1705-cv/ios27`) | parity grids ≤ 2/255; 5 lit PNGs written | 60 … 150 |
| 29 | `cv-sim-26` | as 28 with `sim-26.5`, `--result-name r03g1705-cv-26`, folder `ios26` | as 28 | 60 … 150 |
| 30 | `cv-stills-27` | `python3 scripts/compare_stills.py --a <export>/.autonomy/private/r03g1705-cv/ios27 --b docs/apps/color-vaults/stills-lit/ios27 --ids cv-001 cv-021 cv-041 cv-061 cv-081 --limit 0` | 5 stills, maxdiff 0/255 | < 1 |
| 31 | `cv-stills-26` | as 30 with `ios26` | as 30 | < 1 |
| 32 | `cv-stills-untouched` | `git diff --exit-code --stat 55bc531ba -- docs/apps/color-vaults` | exit 0 | < 1 |
| 33 | `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name r03g1705-sim-27 --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests` | 19 parity grids ≤ 2/255, digest equal to host, `PROBE uniform-vectors` ≤ 32, `PROBE flash` ≤ 3, fallback, lifecycle, 0 leaks | 120 … 300 |
| 34 | `sim-26` | as 33 with `sim-26.5`, `--result-name r03g1705-sim-26` | as 33 | 120 … 300 |
| 35 | `stills-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name r03g1705-stills-27 --only-testing PhotonOrchardExperienceTests/PhotonOrchardLitStillTests` | 5 lit PNGs written; `PROBE lit-still`, `lit-order`, `lit-start`, `replay-still` lines | 40 … 120 |
| 36 | `stills-26` | as 35 with `sim-26.5`, `--result-name r03g1705-stills-26` | as 35 | 40 … 120 |
| 37 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/photon-orchard/stills-lit/ios27 --b docs/apps/photon-orchard/stills-lit/ios27 --ids po-001 po-021 po-041 po-061 po-081 --limit 0` | 5 stills, maxdiff 0/255 (copy exact) | < 1 |
| 38 | `stills-copied-26` | as 37 with `ios26` | as 37 | < 1 |
| 39 | `stills-compare` | `python3 scripts/compare_stills.py --dir docs/apps/photon-orchard/stills-lit` | 5 stills, each ≤ 2/255 across runtimes | < 1 |
| 40 | `stills-compare-sums` | `python3 scripts/compare_stills.py --dir docs/apps/photon-orchard/stills-lit` (after `SHA256SUMS` are written) | both `SHA256SUMS: ok (5 stills)` | < 1 |
| 41 | `g1704-stills-unchanged` | `git diff --exit-code --stat 55bc531ba -- docs/apps/photon-orchard/stills` | exit 0 | < 1 |
| 42 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1705-po-api.txt --update` | count before + new (contract), 0 undocumented | 0.1 |
| 43 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression | 10 … 120 |
| 44 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith` (alone) | ≤ 459 s (warning above 432 s) | 345 … 400 |
| 45 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass | 25 … 60 |
| 46 | `reference-2` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass | 35 … 90 |
| 47 | `readme-lift` | `git grep -n -F -e vc_litLevelled -- Packages/VisualCore/README.md Packages/VisualCoreRendering/README.md` | both files listed | < 1 |
| 48 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 1 |
| 49 | `script-tests-a` | `python3 scripts/test_scripts.py -k __main__.[A-L]*` (alone; run-check `--timeout 900`) | exit 0 | 50 … 260 |
| 50 | `script-tests-b` | `python3 scripts/test_scripts.py -k __main__.[M-Z]*` (alone; run-check `--timeout 900`) | exit 0 | 25 … 35 |
| 51 | `script-tests-c` | `python3 scripts/test_scripts.py -k tool_tests_*` (alone; run-check `--timeout 900`) | exit 0 | 330 … 380 |
| 52 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded in research (read, never waited on) | 1 |
| 53 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 0.1 |

Conditional checks (only when their condition occurs; each named in tasks.md): `host-look-a3`, `-a4` … (a RECORD run
failed or disagreed); `probe-a2` … (a probe rerun after tuning); `sim-build-27-r2`, `-26-r2` (a cold build hit 540 s);
`cv-glsl-revert` (a GLSL check of rows 28 … 32 failed: `git checkout <pre-adoption commit> --
Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`, a new commit, then `git diff
--exit-code --stat <pre-adoption commit> --` that file); `cv-cpu-revert` (a CPU check of rows 12 … 14 failed; the same
for `VaultShading.swift`); `ci-time-<game>` (one `timeout 540 swift test --package-path Packages/ExperiencesRound03
--filter <Game>` per game of group a's committed filter, kebab-case slug) and `ci-mirror-<new>`, `ci-mirror-a-r2`
(group a above 459 s); `baseline-r2` (row 1 exited 1). The planned table has 53 rows; with the five conditional
families unused, 53 checks. Estimated total run one after another: about 3,000 … 5,200 s (the two cold export builds
dominate; runtimes run sequentially).

API baseline counts: `docs/api/visualcore-public-api.txt` has 6,552 lines today, a one-line `#` header plus 6,551
declaration lines ("public declarations: 6551", read on 2026-12-26). The lift adds exactly one line
(`VisualCoreShaderSource | func | public static func levelled(_ colour: SIMD3<Double>, luminance: Double) ->
SIMD3<Double>`): 6,552 declarations in a file of 6,553 lines.

## Order of work

1. `baseline`, `model`, `api-before`, `documented-decls-before`; the install window opens only when `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing; it is checked again before each install.
2. The lift and the Color Vaults adoption (agent A drafts; the lead installs): `host-shader-source`,
   `host-shader-source-all`, `documented-api`, `documented-api-rendering`, `type-check-scan-vc`, `api-update` reviewed
   to +1 line, `api`; the CPU adoption and rows 12 … 14; the GLSL adoption edit. One commit (lift, tests,
   `ShaderBundleTests` line, baseline line, both package README paragraphs, `readme-lift`, Color Vaults edits); not yet
   pushed.
3. `Package.swift` dependencies and the probe (lead): `probe` fixes the class constants and run lengths (acceptance
   in research D3); research D3 and §Implementation decisions get the values.
4. Agents B, C, D and E draft against the contracts at the same time as agent A (disjoint files); the lead installs B
   and C, runs `build-scene`, `host-look`, `host-look-a2`, pins the digest only when two exit-0 runs on one tree print
   equal values, then `host-look-pin`, `host-look-all`, `po-pins`, `po-no-level-copy`; commit.
5. The lead installs D and E: `po-no-vc-copy`; commit; first export (§Simulator route); `sim-build-27`,
   `sim-build-26`; then per runtime, one after the other: `host-rendering-parity`(-26), `cv-sim-27`(-26), `sim-27`
   (-26), `stills-27`(-26); `cv-stills-27`, `-26`, `cv-stills-untouched` (or `cv-glsl-revert`); copy the stills,
   `stills-copied-27`, `-26`, write `SHA256SUMS` in each repository folder (`shasum -a 256 po-001.png po-021.png
   po-041.png po-061.png po-081.png`, inside the folder, not a run-check), `stills-compare`, `stills-compare-sums`,
   `g1704-stills-unchanged`; commit the 10 PNGs and 2 `SHA256SUMS`.
6. `documented-decls`, `type-check-scan`, `ci-mirror-a` alone (D11), `reference-1`, `reference-2` from `<clone>`;
   push the commits of steps 2 … 5 after `prepush_scan.py` (the export route needs local commits; pushes wait for
   their checks, never longer than one gate step).
7. README (R03-G17 row, date), `docs/automatedtesting.md` (look suites, probe, lit stills, the levelled parity, the
   export route for ExperiencesRound03); `docs`; `script-tests-a/b/c` alone (no run-check or tick meanwhile); push;
   `ci-read`.
8. `/speckit-converge` and `/speckit-implement` until nothing is appended; after any edit to `PhotonOrchard/SceneTests`
   once the pin is written, the next free `host-look-rN` and `host-look-pin-rN`; any source change after the export
   refreshes it (§Simulator route 3) before a simulator rerun; `catalog` last; seal and record.

`python3 scripts/prepush_scan.py` runs after every commit; evidence holds relative paths only.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ShaderBundleTests.swift` (one line), probe, API baseline, Color Vaults installs, `ci.yml` (only if D11 triggers), READMEs (root, VisualCore, VisualCoreRendering), testing doc, stills, `SHA256SUMS`, pin, export and clone, ledger | installs, runs, ticks, commits |
| Agent A (lift) | `LitShading+Levelled.swift`, `LitLevelledTests.swift`, `vc/level.glsl`, `LevelledParityTests.swift`; the `VaultShading.swift` and `ColorVaultsShaders.swift` adoption drafts (as hand-off files) | the shared term, its tests, the adoption |
| Agent B (CPU twin and look) | `PhotonOrchardLook.swift`, `OrchardPartCodes.swift`, `OrchardShading.swift` | look, table, refusals, codes, knots, states, twin |
| Agent C (host tests) | `PhotonOrchardLookTests.swift` | host tests over the curriculum, knots, twin bounds, refusals |
| Agent D (GLSL sources and drawing) | `PhotonOrchardShaders.swift`, `PhotonOrchardLitDrawing.swift` | GLSL mirror of the twin, lit drawing, fallback |
| Agent E (still tests) | `PhotonOrchardLookParityTests.swift`, `PhotonOrchardLitStillTests.swift` | parity grids, stills, start checks, glow band, flashes, fallback, leaks |

Agents draft in isolated scratch copies (never inside ~/Documents' `scratchpad/docs` symlink), never build, commit or
push; they hand each file over as a separate file; the lead installs, builds, retests every agent result (an agent's
report is not evidence), ticks and commits. Five agents run at once here (one writer per file); an integration
agent F may fix D's and E's files before the install (the R03-G16-05 agent G practice), never at the same time as D
or E.

## Open points for the lead (each with a recommendation)

- **O1 — ANGLE frameworks in the export.** `git archive` does not carry `External/projectm-ios/Build/ANGLEFrameworks`
  (18 MB, untracked submodule build output) that VisualCoreRendering's binary targets name. Recommendation: APFS-clone
  it into the export (`cp -c -R`); if the build still reads ~/Documents and stalls, run the simulator rows from the
  `<clone>` instead (a full APFS clone of the working tree, as `reference-2-x`). Same question as R03-G16-06's O4;
  whichever gate runs first records the answer for both.
  **Settled (2026-12-26):** an ExperiencesRound03 export with the APFS-cloned folder builds and tests on iOS 27.2 (a
  61-test Color Vaults scene run passed); the clone stays the fallback only.
- **O2 — Cold builds in the export.** A fresh export rebuilds ExperiencesRound03 from nothing; R03-G17-04's in-place
  `sim-27` took 440.6 s with an incremental build. Recommendation: `build-for-testing` once per runtime as its own
  check (rows 24, 25; `-r2` continues a timed-out build), and refresh the export by extracting only changed files so
  later runs stay incremental; never re-extract the whole tree during the gate.
- **O3 — Shared Color Vaults files with R03-G16-06.** R03-G16-06's plan (2026-12-26) edits `VaultShading.swift` (lead)
  and `ColorVaultsShaders.swift` (agent F, highlight variants). Recommendation: the lead installs this gate's two
  small hunks (`pool`, `cv_pool`, one include line) in a window in which no R03-G16-06 agent holds either file; if
  R03-G16-06 has installed first, re-read both files at HEAD, and compare the redrawn lit stills with the stored
  `stills-lit` (which R03-G16-06 promises unchanged). Alternative: defer the Color Vaults GLSL adoption to
  R03-G16-06's next lit change; the CPU adoption is enough for rule 13.
- **O4 — iOS 26.5 in this phase gate.** CLAUDE.md rule 7 keeps iOS 26 for X gates and R03-G16-06's O3 proposes moving
  its 26.5 runs to X-R03-G16; this spec's SC-001 and SC-008 name both runtimes and the lift changes VisualCoreRendering.
  Recommendation: keep both runtimes here (the lift's GPU parity and the Color Vaults byte-equality must hold on
  26.5 before other games include `vc/level.glsl`); if the lead rules otherwise, record an analyze amendment that
  moves rows 25, 27, 29, 31, 34, 36, 38 and the cross-runtime half of 39/40 to X-R03-G17.
  **Ruled by the lead (2026-12-26):** the owner's faster-gates rule applies: iOS 26.5 moves to X-R03-G17, by the row
  list above; the checklist step applies it to spec, plan and quickstart.
- **O5 — GPU guard of `vc_litLevelled`.** The GPU divides by max(Y, 1e-5), the CPU returns zero for Y ≤ 0; they differ
  for 0 < Y < 1e-5. Recommendation: keep the guards as Color Vaults wrote them (bit-identical adoption), document the
  domain (Y ≥ 1e-3) in both `///` and the GLSL comment, and keep the parity grid inside it (contracts/level.md).
- **O6 — Pendulum Timeglass (R03-G19-05) as third caller.** Its spec (2026-12-26) normalises emission by luminance.
  Recommendation: land this lift before R03-G19-05's plan and tell that plan to call `LitShading.levelled` (no third
  copy); R03-G18-05 chose raw `HueWheel.z12` hues (its clarify), so it is not a caller.
- **O7 — Merged ground and foliage programs.** Ground and foliage need the same uniforms (16 vectors) and differ only
  in colour. Recommendation: keep two programs (one per part kind, as every round-three look; parity grids per class
  stay simple); merging would save one program build per context only.
- **O8 — Bends per tube segment.** The knot rule assumes `Mesh.tube` puts a ring at every distinct chain point and
  that `chainPoints` emits exactly K + 1 elbow points per bend (PhotonOrchardSceneCompiler.swift:387; the model
  reproduces the R03-G17-04 vertex counts of all 200 scenes with it). Recommendation: `OrchardBeamKnots` asserts the
  vertex count (fail-closed `.knots(beam:)`) and C's suite checks it over 200 scenes × 4 rows, so a later compiler
  change fails loudly instead of misplacing a sweep.

## Implementation decisions

Recorded at implement; empty at plan.

## Complexity Tracking

None.
