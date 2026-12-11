# Research: R03-G08-05 — Phase Prism look

## §0 Audit of the shared and game pieces (read from source on 2026-12-10)

- Shared, used unchanged: `LitShading` (`base`, `specular`, `luminance`, `capLuminance`, `fitted`, `encode`) and
  `LitLight`; `GlassShading` (`facing`, `rim`, `film(cosTheta:thicknessNm:filmIndex:strength:)`, zero for strength
  ≤ 0, `tint(white:colour:share:)`, `colour(tint:albedo:lit:specular:…)`, twin of `vc_glassColour`);
  `VertexCode.coded(_:runs:scale:)` (scale ≤ 256), `VertexCodeRun(count:code:)`, `value(code:scale:)`,
  `code(uvx:scale:)`, `uncoded`; `TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep`,
  `reducedBeat`; `RadialGradient(inner:outer:radius:falloff:)` and `RadialBackdropFrame`; `LookEncoding`;
  `FrameTimeGovernor`; `GlowSetting`; `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`,
  `LitDrawingLifecycle`, `LitPartRenderScene`; `EffectScene.glowWrapped`; `FlashCounter`, `ParityRun`, `StillProbe`,
  `ProjectedCoverage`; `ShaderProgram.setIfPresent(_:floats:)`.
- Phase Prism (R03-G08-04, verified in `PhasePrismSceneCompiler`): the merge orders of clarification §0 of the spec;
  the detail rows (sphere, band, capsule, bevel segments) (6, 48, 4, 3), (5, 36, 3, 2), (4, 24, 3, 2), (3, 16, 2, 1);
  a sphere of s segments has 4s² + 1 vertices (145, 101, 65, 37), a band 5 (s + 1) (245, 185, 125, 85); the bevelled
  box and capsule counts per row are measured by the probe (T-002). The snapshot's `lights[p].numerators` is
  row-major over layers 1 … L and lanes, `rings` in packet then bead order with `full`, `cages` in trap order with
  `lit`, `chambers` with `dial`, and `judgement` text.

## Decisions

### D0 — Copy check (owner ruling 2026-12-03)

- Decision: nothing moves to VisualCore in this feature.
- Rationale: every generic piece the look needs is already shared (§0). Per-run state flags as uniform arrays
  indexed by the decoded code (Bessel Fountain's `u_crowns[17]`, `u_lids[8]`; here `u_rings`, `u_cages`,
  `u_intensity`) need no helper beyond `VertexCode` and `ShaderProgram.setIfPresent(_:floats:)`. The thin-film term is
  already used by Color Alchemy Spires, Gradient Locksmith and Bessel Fountain through `GlassShading`. The facet glow
  over exact intensities n ÷ 4^k and the packet, ring and cage colours are Phase Prism's own.
- Alternatives: a shared "flag array by code" type (one line of setup per game; no logic to share); lifting the
  facet glow (no second game has facet intensities).

### D1 — Part codes

- Decision: clarification 1. Run lengths come from one piece built with the compiler's own builders at the snapshot's
  detail row: light runs of 4s² + 1 per lit facet (code f + 1); rings runs of 5 (b + 1) per bead (code r + 1); cages
  runs of 4 capsules per trap (code t + 1); chamber runs body box, arm × sphere, hub sphere or lock box, pointer
  capsule (codes 0, 1, 2, 3); source runs emitter sphere, harmonic × sphere, collar band (codes 0, 1, 2). A total that
  differs from the part's vertex count is `PrismLookError.codes(part:)`.
- Rationale: exact and cheap; same rule as R03-G07-05.
- Alternatives: codes from positions (fragile at coarse rows); a part per bead (draw calls).

### D2 — State uniforms

- Decision: `PrismStateUniforms(snapshot:level:)`: per packet 48 floats n ÷ 4^k (0 for dark or absent facets), 24 ring
  flags, 12 cage flags, the dial per chamber, `solved` = judgement "solved", and the palette index (the drawing's
  palette argument from the curriculum entry; the level has no palette). Built from the snapshot's records only.
