# Implement log: R03-G04-05

Amendments found while implementing, each applied to the documents named.

- **I1 (2026-12-04, T-004/T-005):** research D2 gave `maxStep` as core · 2π (wave ÷ length + rhythm) ÷ P "for a
  position change of at most one length per period". At a fixed position both phases move 1 ÷ P per beat whatever
  the length and |sin a − sin b| ≤ |a − b|, so the bound is |core| · 2π (|wave| + |rhythm|) ÷ P; the length version is
  smaller than the real change for length > 1 and the test would fail. Agent B's draft uses the correct bound (the
  same as Prism Symphony's `voiceGain` documentation); research D2 and T-004 are corrected.
- **I2 (2026-12-04, T-010/T-011):** research D4 capped the whole island colour at 0.26 after adding rock shade; a
  lit rock and crown then both reach the cap and "crown brighter than rock under the same normal" fails. The island is
  now capLuminance(role · base + spec, 0.26) · (rockShade + (1 − rockShade) · flag): the cap applies to the crown and
  the rock is 0.30 of it, so the crown is brighter and both stay ≤ 0.26. Swift twin and GLSL agree (`look-parity`);
  research D4 and plan §Implementation decisions are corrected.
- **I3 (2026-12-04, T-014/T-015):** the strip layout verified in the R03-G04-04 source: body ring i is vertices
  i · (n + 1) … i · (n + 1) + n; with caps the start cap (centre and n ring vertices) follows at m · (n + 1), the end
  cap at (m + 1) · (n + 1); total (m + 2) · (n + 1), not (M + 1 + 2) · (sides + 1) as plan §Analysis amendments
  feared. `membrane` takes a part or a mesh with its bridge index (`membrane(_:bridge:values:sides:)`), so the refusal
  names the bridge; data-model.md updated.
- **I4 (2026-12-04, T-009/T-021):** the encoding has a shading-constants line between the header and the tier lines
  (the caps, albedos, ghost colour, rock shade and storm rim colour are part of the look), so `encoded()` has 6
  lines (7 pieces with the final empty one); data-model.md updated. First digest
  5671f2b773a24f08751967f1987ac8e03a5047caa624d9263f9984729c27eb18 (host-look-2, host-look-3, host-look-pin, look-27,
  look-26), superseded by the tuning of I6.
- **I5 (2026-12-04, T-010):** tolerances: luminance caps are asserted within 1e-9 (the fit and encode round); ghost
  monotonicity in v is asserted on luminance only (a channel may fall while the grey mix rises); the twin's sky
  ambient uses the light's +z up while the world is y-up, matching `LitShading`.
- **I6 (2026-12-04, T-011/T-024):** the first lit stills (lit-27) broke SC-002: the island (0.30 rock) was darker
  than the stones (0.07 against up to 0.13), the glow spilled onto stones and storms next to held membranes (a 19-px
  storm at 0.134 in ha-061), and the crest third of some membranes was darker than the trough third because shimmer,
  rim and albedo outweighed the lift term. Tuned: rockShade 0.60, membraneAlbedo 0.12, stoneAlbedo 0.12,
  stormAlbedo 0.05; rim intensity 0.25, membrane core 1.6, interference 1.0, shimmer amplitude 0.15 / 0.15 / 0.12 / 0.
  The class order is measured on the lit frame before the glow pass (the glow's spill is SC-005's band); spec SC-002,
  research D4, D10, data-model.md and plan §Implementation decisions updated. New digest
  59fa8eed9d77422fd858cf9a5eb3aae7e676097e1a420f676344bfbdf80d60ef (host-look-r3, host-look-pin-2, look-27-r2,
  look-26-r2).
- **I7 (2026-12-04, T-024):** ha-021's short membrane 1 sags behind an island: its visible pixels span lifts −13,881
  … −11,726 of a scale of 30,164 (a v spread of 0.07), so its crest and trough thirds differ by noise. A membrane is
  checked only when its visible lifts span at least a tenth of the scale (v spread 0.2), else skipped and counted like
  one under 60 pixels (lit-27-r4: ha-021 checked 1, skipped 1); spec SC-002 updated.
