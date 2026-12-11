# Research: R03-G09-05 — Polar Waveglass look

## §0 Audit of the shared and game pieces (read from source on 2026-12-11)

- Shared, used unchanged: `LitShading` (`base`, `specular`, `luminance`, `capLuminance`, `fitted`, `encode`) and
  `LitLight`; `GlassShading` (`facing`, `rim`, `film(cosTheta:thicknessNm:filmIndex:…)`, `tint(white:colour:share:)`,
  `colour(tint:albedo:lit:specular:…)`, twin of `vc_glassColour`); `VertexCode.coded(_:runs:scale:)` (scale ≤ 256),
  `VertexCodeRun(count:code:)`, `value(code:scale:)`, `code(uvx:scale:)`, `uncoded`;
  `TravellingWave.gain(core:wave:length:rhythm:position:…)`, `maxStep`, `reducedBeat`;
  `RadialGradient(inner:outer:radius:falloff:)` and `RadialBackdropFrame`; `LookEncoding`; `FrameTimeGovernor`;
  `GlowSetting`; `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`,
  `LitPartRenderScene`; `EffectScene.glowWrapped`; `FlashCounter`, `ParityRun`, `StillProbe`, `ProjectedCoverage`;
  `ShaderProgram.setIfPresent(_:floats:)`. The Phase Prism look of R03-G08-05 (`PhasePrismLook`, `PrismPartCodes`,
  `PrismShading`, `PhasePrismShaders`, `PhasePrismLitDrawing`) is the structural precedent; nothing of it is shared
  code.
- Polar Waveglass (R03-G09-04, verified in `PolarWaveglassSceneCompiler`): the merge orders of the spec's
  clarifications; the detail rows (samples, tube sides, sphere, capsule, bevel segments) (8, 12, 6, 4, 3),
  (6, 10, 5, 3, 2), (4, 8, 4, 3, 2), (2, 6, 3, 2, 1); a sphere of s segments has 4s² + 1 vertices (145, 101, 65, 37);
  the tube, capsule, bevelled box and shard band counts per row are measured by the probe (T-002). The snapshot's
  `rim.radii` (24 integers) and `rim.crests` (ascending spokes), `gates` in gate order with `spoke`, `crest`, `holds`,
  `shards` in shard order with `crossed`, and the `judgement` text ("solved", "gateMissed:…", "crestOutsideWindow:…",
  "strayCrest:…", "shardCrossed:…", "impossible"). `PolarWaveglassSceneCompiler.reach(_:)` gives the reach in world
  units ((base + 16 · Σ largest allowed amplitude) ÷ 64). Gate spokes strictly increase in a valid level.
- Curriculum (R03-G09-03): per entry `palette` (moonglass, tidepool, nacre, aurora, ember) and `variety` (`shimmer`
  0.6 … 1.0, `bloom` 0.8 … 1.2, `ripple` 0.85 … 1.15).

## Decisions

### D0 — Copy check (owner ruling 2026-12-03)

- Decision: nothing moves to VisualCore in this feature.
- Rationale: every generic piece the look needs is already shared (§0). Per-run state flags as uniform arrays indexed
  by the decoded code (Bessel Fountain's `u_crowns`, Phase Prism's `u_rings`) need no helper beyond `VertexCode` and
  `ShaderProgram.setIfPresent(_:floats:)`. The polar radius rule ρ(θ) is the linear interpolation of
  `MeshOutline.polar` (already shared) evaluated at an angle; the angle-to-sector arithmetic is four lines, and no
  second game draws a polar rim, so a shared GLSL helper would have one consumer. The rim glow by radius, the bead,
  gate and shard states and the palettes are Polar Waveglass's own.
- Alternatives: a shared `vc_polarRadius` GLSL function with a twin (one consumer; revisit if a second polar game
  appears); a shared "flag array by code" type (one line of setup per game).

### D1 — Part codes