- Rationale: the records are built from the core (R03-G08-04), so the shader portrays the core's truth exactly.
- Alternatives: re-reading `PhasePrismCrystal` in the drawing (a second path to the same truth).

### D3 — Class constants (proposal; fixed by the probe T-002)

albedo 0.30 for every lit class; beadBase 0.15, beadSpan 0.28, solvedGain 2.5; ringCore 1.05, dimLevel 0.10 (dim
ring gold scale), ring cap 0.25; cageTint 0.8 (red share), cage cap 0.25; metal cap 0.07; glass albedo 0.30, film
thicknesses 250, 330, 410, 490 nm for dials 0 … 3, film index 1.45; pointerCore 0.20; sourceCore 0.15; glass cap
0.12 (added by the probe). Tuned at implement from beadSpan 0.35, solvedGain 3.0, ringCore 1.4 (plan.md
§Implementation decisions): those took a full ring and a solved bead past linear luminance 1, which the shared fit
turns white, and the whole face-on colour of an unsolved bead peaked at 0.594. Measured with the tuned constants:
unsolved face-on peak 0.525 < 0.55 (the glow threshold), least solved emission 0.564 and solved face-on floor 0.634
> 0.55, full ring mean 0.957 (face-on 0.960); sources about 0.11 above their lit
base. Luminances of the packet colours: cyan 0.733, magenta 0.524, amber 0.731.

### D4 — Shimmer position

- Decision: position = k ÷ L for a bead of layer k of a level of L layers (decoded from the facet code), so the crest
  moves from the source row downward; the source part uses position 0.
- Alternatives: world y (couples the shimmer to the layout constants of R03-G08-04).

### D5 — Film per dial

- Decision: four film thicknesses, one per dial, through the shared film term at the glass's facing; the probe checks
  that the four linear colours differ pairwise by ≥ 0.05 (SC-007).
- Alternatives: a hue per dial (a second colour channel competing with the packet colours).

### D6 — Palette backdrops (proposal)

inner colours, each channel ≤ 0.05: quartz (0.020, 0.018, 0.030), citrine (0.030, 0.022, 0.008), amethyst
(0.022, 0.010, 0.035), sapphire (0.008, 0.016, 0.040), opal (0.018, 0.026, 0.030); outer (0.002, 0.002, 0.006).

### D7 — Safety runs

One beat period (480 frames) at 128 × 128 px through the shared flash counter; Reduce Motion pair at two frame
indices; Reduce Flashing halves intensity and adds the limit pass (shared).

### D8 — Stills

Clarification 4: pp-001, pp-021, pp-041, pp-061, pp-081 at target settings, tier 0, beat 0, 256 × 256, under
`docs/apps/phase-prism/stills-lit/<runtime>/`, compared across runtimes with `scripts/compare_stills.py` (2/255).

### D9 — Look encoding and refusal order

- Encoding (`LookEncoding`): header line "pp-look 1", the constants line (`LookEncoding.constantsLine`) of the class
  constants of D3, then one line per tier 0 … 3 with every field of `PrismLook` in schema order (shared light, glow
  and backdrop through their own shared encodings); `digest` = SHA-256 of the UTF-8 lines joined by "\n".
- Refusal order (first failure wins, reason code `r3-g08.look`): tier; the shared light's refusal; packet colours
  (channel 0 … 1, finite); bead base, span, solved gain; ring core, cage tint; film thicknesses, index, share; source
  and pointer cores; shimmer length, amplitude, rhythm, then their sum ≤ 0.8; beat period; backdrop (shared
  `RadialGradient` refusal per palette inner, then outer, each channel ≤ 0.05); glow (shared `GlowSetting` refusal).

## D10 — CI after the push (T-R03G0805-023, 2026-12-10)

The `ci` run 48702447084 on 56563e95a (the R03-G08-04 commits) completed with every job green (app-build, checks,
host tests, both halves of round two and round three, simulator-build). The R03-G08-05 implement commits went out at
6d4d89d87; their `ci` run 48708587025 was queued at the record and is read at the next gate before any further push.
The local half-b run (ci-local-b) passed 8 test runs, the largest 150 s.
