# Implementation Plan: R03-G09-05 — Polar Waveglass: GLSL lighting and post-processing visual signature

**Branch**: `r03-g09-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces live in VisualCore; the game adds only what is its own. The
copy check of research D0 finds nothing new to lift: lighting (`LitShading`, `vc/lighting.glsl`), the glass and
thin-film composition (`GlassShading`, `vc/glass.glsl`), the per-vertex part code (`VertexCode`, `vc/code.glsl`), the
travelling wave (`TravellingWave`, `vc/wave.glsl`), the radial backdrop (`RadialGradient`, `RadialBackdropFrame`,
`vc/radial.glsl`), the look encoding (`LookEncoding`), the governor (`FrameTimeGovernor`), the glow setting
(`GlowSetting`), the keyed lit part drawing and its lifecycle (`LitPartDrawing`, `LitProgramSource`,
`LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`), `EffectScene.glowWrapped` and the test kits
(`FlashCounter`, `ParityRun`, `StillProbe`, `ProjectedCoverage`) are used unchanged. No VisualCore file changes, so no
API baseline update and no reference regression (the spec's exit gates make both conditional on a lift).

- **`PolarWaveglassScene`** (pure):
  - `PolarWaveglassLook.swift` — `WaveglassLook`, `WaveglassLookTable`, `WaveglassLookError` (`r3-g09.look`),
    `WaveglassPartClass`, `WaveglassPalette`, digest (through `LookEncoding`), glow graph (through `GlowSetting`),
    governor, the variety scaling.
  - `WaveglassPartCodes.swift` — part codes by merge order and exact counts (research D1), `WaveglassStateUniforms`
    (radii, reach, beads, gates, shards, solved, palette, variety; D2), the polar radius rule ρ(θ) (D4).
  - `WaveglassShading.swift` — the CPU twin of the part classes and the backdrop (D3).
- **`PolarWaveglassExperience`** (iOS):
  - `PolarWaveglassShaders.swift` — GLSL ES sources, one shading function per program class, the backdrop.
  - `PolarWaveglassLitDrawing.swift` — a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle` with the
    backdrop first, wrapped by `EffectScene.glowWrapped`; falls back to `PolarWaveglassGeometryDrawing` on a build or
    draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `PolarWaveglassScene` and its test target gain VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products, as `PhasePrismScene`), the test target also
  VisualCoreTestSupport; `PolarWaveglassExperience` gains VisualCoreEffects (iOS only) and the same pure products; its
  test target VisualCoreTestSupport and VisualCoreEffects. No new package or target; no XcodeGen change (the app links
  the experience at X-R03-G09).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassLook`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on ExperiencesRound03
  (`PolarWaveglassExperienceTests`: the R03-G09-04 still tests plus the new parity and lit still tests).
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (the part classes and the backdrop × 4,096 cells) and the 200-scene radius, code
  and state sweep under 15 s on the host; coded copies O(part vertices) per changed part; state uniforms
  O(24 + crests + gates + shards) per setting change; governor O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel after the fit; glow intensity ≤ 1.5 after the bloom variety; glow targets
  within the shared quota; uniform arrays of 24 radii, 12 bead states, 12 gate flags and 24 shard flags (rules maxima);
  lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB, two
  half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coded copies of the
  rim, gates, shards and lens meshes under 1 MB (the rules maximum is 17,333 vertices at row 0 and the largest
  curriculum scene pw-095 18,838 over all parts, R03-G09-04 probe; one copy per coded part, 32 bytes per vertex), the
  backdrop quad 4 vertices.
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier values and expected states are literals or derived from the
  bundled curriculum in the tests (format: the level id and its start or target setting).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the existing experience targets only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: lighting, glass and film, code, wave, radial, encoding, governor, glow, lit drawing lifecycle and test kits reused; copy check D0 finds nothing a second game would copy |
| Public API discipline | pass: `///` docs on every new declaration; no VisualCore change, so no baseline update |
| Truth separate from picture | pass: radii and states read the snapshot's records (built from the core); fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; brightness, emission and shape tell bead, gate and dial state |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (480 frames) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                                    (lead) dependencies
Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassLookProbeTests.swift     (lead) probe
Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassLook.swift                    (agent A) new
Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassPartCodes.swift                    (agent A) new
Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassShading.swift                      (agent A) new
Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassLookTests.swift          (agent B) new
Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassShaders.swift            (agent C) new
Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassLitDrawing.swift         (agent C) new
Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/PolarWaveglassLookParityTests.swift  (agent D) new
Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/PolarWaveglassLitStillTests.swift (agent D) new
docs/apps/polar-waveglass/stills-lit/<ios27|ios26>/pw-0X1.png                                (lead) evidence
README.md, docs/automatedtesting.md, docs/apps/polar-waveglass/package-manifest.json         (lead) docs
```

## Architecture and data flow

```text
                    VisualCore (shared)                                   Polar Waveglass
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ PolarWaveglassShaders (program classes 0…6)
 GlassShading ◀────────────────────▶ vc/glass.glsl ◀────────────── (disk glass, film thickness of ρ(θ))
 TravellingWave ◀──────────────────▶ vc/wave.glsl ◀─────────────── (shimmer around the rim, position θ ÷ 2π)
 RadialGradient ◀──────────────────▶ vc/radial.glsl ◀───────────── (backdrop quad, palette inner colour)
 VertexCode ◀──────────────────────▶ vc/code.glsl ◀─────────────── (bead, gate, shard, lens piece from uv.x)
 LookEncoding ─▶ WaveglassLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ WaveglassLookTable.look ─▶ WaveglassLook ─▶ GlowSetting.graph ──────┐
                                                                                                              ▼
 PolarSceneSnapshot records (rim, gates, shards, judgement) ─▶ WaveglassStateUniforms ─┐              EffectScene
 PolarSceneSnapshot parts (R03-G09-04) ─▶ WaveglassPartCodes ─▶ VertexCode copies ──────┤              (emissive
                                                                                        ▼               [+ limit])
        PolarWaveglassLitDrawing ── backdrop quad, then LitPartDrawing<WaveglassLitKey> (depth, blit) ────────▲
          └─ build/draw failure ─▶ PolarWaveglassGeometryDrawing (flat roles), reason recorded
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
PolarWaveglassCore stays free of look code; VisualCoreTestSupport stays test-only.