- Decision: spec clarification 1. Run lengths come from one piece built with the compiler's own builders at the
  snapshot's detail row: rim = tube (code 0) then one sphere per crest (codes 1 … crests); gates = one capsule per gate
  (code g + 1); shards = one band per shard (code s + 1); lens = centre sphere or lock box (0), pointer capsule (1),
  `petals` marks (2), `amplitude` marks (3), a mark being a sphere when its dial turns and a bevelled cube otherwise. A
  total that differs from the part's vertex count is `WaveglassLookError.codes(part:)`.
- Rationale: exact and cheap; same rule as R03-G08-05.
- Alternatives: codes from positions (a bead touches the tube at its crest); a part per bead (draw calls).

### D2 — State uniforms

- Decision: `WaveglassStateUniforms(snapshot:level:palette:variety:)`: `radii` (24 floats, the rim record), `reach`
  (base + 16 · Σ largest allowed amplitude, radius units), `beads` (12: 0 held, 1 misplaced, 2 stray, for the crests in
  ascending order; unused slots 0), `gates` (12: 1 holds), `shards` (24: 1 crossed), `solved` = judgement "solved",
  the palette and the variety. Built from the snapshot's records only; a crest's state reads the gate record with that
  spoke.
- Rationale: the records are built from the core (R03-G09-04), so the shader portrays the core's truth exactly.
- Alternatives: re-reading `PolarWaveglassRim` in the drawing (a second path to the same truth).

### D3 — Class constants (proposal; fixed by the probe T-002)

