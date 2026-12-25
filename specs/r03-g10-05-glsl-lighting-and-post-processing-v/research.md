# Research: R03-G10-05 — Standing Wave Garden look

## §0 Audit of the shared and game pieces (read from source on 2026-12-25)

- Shared, used unchanged: `LitShading` and `LitLight` (VisualCoreShaderSource); `GlassShading` (twin of
  `vc_glassColour`, with its film term); `VertexCode.coded(_:runs:scale:)`, `VertexCodeRun(count:code:)`,
  `code(uvx:scale:)` (VisualCoreScenes); `TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`,
  `maxStep`, `reducedBeat` (core · (1 + wave · sin(2π · wavePhase) + rhythm · sin(2π · b ÷ P))); `RadialGradient`
  (VisualCoreParameters) and `RadialBackdropFrame`; `LookEncoding` (VisualCoreMath); `FrameTimeGovernor`
  (VisualCoreDiagnostics); `GlowSetting` (VisualCoreEffectsGraph); `LitPartDrawing`, `LitProgramSource`,
  `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene` (VisualCoreRendering, `LitPartRenderScene.swift`);
  `EffectScene.glowWrapped`; `FlashCounter`, `ParityRun`, `StillProbe`, `ProjectedCoverage` (VisualCoreTestSupport);
  `ShaderProgram.setIfPresent(_:floats:)`. Polar Waveglass's look of R03-G09-05 (`PolarWaveglassLook`,
  `WaveglassPartCodes`, `WaveglassShading`, `PolarWaveglassShaders`, `PolarWaveglassLitDrawing`) is the structural
  precedent.
- Standing Wave Garden (R03-G10-04, verified in `StandingWaveGardenSceneCompiler`): the merge orders of the spec's
  clarifications; the frame merges two end posts (bevelled boxes), the ground line (a capsule) and then, per
  adjustable wall in wall order and per allowed position in list order, a wall mark (a sphere); the detail rows
  (strip sides, sphere, capsule, bevel segments) (12, 6, 4, 3), (10, 5, 3, 2), (8, 4, 3, 2), (6, 3, 2, 1); a sphere
  of s segments has 4s² + 1 vertices (145, 101, 65, 37); the capsule and bevelled-box counts per row are measured by
  the probe (T-002). The snapshot's `beds` (left, right, mode, amplitude, modeAdjustable), `walls` (position,
  adjustable), `seeds` in level order with `position`, `place`, `height`, `lo`, `hi`, `inSocket`, `thorns` in level
  order with `seed`, `lo`, `hi`, `low`, `high`, `snagged`, and the `judgement` text ("solved",
  "seedOutsideSocket:<seed>,<height>", "thornSnagged:<thorn>,<low>,<high>", "impossible").
  `StandingWaveGardenField.profile(_:)` gives a bed's length + 1 exact heights, 0 at both walls.
- Curriculum (R03-G10-03): per entry `palette` (meadow, tidewater, dusk, coral, frost) and `variety` (`ripple`
  0.85 … 1.15, `glow` 0.8 … 1.2, `seedSize` 0.9 … 1.1).

## Decisions

### D0 — Copy check (owner ruling 2026-12-03)

Read-only audit of the round-three look, part-code, shading, shader and lit-drawing files of Polar Waveglass,
Phase Prism, Bessel Fountain and Gradient Locksmith (2026-12-25). Findings and decisions:

- Lift now (this game would be the next copy):
  - `padded(_ values: [Float], count: Int) -> [Float]` (a float array zero-filled or cut to the uniform's size,
    non-finite values as 0): identical in `PhasePrismShaders.swift:1030`, `PolarWaveglassShaders.swift:1148` and Bessel
    Fountain's shaders. Decision: shared pure `UniformArrayPadding.padded(_:count:)` in VisualCoreShaderSource with host
    tests (analyze A1: VisualCoreRendering does not build for macOS); Standing Wave Garden uses it for `u_heights`,
    `u_placed` and `u_snagged`.
  - Glow intensity scaled by a variety factor and capped at `GlowSetting.intensityCap`, the other fields kept
    (`WaveglassLook.scaledGlow(variety:)`, `PolarWaveglassLook.swift:404`); this game's glow variety is the second
    copy. Decision: shared `GlowSetting.scaled(by factor: Double, softStartAbove: Double) -> GlowSetting` in
    VisualCoreEffectsGraph (intensity min(intensity · factor, 1.5), threshold, knee, radius and quality kept; a factor
    that is not finite or ≤ 0, or a refusal of the rebuilt setting, returns the setting unchanged), with tests.
  - Both lifts need `///` docs, the API baseline update and the seven-step reference regression in two chunks (CLAUDE.md
    rule 13). The existing copies in Polar Waveglass, Phase Prism and Bessel Fountain stay as they are in this gate
    (identical behaviour; changing them would re-open those games' sealed looks and their pinned digests).
- Lifted at convergence round 1 (implement round 2, T-R03G1005-028 … -030), each adopted by this game only:
  - the cached program-source table and its `#error unknown <game> program class` lookup: `LitProgramSource.table(
    programs:vertex:vertexName:fragment:fragmentName:backdrop:)` with `LitBackdropProgram`, and
    `LitProgramSource.lookup(_:classIndex:game:vertex:vertexName:fragmentName:)` (`LitProgramTable.swift`);
  - the radial backdrop fragment `main`: `RadialBackdropFrame.fragmentSource(prefix:colour:)`;
  - the glass with a thin film at edge factor 1 (GLSL leaves pow(0, 0) undefined): `vc_glassFilmFlat` in the new
    include `vc/glassfilm.glsl`, so no existing includer's pinned text moves.
  The seven program sources stayed byte-equal through the first two lifts (digest 316ed83b…, runs sources-before and
  sources-adopted); the film include changed the membrane's text (digest 915bac97…) with the parity grids within
  1/255 and the lit stills byte-equal on iOS 27.2 and 26.5 (runs film-stills-27, film-stills-26). The private copies
  stay in the sealed games: the table with its `#error` fallback and the backdrop `main` in Color Alchemy Spires,
  Phase Prism, Polar Waveglass, Bessel Fountain and Gradient Locksmith; the film-after-glass sum in Phase Prism and
  Polar Waveglass (found by grep on 2026-12-25; adopting them re-opens those games' pinned digests).
- Already shared, nothing to lift: range checks (`FieldRangeCheck.firstRefusal`), look encoding (`LookEncoding`,
  `LookConstant.constantsLine`), shared refusal prefixes (`LitLight.refusal`, `GlowSettingError.prefixed`,
  `RadialGradientError.prefixed`), the lit drawing lifecycle (`LitPartRenderScene`, `LitDrawingLifecycle`), the code
  and backdrop forwarders (`VertexCode.uncoded`, `RadialBackdropFrame`).
- Structurally repeated but not lifted in this gate, recorded for a later shared refactor (each differs per game in
  type names, error types or failure joining, so a lift needs generics over game error types and touches four sealed
  games): the four-tier look-table wrapper (`look(tier:)`, `glowGraph`, `governor`, `lines`, `encoded`, `digest`), the
  per-palette backdrop check, the `codedParts` loop, the shader include header, the GLSL per-code flag lookup
  `u_X[clamp(code − 1, 0, N − 1)] > 0.5`, and the clue darkening step (which this game does not use).
- Game-specific: the palette enums, the field lists of the look, the run rules, the height rule η(x) and the state
  uniforms.

### D1 — Part codes

- Decision: spec clarification 1, with the frame coded too. Run lengths come from one piece built with the
  compiler's own builders at the snapshot's detail row: frame = two end posts and the ground line (code 0) then the
  wall marks (code 1), scale 4; membrane = strip (code 0) then `mode` mode marks (code 1), scale 4, a mark being a
  sphere when the mode may change and a bevelled cube otherwise; seeds = per seed in level order its bead and, when
  h ≠ 0, its rise (code s + 1), scale 16; sockets = one capsule per seed (code s + 1), scale 16; thorns = one bevelled
  box per thorn (code t + 1), scale 16; walls uncoded. A total that differs from the part's vertex count is
  `GardenLookError.codes(part:)`.
- Rationale: exact and cheap; same rule as R03-G09-05. The frame needs a code because `frameMesh` merges the adjustable
  walls' position marks (spheres) after the two end posts and the ground line, and the wall marks are shaded soft white
  while the posts and the ground line are metal (spec clarification 1 amended at plan).
- Alternatives: codes from positions (a bead touches its rise); a part per seed (draw calls).

### D2 — State uniforms

- Decision: `GardenStateUniforms(snapshot:palette:variety:)`: per bed record b its `heights` (`profile` of the
  record's bed, at most 97 floats) and `left`; `placed` (12: 1 when seed record s has `inSocket`; unused slots 0);
  `snagged` (12: 1 when thorn record t has `snagged`); `solved` = judgement "solved"; per wall its adjustable flag and
  per bed its mode-adjustable flag; the palette and the variety; `seedCount`, `thornCount`. Built from the snapshot's
  records only.
- Rationale: the records are built from the core (R03-G10-04), so the shader portrays the core's truth exactly.
- Alternatives: re-reading `StandingWaveGardenField` in the drawing (a second path to the same truth).

### D3 — Class constants (proposal; fixed by the probe T-002)

albedo 0.30 for every lit class; crestBase 0.12, crestSpan 0.25, solvedGain 3.0 (membrane emission unsolved kept
below the 0.55 threshold by the probe; implemented crestBase 0.20, crestSpan 0.19, see "Tuned at implement" below);
seedCore 1.05 (implemented 1.20; gold (1.0, 0.80, 0.35)), unplaced amber (0.60, 0.40, 0.12)
with cap 0.25; socketCore 0.55 (pale green (0.55, 0.95, 0.70)); warnTint 0.8 (red (1.0, 0.20, 0.15) share), warn cap
0.25; metal cap 0.07; thorn frost (0.10, 0.10, 0.16) albedo, cap 0.07; glass albedo 0.30, glass cap 0.12, film
250 … 520 nm over η, film index 1.45; markCore 0.05 (soft white, cap 0.10). The probe fixes crestSpan, solvedGain,
seedCore and socketCore together so that the SC-002 order holds at the proposed palettes: a placed seed's mean above
the solved membrane's mean (η averaged over the bed) above a lit socket's mean, and the unsolved membrane's whole
face-on colour (lit + specular + emission at the largest pulse) below the 0.55 threshold.

**Probe T-005 (2026-12-25):** the proposal passed on run 1; measured luminances are in plan.md §Implementation
decisions. **Tuned at implement (2026-12-25, runs probe-r2, probe-r3, sim-27-b … sim-27-d):** in the GL stills the
solved membranes' area mean fell below the lit sockets' (swg-081 0.606 < 0.632 at tier 0), because a membrane's area
includes its dim reaches near the nodes. Final constants: crestBase 0.20 and crestSpan 0.19 (the open membrane's
largest face-on peak stays 0.535 < 0.55; the solved floor at η = 0 rises from 0.36 to 0.60), solvedGain 3.0 and
seedCore 1.20 (the placed seed's mean 0.981 stays above the solved membrane's 0.945 and below 1). swg-021 and swg-041
still put the sockets 0.01 … 0.05 above the membranes; SC-R03G1005-002 was amended so the two form one tier.

### D4 — The height rule η(x)

- Decision: X = 8 · x; n = e − a (the bed's length); k = clamp(⌊X − a⌋, 0, n − 1); t = clamp(X − a − k, 0, 1);
  h = (1 − t) · heights[k] + t · heights[k + 1]; η = clamp(|h| ÷ 64, 0, 1). Shader and twin evaluate the same
  expression (`swg_eta` and `GardenPartCodes.eta(x:heights:left:)`).
- Rationale: the strip of R03-G10-04 joins the cell points (X ÷ 8, h(X) ÷ 32) linearly, so the glow and the drawn
  membrane agree at every cell and between them; reading x (not y) keeps the tube ring's thickness offset out of η.
- Alternatives: per-vertex η baked into the mesh (a second channel beside the code); η from the vertex's y (the ring
  is offset by up to 0.02 world units, 0.64 height units).

### D5 — Pulse and film

- Pulse: p = `TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: pulseAmplitude · ripple, position: 0, beat:,
  period: beatPeriod)` = 1 + pulseAmplitude · ripple · sin(2π · b ÷ P), one factor per frame for every membrane; the
  GPU reads it as the uniform `u_pulse` computed on the CPU by the shared rule (the shader's `vc_travellingGain` at
  wave 0 gives the same value; either way one value per frame). The crest gain is crestBase + crestSpan · η · p.
- Film: thickness = filmMin + (filmMax − filmMin) · η at the membrane point through the shared film term; the probe
  checks that the film colours at η = 0, 0.5 and 1 differ pairwise by ≥ 0.05 (SC-007).
- Alternatives: a travelling shimmer along the bed (shows a travelling wave the rules do not have); film by a
  constant per palette (no antinode bands).

### D6 — Palettes (proposal)

| Palette | Crest colour (linear) | Backdrop inner (each channel ≤ 0.05) |
|---|---|---|
| meadow | (0.55, 1.00, 0.60) | (0.010, 0.026, 0.016) |
| tidewater | (0.40, 0.85, 1.00) | (0.006, 0.020, 0.030) |
| dusk | (0.85, 0.65, 1.00) | (0.022, 0.014, 0.030) |
| coral | (1.00, 0.65, 0.55) | (0.030, 0.016, 0.012) |
| frost | (0.85, 0.95, 1.00) | (0.018, 0.022, 0.030) |

Backdrop outer (0.002, 0.002, 0.006) for every palette. An unknown name gives meadow.

### D7 — Safety runs

One beat period (480 frames) at 128 × 128 px through the shared flash counter; Reduce Motion pair at two frame
indices; Reduce Flashing halves intensity and adds the limit pass (shared).

### D8 — Stills

Spec clarification 4: swg-001, swg-021, swg-041, swg-061, swg-081 at target settings, tier 0, beat 0, 256 × 256,
under `docs/apps/standing-wave-garden/stills-lit/<runtime>/`, compared across runtimes with
`scripts/compare_stills.py --dir docs/apps/standing-wave-garden/stills-lit` (2/255). Variety values of each entry
applied.

### D9 — Look encoding and refusal order

- Encoding (`LookEncoding`): header line "swg-look 1", the constants line (`LookEncoding.constantsLine`) of the class
  constants of D3 and the palettes of D6, then one line per tier 0 … 3 with every field of `GardenLook` in schema
  order (shared light, glow and backdrop through their own shared encodings); `digest` = SHA-256 of the UTF-8 lines
  joined by "\n".
- Refusal order (first failure wins, reason code `r3-g10.look`): tier; the shared light's refusal; palette crest
  colours (channel 0 … 1, finite); crest base, span, solved gain; seed and socket cores, warn tint; film min, max
  (min < max), index, share; mark core; pulse amplitude; beat period; backdrop (shared `RadialGradient` refusal per
  palette inner, then outer, each channel ≤ 0.05); glow (shared `GlowSetting` refusal); a variety value outside its
  curriculum range (`GardenVariety`).