## Boundary APIs (Swift ↔ GLSL)

- Game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, the glass composition of `vc/glass.glsl` with its
  film term, `vc_vertexCode`, `vc_travellingGain`, `vc_radialGradient` with the shared backdrop frame,
  `vc_srgbEncode`, the fit. Game GLSL: `pw_rho(vec3 world)`, the polar radius rule of research D4 over `u_radii` and
  `u_reach` (twin `WaveglassPartCodes.rho(x:y:radii:reach:)`). No new shared GLSL.
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms (`LitProgramUniforms.lightDeclarations`), `u_radii[24]`,
  `u_reach`, `u_rimColour`, `u_rim` (base, span, solved gain applied), `u_wave` (length, amplitude, rhythm, period),
  `u_beads[12]`, `u_gates[12]`, `u_shards[24]`, `u_film` (min, max, index, share), `u_core` (bead, gate, pointer),
  `u_warn` (tint), `u_beat`, the class constants of `WaveglassShading`; backdrop: the shared `RadialBackdropFrame`
  uniforms with the palette's inner colour.
- Fail-closed paths: invalid look → `WaveglassLookError` at table build; a part whose codes cannot be built → that part
  draws lit untinted (all code 0) and `codeReason` is set; shader build or draw error → flat fallback with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`; a shared
  `VertexCodeError` never reaches the drawing (mapped to `.codes(part:)`).

## Context lifecycle

- **Threads:** codes, uniforms, states and twin are pure, built on the caller's thread; every GL object is made,
  used and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per program class; the
  backdrop renderer is a 4-vertex quad drawn first with depth writes off (`LitDrawingLifecycle` owns setup, memory
  warnings and teardown).
- **Draw:** owned depth target cleared black; backdrop; programs in order frame, shards, disk, lenses, gates, rim;
  blit; `EffectScene` glows.
- **Update:** a setting change re-compiles the snapshot through the R03-G09-04 cache; the disk and rim and the changed
  lens parts get new copies (frame, gates and shards keep theirs); radii, bead, gate and shard states, the solved gain
  and the beat are uniforms.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop and the depth target;
  retire limit 16 (shared).
- **Failure:** program failure hands drawing to the flat drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Codes, uniforms, states, twin, look and governor are pure Swift in the scene target; no GL type crosses into them.
The drawing reads `PolarSceneSnapshot`, `WaveglassLook`, coded meshes and `WaveglassStateUniforms` only, and never
writes play state.

## Numeric stability

- Codes are multiples of 1/32, 1/16 or 1/8 (exact in float); the decode rounds, so interpolation across a triangle
  of one run returns its code on CPU and GPU.
- Radii are integers up to 511 and the reach up to 511 (exact in 32-bit floats); ρ is clamped to 0 … 1; the reach is
  at least 1 + 16 = 17 (base ≥ 1, one lens of amplitude ≥ 1), so the division is safe.
- The angle θ = atan(y, x) is reduced to 0 … 2π; the sector index j = min(⌊24 θ ÷ 2π⌋, 23) and j + 1 wraps by mod 24;
  on a spoke the interpolation returns r(j) to within float rounding on both sides. A point within 1e-4 of the axis
  (x² + y² below 1e-8; the rim never comes near it) takes ρ of spoke 0, so atan never sees (0, 0).
- Bead, gate and shard flags are small integers 0.0 … 2.0 (exact); indices from codes are integers below the array
  sizes; a code past the array is clamped by the decode (the shared rule) and never indexes out of range.
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Wave phase reduced mod 1 before `sin` (shared); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the failure looks like this: the rim glows at nearly the same brightness all round, so the petal
pattern (the whole puzzle) reads as a flat ring; the disk's film bands are so saturated that they hide the rim; the
shimmer's moving crest is read as a crest of the rim, so the player thinks a petal moved; held, misplaced and stray
beads look alike at a glance; a gate that holds and one that does not differ only in hue; the glow of a solved rim of
four lenses fills the frame with haze and swallows the gates.

Mitigations: the rim gain spans rimSpan over ρ, and ρ is also the rim's distance from the hub, so brightness and
position both separate a far petal from a near one; the film share stays ≤ 0.60 and the disk glass is capped below
the soft start; the shimmer amplitude is at most 0.25 of the rim gain and its period 8 s, and it moves around the rim
while crests stay put (checked in the twin over one period: the order of rim brightness between a crest and its
neighbours survives every beat); held beads emit gold above the glow, misplaced beads are dim (≤ 0.25) and stray beads
red below the soft start, so brightness alone ranks them; holding gates emit, the others are dull metal; only the
solved rim, held beads and holding gates reach the glow, glow radius ≤ 8 px at tier 0; the backdrop stays below 0.05
luminance. Early warning: the stills of pw-081 and pw-061 (two shards each) and SC-002's far-over-near check.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, docs, probe, stills, ledger | dependencies, probe, runs, ticks, commits |
| Agent A | `PolarWaveglassLook.swift`, `WaveglassPartCodes.swift`, `WaveglassShading.swift` | look, codes, uniforms, twin |
| Agent B | `PolarWaveglassLookTests.swift` | host tests |
| Agent C | `PolarWaveglassShaders.swift`, `PolarWaveglassLitDrawing.swift` | GLSL and lit drawing |
| Agent D | `PolarWaveglassLookParityTests.swift`, `PolarWaveglassLitStillTests.swift` | simulator tests |

The lead first runs the probe: the part-code run lengths of every piece at the four detail rows (rim tube, sphere,
capsule, bevelled box, shard band) and the twin's luminance per class at the proposed constants on a fixed normal set,
to fix the class constants and tier values before agents draft against them. Agents A–D draft against the contract at
the same time in isolated scratchpad copies, never build, commit or push; the lead installs, builds, retests, ticks and
commits.

## Implementation decisions

Recorded at implement (probe results, tuned tier values, palette colours).

**Probe T-002 (2026-12-11, run-checks `probe`).** Run lengths per detail row (`PROBE runs`): the rim tube has
(24 · samples + 1) · (tube sides + 1) vertices (2,509, 1,595, 873, 343), a sphere 4s² + 1 (145, 101, 65, 37), a
capsule 74, 44, 44, 22, a bevelled box or cube 380, 212, 212, 92, and a shard band 108, 84, 60, 36 per shard. The
part-code runs follow from these counts in merge order (research D1).

Class constants after run 2 (run 1 failed three checks: the unsolved rim's face-on colour reached 0.72 against the
0.55 threshold, the solved ember rim fell below a holding gate, and the pointer lifted the lens mask above the disk):
rimBase 0.12, rimSpan 0.20, solvedGain 3.5, beadCore 1.05, gateCore 0.55, pointerCore 0.05, a lens cap of 0.10 for
the lens glass and pointer, glass cap 0.12, metal cap 0.07, warn cap 0.25, film 250 … 520 nm, and the ember rim
(1.00, 0.70, 0.45) (from (1.00, 0.45, 0.35), whose luminance 0.56 could not carry the solved rim over a gate). The
measured means are: held bead 0.957; solved rim averaged over ρ between 0.673 (ember) and 0.799 (nacre); holding gate
0.592; disk 0.120; lens mask 0.088; metal 0.052; backdrop centre at most 0.022. Face-on, the open rim peaks at 0.503
and the least solved rim at ρ = 0.5 is 0.675. The held bead is 0.960 face-on and the gate 0.595. The least film
distance is 0.646.

**Implement round 1 (2026-12-11).** Agents A–D drafted the nine files; the lead installed and reconciled them.
- Shimmer wavelength: shimmerLength · ripple is rounded to a whole number of waves per turn,
  1 ÷ max(1, round(1 ÷ (shimmerLength · ripple))) (`WaveglassShading.shimmerLength(look:variety:)`, 1/3 or 1/4 of a
  turn on the standard table). Unrounded, the wave's phase jumped by up to 0.22 in gain where θ wraps at spoke 0, a
  visible seam on the rim; now the jump is below 1e-11 (`PROBE shimmer-seam`).
- Crest order (T-012): a crest is often one radius unit above its neighbour, so the shimmer reverses most crest and
  neighbour pairs at some beat (604 of 664). The test asserts the order where the rim gains differ by more than the
  shimmer's own swing between the two positions (94 pairs, 0 reversed) and prints the others, as Phase Prism's
  bead-order test does.
- Lens classes: the state uniforms carry each lens's dial flags (`WaveglassLensFlags`); `partClass(kind:code:states:
  lens:)` and the shader's `u_lens` draw a lock or a fixed mark as metal. `u_counts` (crests, gates, shards) makes a
  code past its count metal.
- A misplaced bead keeps the probe's formula (amber · (lit + beadCore) + spec, capped 0.25) without the shimmer.
- Uniforms of a part program: the four state arrays take 72 vectors (24 radii, 12 beads, 12 gates, 24 shards) and
  everything else 19 more, 91 at most against the GLSL ES 3.0 minimum of 224.
- Look digest `3a74d7d8…40b1d` pinned after two agreeing host runs and printed equal on iOS 27.2 and 26.5.

## Complexity Tracking

None.