albedo 0.30 for every lit class; rimBase 0.20, rimSpan 0.30, solvedGain 2.5 (rim emission unsolved at most 0.50 times
the rim colour's luminance, kept below the 0.55 threshold by the probe); beadCore 1.05 (gold (1.0, 0.80, 0.35)),
misplaced amber (0.60, 0.40, 0.12) with cap 0.25; gateCore 0.9 (pale cyan (0.55, 0.95, 1.0)); warnTint 0.8 (red (1.0,
0.20, 0.15) share), warn cap 0.25; metal cap 0.07; shard frost (0.10, 0.10, 0.16) albedo, cap 0.07; glass albedo 0.30,
glass cap 0.12, film 250 … 520 nm over ρ, film index 1.45, film edge power 0; pointerCore 0.20. The probe fixes rimSpan,
solvedGain, beadCore and gateCore together so that the SC-002 order holds at the proposed palettes: a held bead's mean
above the solved rim's mean (ρ averaged over the rim) above a holding gate's mean, and the unsolved rim's whole face-on
colour (lit + specular + emission at the largest shimmer) below the 0.55 threshold.

**Tuned by the probe (T-002, 2026-12-11):** rimBase 0.12, rimSpan 0.20, solvedGain 3.5, gateCore 0.55, pointerCore
0.05, and a lens cap of 0.10 for the lens glass and pointer. The other values are as above. The measured luminances
are in plan.md §Implementation decisions.

### D4 — The polar radius rule ρ(θ)

- Decision: θ = atan2(y, x) reduced to [0, 2π); u = 24 θ ÷ 2π; j = min(⌊u⌋, 23); t = u − j; r = (1 − t) r(j) +
  t r((j + 1) mod 24); ρ = clamp(r ÷ reach, 0, 1). A point with x² + y² < 1e-8 takes ρ of spoke 0. Shader and twin
  evaluate the same expression (`pw_rho` and `WaveglassPartCodes.rho(x:y:radii:reach:)`).
- Rationale: the outline of R03-G09-04 is exactly this interpolation at sample angles (`MeshOutline.polar`), so the
  glow and the drawn rim agree at every spoke and between them.
- Alternatives: per-vertex ρ baked into the mesh (a second channel beside the code, and a disk copy per look change);
  a smooth (cosine) interpolation (the drawn outline is linear, so the glow would disagree with the shape).

### D5 — Shimmer position and film

- Shimmer: position = θ ÷ 2π for rim and beads (from the world position), so the crest of the shimmer runs
  counter-clockwise around the rim; other parts take no shimmer. The ripple variety scales the length (rounded to a
  whole number of waves per turn so the wave closes at spoke 0; plan §Implementation decisions), the shimmer variety the
  amplitude.
- Film: thickness = filmMin + (filmMax − filmMin) · ρ(θ) at the disk point through the shared film term; the probe
  checks that the film colours at ρ = 0, 0.5 and 1 differ pairwise by ≥ 0.05 (SC-007).
- Alternatives: world y as the shimmer position (couples it to the lens row); film by a constant per palette (no
  petal bands).

### D6 — Palettes (proposal)

| Palette | Rim colour (linear) | Backdrop inner (each channel ≤ 0.05) |
|---|---|---|
| moonglass | (0.75, 0.85, 1.00) | (0.016, 0.020, 0.034) |
| tidepool | (0.35, 0.95, 0.85) | (0.006, 0.024, 0.026) |
| nacre | (1.00, 0.85, 0.92) | (0.026, 0.020, 0.024) |
| aurora | (0.45, 1.00, 0.55) | (0.010, 0.026, 0.018) |
| ember | (1.00, 0.70, 0.45) (tuned by the probe; was (1.00, 0.45, 0.35)) | (0.032, 0.014, 0.008) |

Backdrop outer (0.002, 0.002, 0.006) for every palette. An unknown name gives moonglass.

### D7 — Safety runs

One beat period (480 frames) at 128 × 128 px through the shared flash counter; Reduce Motion pair at two frame
indices; Reduce Flashing halves intensity and adds the limit pass (shared).

### D8 — Stills

Spec clarification 4: pw-001, pw-021, pw-041, pw-061, pw-081 at target settings, tier 0, beat 0, 256 × 256, under
`docs/apps/polar-waveglass/stills-lit/<runtime>/`, compared across runtimes with `scripts/compare_stills.py --dir
docs/apps/polar-waveglass/stills-lit` (2/255). Variety values of each entry applied.

### D9 — Look encoding and refusal order

- Encoding (`LookEncoding`): header line "pw-look 1", the constants line (`LookEncoding.constantsLine`) of the class
  constants of D3 and the palettes of D6, then one line per tier 0 … 3 with every field of `WaveglassLook` in schema
  order (shared light, glow and backdrop through their own shared encodings); `digest` = SHA-256 of the UTF-8 lines
  joined by "\n".
- Refusal order (first failure wins, reason code `r3-g09.look`): tier; the shared light's refusal; palette rim
  colours (channel 0 … 1, finite); rim base, span, solved gain; bead and gate cores, warn tint; film min, max (min <
  max), index, share; pointer core; shimmer length, amplitude, rhythm, then their sum ≤ 0.8; beat period; backdrop
  (shared `RadialGradient` refusal per palette inner, then outer, each channel ≤ 0.05); glow (shared `GlowSetting`
  refusal); a variety value outside its curriculum range (`WaveglassVariety`).

## Implement round 2 (2026-12-11): the classes measured in each tier-0 still (SC-R03G0905-002)

`PROBE lit-order` compares the mean luminance of each class present with at least 4 measured pixels; a class under 4
pixels is skipped and counted. On iOS 27.2 (run-check sim-27) the beads, rim, disk, lenses and backdrop were measured
in 5 of 5 stills, the gates in 3 of 5 (pw-001, pw-021, pw-061; under 4 pixels at pw-041 and pw-081) and the frame's
metal in 4 of 5 (under 4 pixels at pw-081). Every measured order held. The rim comparison between the largest- and
smallest-radius spokes (`PROBE lit-rim-spokes`) first ran on pw-081 at the four tiers only; since implement round 3
(T-028) it runs on all 5 tier-0 stills and holds on iOS 27.2 and 26.5 alike (far against near: pw-001 0.999 / 0.712,
pw-021 0.991 / 0.729, pw-041 0.808 / 0.613, pw-061 0.947 / 0.648, pw-081 0.862 / 0.584), stills byte-unchanged.
The stills' SHA-256 are stored in `SHA256SUMS` beside them (run-check stills-compare-sums).

## CI outcome (T-R03G0905-023, 2026-12-11)

- Run 48826083673 (R03-G09-04's T-021 commits; the first with `round03-host-tests` in parts a, b and c) completed with
  success before this gate's push, every job green; run 48827948711 (R03-G09-04's record) was still pending.
- This gate's push starts the next `ci` run; its outcome is read with `gh run list --workflow ci` at the next gate,
  which fixes any failure first.