- **I8 (2026-12-04, T-031, converge round 1):** the GLSL float and vec3 literal helper was copied in four game shader
  files and three parity tests. It is now `GLSLLiteral` in VisualCoreShaderSource (`GLSLLiteralTests`, 4 tests) and
  every copy is gone; Harmonic Helix's guide test keeps its own fixed-point `%.9f` form, which is a different
  literal. Golden frames and shader pins of the three earlier games and the Harmonic Archipelago look digest are
  unchanged (glsl-literal-golden-27-r2, glsl-literal-parity-27); the three package manifests were rewritten for the
  changed file hashes, with their shader pins unchanged.
- **I9 (2026-12-04, T-032 … T-034, converge round 2):** the luminance-preserving fit is `LitShading.fitted`
  (VisualCoreShaderSource) and the shader beat `TravellingWave.reducedBeat` (VisualCoreParameters); Prism Symphony and
  Harmonic Archipelago lost their copies. The GLSL twin `vc_fitLuminance` lives in a new `vc/fit.glsl`, not in
  `vc/lighting.glsl`, because every expanded source that includes lighting (Ripple Clockwork, Harmonic Helix, Prism
  Symphony) is pinned; Harmonic Archipelago's `ha_fitEncode` calls it (fit parity 0/255 in its own
  `FitParityTests`, not in `LightingParityTests` as T-034 said, for the same reason). Prism's `ps_fitEncode`
  stays, with the GLSL comment naming the old `PrismShading.fitted`, because its expanded source is one of the five
  shader pins sealed by R03-G03-09; it moves to `vc_fitLuminance` at Prism's next shader change. Look digests
  (68acff7e… and 59fa8eed…), Prism's golden frames and the five Harmonic Archipelago stills are unchanged.
- **I10 (2026-12-04, T-035, converge round 3):** `ShaderProgram.setIfPresent` (VisualCoreRendering) replaces the
  private optional-write wrappers and inline `uniforms[name] != nil` checks of the four round-three shaders. Each
  call issues the same GL write with the same Float conversion, so golden frames, shader pins, look digests and lit
  stills are unchanged (set-if-present-games-27-r2, 11 suites). The int overload is labelled `int:` so an integer
  literal can never pick it over a float uniform; call sites pass `1.0 : 0.0`. Copies in earlier features (Field
  `appendLittleEndian`, Curriculum `resourceData`, SceneCompiler `describe`/`bounds`, Compiler `squaredDistance`)
  are outside this gate's files and stay for their own features' next change.
- **I11 (2026-12-04, T-036 and T-037, converge round 4):** `MemoryWarningObserver` (VisualCoreRendering) replaces
  the eight identical `observeMemoryWarnings` copies of the round-three lit and geometry drawings. `UnlitFallback`
  replaces the catching `startFallback` of Harmonic Archipelago and Prism Symphony with the same reason texts.
  Ripple Clockwork's and Harmonic Helix's `startFallback` is a different contract: it sets the clue lightness and
  throws the unlit setup error to the host, which their fault suites pin. It is not the copied shape, so those two
  keep it. Memory, fault, golden-frame and lit-still suites of all four games pass unchanged
  (memory-observer-games-a-27, memory-observer-games-b-27).
- **I12 (2026-12-04, T-038 and T-039, converge round 5):** `FieldRangeCheck` (VisualCoreMath) replaces the
  finite-then-range loops of the four round-three looks and the finite loop of `GlowSetting`. VisualCoreEffectsGraph
  gains its first dependency, VisualCoreMath, which is pure and creates no cycle. Ripple Clockwork's `ClockGlow` keeps
  its public fields and `glow.` refusals but is checked by and keeps a `GlowSetting`, whose `graph(reduceFlashing:)`
  it draws: same pass ids, outputs and parameters. Look digests, refusal tests (field-range-looks-host) and golden
  frames (field-range-frames-27) are unchanged.
