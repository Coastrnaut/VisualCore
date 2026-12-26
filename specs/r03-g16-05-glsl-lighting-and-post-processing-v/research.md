# Research: R03-G16-05 — Color Vaults lit look

Every number below that is not a citation comes from the g1605 model (`.autonomy/private/lead-scripts/g1605`,
`python3 run_all.py` from the repository root, 131 lines, prediction digest `4e91f8f7…f7007`, proposed look-table
digest `5c9ae0cc…3d0b30`, re-run on 2026-12-26 at plan: both unchanged). Sources were read at HEAD `efdc13929`; since
the spec's HEAD `6c1c8d0e5` only `Packages/ExperiencesRound03/Package.swift` and `.github/workflows/ci.yml` changed
(R03-G17-04: Photon Orchard to group a), and since R03-G16-04's record `054ed5ba8` only R03-G17-04's lift
`MeshOutline.hueGlyph` (commit `c5bd6e3c7`, Color Vaults' beacons adopted bit for bit, API 6,512 → 6,513).

## §0 Audit of the shared and game pieces (read from source on 2026-12-26)

- Used unchanged (VisualCore): `LitLight`, `LitShading.base`, `specular`, `luminance`, `capLuminance`, `fitted`,
  `encode` (VisualCoreShaderSource/LitShading.swift); `GlassShading.tint(white:colour:share:)` (:55) and
  `colour(tint:albedo:lit:specular:normal:toViewer:rimPower:rimIntensity:thicknessNm:filmIndex:filmStrength:
  edgePower:)` (:65); `HueWheel.z12` (VisualCoreParameters/HueWheel.swift:24), `linear(step:)` (:86), `uniforms`
  (:97), `linear(wrapping:)` (:107); `TravellingWave.gain(core:wave:length:rhythm:position:…)` (:30) and `maxStep`;
  `RadialGradient(inner:outer:radius:falloff:)` (:39) and `color(at:)` (:76), `firstChannel(above:prefix:)`,
  `RadialGradientError.prefixed`; `VertexCode.coded(_:runs:scale:)` (VisualCoreScenes/VertexCode.swift:71),
  `uncoded` (:47), `value(code:scale:)` (:103), `code(uvx:scale:)` (:113), `cappedTube(_:start:points:sides:)` (:137;
  a capped tube is (points + 2) · (sides + 1) vertices, the two fans last); `LookEncoding` (VisualCoreMath:
  `number`, `vector`, `line`, `digest`), `LookEncoding.constantsLine`, `FieldRangeCheck.firstRefusal`; `GlowSetting`
  (VisualCoreEffectsGraph/GlowSetting.swift:28; `softStartAbove`, cap rule "softStart", `graph(reduceFlashing:)`
  :119) and its `encodingFields`; `FrameTimeGovernor(level:levelCount:budget:)` (VisualCoreDiagnostics);
  `UniformArrayPadding.padded(_:count:)` (VisualCoreShaderSource); `ProjectedCoverage` (VisualCoreScenes);
  `FlashCounter` (VisualCoreTestSupport); `HueStep.isOnArc(from:width:)` (VisualCoreMath/HueStep+Arc.swift:14),
  `HueStep.glyph` (HueRing.swift).
- Used unchanged (VisualCoreRendering package): `LitPartDrawing`, `LitPart`, `LitProgramSource.expanded`
  (LitPartDrawing.swift), `LitProgramSource.table(programs:vertex:vertexName:fragment:fragmentName:backdrop:)` and
  `lookup(_:classIndex:game:vertex:vertexName:fragmentName:)` with `LitBackdropProgram` (LitProgramTable.swift:9, :35,
  :55), `LitProgramUniforms.vertex` (outputs `v_normal`, `v_toViewer`, `v_uv`, `v_world`), `lightDeclarations`,
  `setLight`, `setCamera`, `frame`; `LitDrawingLifecycle`, `LitPartRenderScene`, `LitLifecycleControl`;
  `CodedPartCache` (`code(_:key:source:label:coding:)`); `RadialBackdropFrame` (`centre`, `vertexSource`,
  `fragmentSource(prefix:colour:)`, `halfDiagonal`, `setFrame`, `setGradient`); `StillProbe`, `ParityRun`;
  `ShaderBundle.visualCoreIncludes` (every `GLSL/vc/*.glsl`, copied as a resource folder); target VisualCoreEffects:
  `EffectScene.glowWrapped(content:glow:reduceFlashing:)`, `glowGraph`, `applyGlow` (EffectSceneGlow.swift) and
  `GlowLitScene` (GlowLitScene.swift; `litDrawing(of:)`, `apply(_:reduceFlashing:to:)`; a conformer supplies
  `setLook(_:)`, `setReduceFlashing(_:)` and the **static** `glow(of:)`, :21 … :25), and `LitPartRenderScene`
  (LitPartRenderScene.swift:81; a public conformer supplies the public witnesses `litLifecycle`, `litContent`,
  `unlitDrawing()` and `drawLit(_:content:)`, as Polar Waveglass's drawing at :170, :490, :618, :632).
  `ShaderProgram` is `@MainActor` (ShaderProgram.swift:30), so every uniform writer is `@MainActor` (analyze A2).
- GLSL used unchanged: `vc/lighting.glsl`, `vc/fit.glsl`, `vc/color.glsl`, `vc/glass.glsl`, `vc/glassfilm.glsl`
  (`vc_glassFilmFlat`, the edge-power-0 film), `vc/hue.glsl` (`vc_hueWheel`, gamut bisection), `vc/wave.glsl`,
  `vc/radial.glsl`, `vc/code.glsl`.
- Structural precedent (never imported): Standing Wave Garden's look of R03-G10-05 (`StandingWaveGardenLook`,
  `GardenPartCodes`, `GardenShading`, `StandingWaveGardenShaders` with `programSource(classIndex:)` over the shared
  table, `StandingWaveGardenLitDrawing` with `CodedPartCache` and `GlowLitScene`) and Polar Waveglass's of
  R03-G09-05 (the gate record this plan copies: probe first, twin, digest under the RECORD rule, parity, stills).
- Color Vaults (R03-G16-04, verified in source): `VaultSceneSnapshot` (ColorVaultsScene.swift:253) with parts in the
  order vault 0, gate 1 … n − 1, lights 0 (only when an inner chamber is lit), targets 0, clashes 0 (only when a wall
  clashes); records `VaultChamberRecord` (:56: chamber, parent, depth, hue, lit), `VaultGateRecord` (:89: gate,
  shift, filterStart, filterWidth, pinned, blocked :101), `VaultTargetRecord` (:124: chamber, target, holds), `lights`,
  `clashes`, `judgement` (:275), `detailTier` (:261); `VaultSceneDetail.table` (four rows); `VaultSceneCache`
  (ColorVaultsSceneCompiler.swift:559; `snapshot(setting:tier:)` :626); `layout(_:)` (:123, `VaultRoom` x, z,
  radius, depth, bottom, top; radius 4.0 · 0.38^depth); `camera(_:)` (:188); builders `vaultMesh` (:227, one
  hexagonal `flatPrism` per chamber), `gateMesh` (:260, `Mesh.sectorRing` of 12 tiles then `Mesh.dialMark`),
  `lightsMesh` (:311, one capped `Mesh.tube` per lit inner chamber, Q + 1 path points), `targetsMesh` (:348, beacon
  prism then marks per targeted inner chamber), `clashesMesh` (:375, capsules). `ColorVaultsGeometryDrawing`
  (Experience, flat roles) is the fallback. The curriculum entry carries `palette` and `variety`
  (ColorVaultsCurriculum.swift:425, :427; ranges ColorVaultsCompiler.swift:1083–1091).

- Contract compile (T-R03G1605-002, 2026-12-26; scratch, not evidence): a copy of Packages/VisualCore,
  Packages/VisualCoreRendering and Packages/ExperiencesRound03 at `80b5f975d` without `.build`, `External` linked,
  with lamp.md's two files verbatim, the three Scene files and two Experience files (`#if os(iOS)`) holding every
  declaration of look.md with trivial bodies, test stubs of the frozen list and T-016's Package.swift dependencies.
  `swift build --build-tests` of VisualCore and of ExperiencesRound03: exit 0; the simulator `build` and
  `build-for-testing` of ExperiencesRound03-Package on generic-sim through `xcodebuild_package.py`: exit 0, so the
  static `glow(of:)`, the four `LitPartRenderScene` witnesses and the `@MainActor` writers compile. No contract
  signature changed. `check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults` reads 390 = 303 + 87
  (0 undocumented), not 391: `fallbackReason` comes from the `LitPartRenderScene` extension and is not redeclared.
  The type-only static constants take initialisers, and grouped constants stay one declaration per group. The
  constants line is `LookEncoding.constantsLine`. VisualCore's whole scan reads 6,514 (0 undocumented).

## D0 — Copy check (owner ruling 2026-12-03, clarify Q4/Q6)

- Decision: lift the lamp term `colour · (albedo · base + core) + specular` as `LitShading.lamp(colour:albedo:base:
  specular:core:)` (new file `LitShading+Lamp.swift`) with its GLSL twin `vc_litLamp` (new file `GLSL/vc/lamp.glsl`).
  Nothing else moves.
- Evidence (grep of `* (<albedo> * lit + SIMD3<Double>(repeating:` over the round-three Scene folders, 2026-12-26):
  Bessel Fountain `FountainShading.swift` 7 sites (:166, :173, :176, :281, :283, :299, :371), Color Alchemy Spires
  `SpireShading.swift` 2 (:154, :240), Gradient Locksmith `LockShading.swift` 6 (:157, :161, :164, :234, :238, :241),
  Phase Prism `PrismShading.swift` 8 (:145 … :225), Polar Waveglass `WaveglassShading.swift` 7 (:200, :205, :284,
  :289, :292, :294, :299), Standing Wave Garden `GardenShading.swift` 3 (:197, :201, :205): 33 sites in six games.
  Color Vaults uses it for seven classes in six formulas: pointerPass, tube, beaconHeld, beaconDim, starHeld, and
  starLit and clash, which share the warn formula (the spec said eight classes and named only three games; corrected
  in the spec at plan).
- Not lifted: the hue-normalised pool (no second game has nested rooms), the tile and pointer states, the tube sweep
  (`HueWheel.linear(step:)` at a fractional step is already shared), the palettes.
- Alternatives: a Color Vaults copy (rule 13 forbids; six games already write it); forced adoption by the sealed
  games (their recorded stills and shader pins would have to be re-sealed; rule 10).

## D1 — Part codes (clarify Q1)

- Decision: `VertexCode.coded(_:runs:scale: 16)` per part, runs by R03-G16-04's merge order and the shared builders'
  exact vertex counts at the snapshot's detail row:
  - vault: code c for chamber c, 36 vertices each (hexagonal prism) on every row;
  - gate k: code i for tile i (6 · (2a + 2) vertices, a the row's arc steps: 60, 48, 36, 24), then code 12 for the
    pointer (a sphere 4s² + 1: 145, 101, 65, 37; a cube when pinned 6(2b + 2)² − 4: 380, 212, 212, 92);
  - lights: code j for the j-th lit inner chamber, (Q + 3)(sides + 1) vertices (209, 135, 77, 45), each tube then
    re-marked by `VertexCode.cappedTube(_:start:points: Q + 1, sides:)` so its fans read s = 0 and s = 1;
  - targets: code t for the t-th targeted inner chamber, 6 · outline points + marks · (4s² + 1) vertices;
  - clashes: not coded (one class).
- A total that differs from the part's vertex count, or a `cappedTube` refusal, is `VaultLookError.codes(part:)`;
  the drawing then uses `VertexCode.uncoded` for that part and names it in `codeReason`.
- Model over the 200 curriculum scenes (start and target): largest codes vault 11, gate 12, lights 10, targets 5 (all
  below 16); rooms ≤ 12, tubes ≤ 11, targets ≤ 6; 1,275,278 coded vertices at row 0 in all, at most 15,647 in one
  scene.
- Alternatives: one part per chamber, tile or tube (up to 11 + 11 · 13 more draw calls); codes from positions (a
  child floor overlaps its parent's).

## D2 — State uniforms (clarify Q2)

- Decision: `VaultStateUniforms(snapshot:level:palette:variety:)` built from the records and the judgement only:
  `rooms` (12 × (x, z, radius of `layout`, record hue)), `roomLit` (12 × 0/1), per gate `tiles` (12 × 1 when
  `HueStep(i).isOnArc(from: HueStep(wrapping: filterStart), width: filterWidth)`) and `pointer` (pass = parent record
  lit and gate not `blocked`; the chamber's hue), `tubes` (11 × (parent's record hue, gate shift δ) for the lit inner
  chambers in chamber order), `targets` (11 × (stored target 0 … 12, holds)), `solved` (judgement == "solved"),
  `counts` (rooms, tubes, targets), `palette`, `variety`.
- Rationale: the records are built from the core by R03-G16-04, so the shader portrays the core's truth; a turn
  changes uniforms and recodes only the parts the cache rebuilt.
- Model over the 200 scenes (start / target): lit floors 436 / 486, dark floors 117 / 67, passing pointers 336 / 386,
  closed pointers 117 / 67, tubes 336 / 386, held hue targets 70 / 264, dim hue targets 194 / 0, held dark targets
  19 / 24, failing dark targets 5 / 0, clash bars 20 / 0; every target holds and the judgement is "solved" at every
  stored target.
- Alternatives: re-reading `ColorVaultsField` in the drawing (a second path to the same truth); arcs in GLSL
  (shaders only portray truth).

## D3 — Classes and constants (clarify Q3; fixed by the probe at implement)

- Twelve surface cases and the backdrop (spec §Classes), with base = `LitShading.base`, spec = grey
  `LitShading.specular`, h = `HueWheel.z12.linear(step:)`, lamp = `LitShading.lamp`, warn =
  `GlassShading.tint(white: steel, colour: red, share: warnTint)`:
  floorLit unsolved capLuminance(G + P, 0.25); floorLit solved capLuminance(G, 0.12) + solvedGain · P; floorDark
  capLuminance(h · albedo · base + spec, 0.07); tileOpen capLuminance(glass at filmMax, 0.20); tileFilter
  capLuminance(h_i · filterAlbedo · base + spec, 0.07); pointerPass capLuminance(lamp(h, 0.30, pointerCore), 0.25);
  pointerClosed capLuminance(steel · albedo · base + spec, 0.07); tube lamp(h(s), 0.15, tubeCore · g(s)) uncapped;
  beaconHeld lamp(h_t, 0.30, beaconCore); beaconDim capLuminance(lamp(h_t, 0.30, dimLevel), 0.25); starHeld
  lamp(frosted, 0.30, starCore); warn (failing dark target and clash) capLuminance(lamp(warn, 0.30, dimLevel), 0.25);
  backdrop `RadialGradient.color(at: q)`; then `fitted` and `encode`.
  G = `GlassShading.colour`(tint(frosted, h, floorTint), film thickness filmMin + (filmMax − filmMin) · clamp(q),
  edge power 0) — on the GPU `vc_glassFilmFlat`; P = (h ÷ Y(h)) · poolLevel · poolGlow · w(q).
- Constants (one owner, `VaultShading`, read by the GLSL): steel (0.78, 0.80, 0.85), frosted (0.90, 0.92, 0.95), red
  (1.0, 0.20, 0.15), albedo 0.30, tube albedo 0.15, cap 0.25, metal cap 0.07, floor cap 0.25, tile cap 0.20, glass
  cap 0.12, rim power 2.5, rim intensity 0.35, glow threshold 0.55, film edge power 0.
- Model checks at the proposed values: base luminance 0.030722 (facing −z) … 1.002944 (facing the key); soft start
  0.275 above the largest cap 0.25; tube at gain 1 ≥ 0.557730 over 48 fractional steps, trough ≤ 0.475348, crest ≤
  0.922465; held hue target 0.559509 … 0.759074; held dark target 0.605111 … 0.872859; solved pool centre 0.56 … 0.96;
  every capped class ≤ 0.25; warn colour (0.956, 0.320, 0.290), Y 0.453048.
- Probe acceptance (T-probe): with pulse and rhythm amplitudes 0, over 64 fixed normals facing a fixed view: held
  targets and tubes (gain 1) above lit floors, lit floors above dark floors, every class above the backdrop centre,
  every compared mean below 1; every capped class's maximum at or below its cap; tube at gain 1, held targets and the
  solved pool centre reach 0.55 face-on; else only cores, albedos, poolLevel, solvedGain, dimLevel and the film
  range are adjusted, each inside its spec §Input schema range, and the probe reruns (`probe-a2` …); the caps (0.25,
  0.07, 0.20, 0.12) and the glow threshold 0.55 are requirement values of FR-003, FR-004, FR-006 and the tier table
  and are never tuned (soft start 0.275 stays above the largest cap); the tuned values are written here and in the
  plan.

- Probe at implement (2026-12-26, `R03-G16-05.probe-r2`, exit 0, 2 tests in 1 suite; the first `probe` exited 1
  at link time because T-016's `Package.swift` diff was not yet applied): run lengths per detail row 0 … 3 (hexagon,
  tile, sphere, cube, tube) 36/60/145/380/209, 36/48/101/212/135, 36/36/65/212/77, 36/24/37/92/45, equal to D1.
  Class luminance mean/max over 64 normals facing the view (0, 0.6, 0.8): floorLit unsolved 0.248194/0.25, solved
  0.379592/0.796527, floorDark 0.040248/0.07, tileOpen 0.2/0.2, tileFilter 0.040248/0.07, pointerPass
  0.223734/0.25, pointerClosed 0.051606/0.07, tube (gain 1) 0.623329/0.793467, beaconHeld 0.646235/0.840192,
  beaconDim 0.223734/0.25, starHeld 0.716432/0.919001, warn 0.245591/0.25; backdrop centres prism 0.018294, amber
  0.023540, glacier 0.019890, orchid 0.017126, ember 0.017819. Glow reach face-on: tube 0.579538, beaconHeld 0.603046,
  starHeld 0.720635, solved pool centre 0.82. Acceptance holds at the proposed constants (held targets and tubes above
  lit floors above dark floors above every backdrop centre, every mean below 1, every capped maximum at its cap, all
  four reaches ≥ 0.55), so no constant was tuned. The held maxima exceed the model's upper ends (0.759, 0.873) because
  the probe adds the grey specular, which the model leaves out.
- As installed (T-R03G1605-046, `HEAD`): the constants above are `VaultShading.swift:46` … `:61` unchanged, encoded in
  that order by `constants` (:65); the class formulas are `linear(class:…)` (:152) with the lamp at :190 … :205; the
  same probe lines print on iOS 27.2 and 26.5 (`sim-27`, `sim-26`); the look digest built from these values is pinned
  `5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30`. Two class rules were made exact at implement:
  a lights code at or past `tubeCount` takes the warn class (:271 … :272; I2, "the warn class"), and the dark target
  is a stored target in [11.5, 12.5) on the GPU, the twin's `rounded() == 12` (`ColorVaultsShaders.swift:376` …
  `:379`; I3).

## D4 — Tube sweep and pulse (clarify Q8)

- Decision: colour at arc fraction s = `HueWheel.z12.linear(step: hue_parent + δ · s)` (CPU) and `vc_hueWheel(hue_p
  + δ · s, u_wheel…)` (GPU); core = tubeCore · `TravellingWave.gain(core: 1, wave: pulseAmplitude, length:
  pulseLength · tubePulse, rhythm: rhythmAmplitude, position: s, beat:, period: beatPeriod)`; the beat is the frame
  index modulo the period, Reduce Motion holds 0. At s = 1 the colour equals the child's record hue colour (model:
  722 of 722 tubes; δ = 0 gives a constant colour).
- Alternatives: the child's hue alone (hides the turn; counterexample 3); a linear RGB blend (leaves the wheel and
  greys mid-tube); a wall-clock pulse (stills and replays would differ).

## D5 — Pools (clarify Q7)

- Decision: hue-normalised pools P = (h ÷ Y(h)) · poolLevel · poolGlow · w(q), w the shared `RadialGradient` (inner
  1, outer 0, radius poolRadius 0.85, falloff 1.5): w(0) 1, w(0.5) 0.548844, w(0.85) 0; mean 0.374705 over a
  hexagon, so a solved floor's mean pool emission is at most 0.314752, below the tubes at gain 1.
- Unsolved centre 0.224 … 0.336 before the 0.25 cap; solved centre 0.56 … 0.84 (+ glass ≤ 0.12, ≤ 0.96).
- Rejected: raw hue colours (luminance spread 1.722285 > the 1.6 that reaching 0.55 while staying below 1 allows);
  a per-hue gain table.

## D6 — Programs and draw order

- One program per part kind (`VaultProgram`): 0 vault, 1 gate, 2 lights, 3 targets, 4 clashes, 5 backdrop; built
  once by `LitProgramSource.table(programs: [0, 1, 2, 3, 4], vertex: LitProgramUniforms.vertex, …, backdrop:
  LitBackdropProgram(program: 5, vertex: RadialBackdropFrame.vertexSource, …))`; `programSource(classIndex:)` through
  `lookup(… game: "Color Vaults" …)`. Each fragment includes the shared files and `#define CV_PROGRAM <n>` selects
  `cv_shadeLinear`'s branch.
- Draw order: backdrop (depth writes off), vault, gate 1 … n − 1, lights, targets, clashes.
- Uniform vectors per program (model): vault 44 (24 room vectors + 20), gate 33, lights 31, targets 31, clashes 20,
  backdrop 4 — at most 44 of the 224 GLSL ES 3.0 minimum. Compiled (`PROBE uniform-vectors`, both runtimes): 41, 29,
  28, 28, 16, 5; the difference is explained in plan §Implementation decisions.

## D7 — Safety, glow and tiers

- Tier table (spec): film share 0.50, 0.50, 0.35, 0; pulse amplitude 0.25, 0.25, 0.15, 0; rhythm 0.10, 0.10, 0.08,
  0.08; glow (threshold, knee, intensity, radius, quality) (0.55, 0.5, 1.0, 8, half), (0.55, 0.5, 0.9, 6, half),
  (0.55, 0.5, 0.8, 4, quarter), none; Reduce Flashing intensities 0.50, 0.45, 0.40 plus the shared flash limit.
- With the variety: film share 0.425 … 0.575 at tier 0; pulse length 0.45 … 0.55; the glow is not scaled (no
  variety names it).
- Safety runs: one beat period (240 frames) at 128 × 128 px through `FlashCounter.mostInWindow` (≤ 3 flashes per 8 × 8
  region in any 60-frame window); Reduce Motion frames 0 and 137 byte-equal; Reduce Flashing halves the band gain
  (0.3 … 0.7 of normal) and runs the limiter; glow graphs validated at 1,290 × 2,796 and 2,048 × 2,732 within the
  default quota; tier 3 has no graph and its band changes by < 0.005.

## D8 — Stills (clarify Q5)

- cv-001, cv-021, cv-041, cv-061, cv-081 at their stored target settings (all solved), tier 0, beat 0, 256 × 256,
  palettes ember, amber, prism, glacier, glacier and their variety values, under
  `docs/apps/color-vaults/stills-lit/<runtime>/cv-0X1.png` with `SHA256SUMS`, compared across runtimes by
  `scripts/compare_stills.py --dir docs/apps/color-vaults/stills-lit` (≤ 2/255).
- Contents (model): cv-001 2 lit floors, 1 tube, 1 held target; cv-021 5, 4, 2; cv-041 5, 4, 2; cv-061 5, 4, 3;
  cv-081 5 lit and 4 dark floors, 4 tubes, 3 held hue targets, 1 held dark target, 4 closed pointers.
- Not stored, drawn and measured: cv-001 start (1 dim target, 1 clash) and cv-081 start (1 failing dark target, 1
  dark floor, 1 closed pointer, 3 dim targets).
- The flat stills of R03-G16-04 (`docs/apps/color-vaults/stills/`) stay byte-unchanged; because both still suites
  read `VC_WRITE_STILLS` and write `cv-0X1.png`, the write switch is exported only for the runs that select
  `ColorVaultsLitStillTests` alone (plan §Simulator matrix).
- No `release_check.py` chunk draws package stills; they come from `scripts/xcodebuild_package.py`. The
  `release_check.py` chunks this gate uses are the reference regression's seven steps: `reference-engine-xcframework`,
  `reference-build-projectm-ios-sim`, `reference-clean` (run-check `reference-1`) and
  `reference-test-anglerendering-ios27`, `reference-test-anglerendering-ios26`, `projectm-reference-ios27`,
  `projectm-reference-ios26` (`reference-2`); and `package-manifest-r03-g09` checks the same manifest as
  `manifest-pw`.

## D9 — Look encoding and refusal order

- Encoding (`LookEncoding`): line "cv-look 1"; the constants line (`LookEncoding.constantsLine` of D3's constants in
  the order steel, frosted, red, albedo, tubeAlbedo, cap, metalCap, floorCap, tileCap, glassCap, rimPower,
  rimIntensity, glowThreshold, filmEdgePower); one line per tier 0 … 3: tier, `LitLight.encodingFields`, floorTint,
  tileTint, filterAlbedo, warnTint, poolLevel, poolRadius, poolFalloff, solvedGain, tubeCore, beaconCore, starCore,
  pointerCore, dimLevel, filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude, rhythmAmplitude,
  beatPeriod, the five backdrops' `encodingFields` (prism, amber, glacier, orchid, ember), `GlowSetting.encodingFields`
  (or the shared "none"); digest = SHA-256 of the lines joined by "\n". Model: 6 lines (fields 2, 21, 79, 79, 79, 75),
  digest `5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30` at the proposed values (changes with any
  tuning; the pin comes from two agreeing host runs). The model reproduces Polar Waveglass's pinned digest
  `3a74d7d8…ec40b1d` with the same encoders (self-check).
- Refusal order (first failure, reason code `r3-g16.look`): tier (0 … 3); non-finite fields; the shared light
  ("light." prefix through `LitLight.refusal`); floorTint, tileTint, filterAlbedo, warnTint, poolLevel (0 … 1),
  poolRadius (0.1 … 1), poolFalloff (0.25 … 4), solvedGain (1 … 4), tubeCore, beaconCore, starCore (0 … 4),
  pointerCore, dimLevel (0 … 1); filmMin, filmMax (100 … 800), "filmOrder" (min < max), filmIndex (1.0 … 2.5),
  filmShare (0 … 1); pulseLength (0.05 … 1), pulseAmplitude (0 … 0.5), rhythmAmplitude (0 … 0.3), "amplitudeSum"
  (≤ 0.8); beatPeriod (60 … 720); backdrops per palette (`RadialGradientError.prefixed("backdrop.<palette>.")`, then
  `firstChannel(above: 0.05, prefix: "backdrop.<palette>")`); glow (`GlowSettingError.prefixed`, soft start above
  0.25). Variety (`VaultVariety`): "variety.glassSheen" 0.85 … 1.15, "variety.poolGlow" 0.8 … 1.2,
  "variety.tubePulse" 0.9 … 1.1. Codes: `.codes(part:)`.
- At least 13 invalid looks are tested (SC-007 asks ≥ 10): NaN key intensity, floorTint 1.1, poolRadius 0.05,
  solvedGain 4.5, filmMin 600 with filmMax 500, pulse 0.5 with rhythm 0.31, beatPeriod 59, beatPeriod 721, backdrop
  channel 0.06, glow intensity 1.6, glow soft start ≤ 0.25, tier 4, variety glassSheen 1.2.

## D10 — Polar Waveglass adoption (clarify Q6)

- Decision: adopt `LitShading.lamp` in Polar Waveglass's CPU twin only (`WaveglassShading.swift`, 7 sites, passing
  its grey `spec` vector as the specular colour); keep `PolarWaveglassShaders.swift` as it is.
- Why not the GLSL: Polar Waveglass is integrated (X-R03-G09 pass) and its R03-G09-09 regression pins the SHA-256 of
  19 expanded shader sources (`PolarWaveglassGoldenFrameTests.shaderSourcesMatchTheirPins`; the manifest's
  `shader_pins` block, docs/apps/polar-waveglass/package-manifest.json lines 343 … 363 with the 19 pins at 344 … 362,
  unchanged at `ee11ff416`; `pw-shader-pins` compares lines 342 … 364: `"schema": 1`, the block and the closing
  brace). Replacing an inline lamp by
  `vc_litLamp` adds the include text and changes every fragment that holds `pw_shadeLinear`, so those pins cannot
  stay unchanged; re-recording them would reset sealed evidence (rule 10). Q6's condition is therefore not met for
  the GLSL, and the spec's pin list is widened accordingly (corrected in the spec's clarify Q6 at plan).
- Why the CPU twin holds every pin: `lamp` computes `colour * (albedo * base + SIMD3(repeating: core)) + specular`,
  the same operations in the same order as each site (Swift does not contract floating-point operations), so the
  twin's values are bit-identical (asserted in `LitLampTests` against the inline expression over a grid); the twin is
  not part of the look digest (an encoding of the table), and GPU output, parity grids, golden frames and stills come
  from the unchanged GLSL. Only the manifest's file hash of `WaveglassShading.swift` changes (`--write`, the R03-G16-04
  precedent for Gradient Locksmith): the entry's `sha256` line :283 (its `path` at :282); the manifest lists only
  `Packages/ExperiencesRound03` files (84), so the new VisualCore file changes nothing else in it.
- Pin-hold checks: the ten of plan §Polar Waveglass adoption path (run-checks 14 … 23, `manifest-pw-write`
  included, analyze P11). If any fails, the twin edit and the
  refreshed manifest are both withdrawn (`pw-revert` restores `Packages/ExperiencesRound03/PolarWaveglass` and
  `docs/apps/polar-waveglass` from `efdc13929` and proves it) and this section records the failing check; the lift
  itself stays (Color Vaults uses it).
- Alternatives: full adoption with re-recorded pins (rule 10); no adoption (leaves seven copies where one call
  holds every pin).
- Outcome at implement (2026-12-26): adoption kept. The seven calls are at `WaveglassShading.swift:200`, `:206`,
  `:286`, `:292`, `:296`, `:298`, `:304`; all ten pin-hold checks exit 0: `pw-no-lamp-copy`, `pw-unchanged` (31 tests
  in 2 suites, `PROBE look-digest 3a74d7d8f0ba2525e2692b5af06d4deea7b0c6f270415e397ae61be93ec40b1d`, unchanged),
  `pw-glsl-untouched`, `pw-sim-27`, `pw-sim-26`, `pw-stills-27` and `pw-stills-26` (5 stills each, worst 0/255),
  `manifest-pw-write`, `manifest-pw`, `pw-shader-pins`; `pw-revert` was not needed. The manifest refresh and the
  twin edit landed together in the lift commit `d03dc8474` (T-041).

## D11 — CI group d timing (clarify Q10)

- Last mirror: 396.3 s (`R03-G16-04.ci-mirror-d`, filter `SpectrumGarden|SurfaceSonata|InterferenceOrchard|
  PolarWaveglass|ColorVaults`, ci.yml:324–325).
- New host test time (prediction, by arithmetic from recorded runs): R03-G16-04's 800-scene sweep took 24.5 s with
  200 digests taking about two thirds, so 800 compiles took about 8 s; the look's 200 compiles at row 0 (the
  heaviest row) take about 2 … 4 s; coding 1,275,278 vertices about 1 … 2 s; 17 twin grids of 4,096 cells and the
  sweep checks under 1 s; refusals, governor and glow graphs under 0.5 s; the probe shares the sweep. Total about
  5 … 12 s against the 30 s budget; `LitLampTests` (< 0.1 s) run in the VisualCore job. Polar Waveglass's adoption
  adds no test.
- Predicted mirror: 405 … 430 s (the new tests plus the incremental build of the changed files). 432 … 459 s is a
  warning recorded here; above 459 s the heaviest group-d game (by `ci-time-<game>` runs) moves to a new group e with
  its own matrix entry and mirror, never to b or c.
- Measured at implement (2026-12-26, `R03-G16-05.ci-mirror-d`, run alone, filter unchanged at `ci.yml:325`):
  442.8 s, exit 0, inside the 432 … 459 s warning band, so nothing moves (no T-039). Color Vaults' scene run: 61 tests
  in 6 suites passed after 61.7 s (`ColorVaultsLookProbeTests` 24.4 s, `ColorVaultsLook` 38.0 s, `ColorVaultsScene`
  53.4 s, `ColorVaultsSceneProbeTests` 61.7 s, cumulative within the parallel run). That is more than the predicted
  5 … 12 s for the look because the look tests ran beside the R03-G16-04 sweep in one parallel run, so the ranges
  overlap and none of it is attributable to the look alone; the next group-d feature measures before adding suites.

## D12 — Fixtures

No fixture files. The tests read the bundled curriculum through `VaultCurriculumManifest.standard` (100 entries, each
with level, target setting, palette and variety; resource SHA-256 `e7353290…`); a "case" is (level id, start or
target); parity cells are formulas of (x, y) written in the test; stills are PNG files plus a `SHA256SUMS` file of
lines `<sha256>  <file>` (the output of `shasum -a 256`), read by `compare_stills.py`.

## D13 — R03-G10-05 pieces (clarify Q9)

- Read-only: `LitProgramTable.swift` (blob `fe047d1a31f68cebedc9f14915db5b50aaa94c49`) and `GLSL/vc/glassfilm.glsl`
  (blob `4f70b7c983bf9b686b50e119e69b1fe8e6caa227`), both last changed by commit `6114df2c3` (`git ls-files -s`,
  2026-12-26); R03-G10-05 is still pending in the ledger. The implement baseline reruns `r1005-pieces`; a change by
  R03-G10-05 before the install is adopted at the install and named in the tick.
- Widened at analyze (A5): R03-G10-05's unrecorded commits also hold three more pieces Color Vaults uses:
  `RadialBackdropFrame.swift` (`fragmentSource(prefix:colour:)`, the backdrop fragment of `6114df2c3`; blob
  `646d181ebd6affc95cf0777c279d592eacc1427b`), `UniformArrayPadding.swift` (blob
  `5ecfbb1da1b343626054c7dc83b4778d9174dd85`) and `GlowSetting.swift` (`scaled(by:softStartAbove:)`; blob
  `35af181dc5ba54b7ec1613ae44e6357b528902ba`), the last two from `7700e9f5b`, an ancestor of `6114df2c3`. `git diff
  --stat 6114df2c3 HEAD` over all five is empty at `ee11ff416`, so `r1005-pieces` and the conditional
  `r1005-pieces-r2` keep the base `6114df2c3` and name all five paths. If a commit touches one of them before T-001,
  that commit replaces `6114df2c3` in both argvs (the base rule of T-001) and is named in the tick.
- Read at the install (T-R03G1605-035, 2026-12-26): `git log -1 --format=%h 6114df2c3..HEAD --` over the five paths
  printed no commit, so `r1005-pieces-r2` did not run and nothing was adopted; `r1005-pieces` (T-001) exit 0. At
  `HEAD` (`git ls-files -s`) the five blobs are those named above (`fe047d1a…`, `4f70b7c9…`, `646d181e…`,
  `5ecfbb1d…`, `35af181d…`) and `git diff --stat 6114df2c3 HEAD` over the five paths is empty; R03-G10-05 is still
  pending in the ledger.

## D14 — Quality tiers declaration (carried forward)

The look has four tiers. Color Vaults has no experience core yet (R03-G16-06 … 10 add it); when it is made,
`ColorVaultsExperienceCore.qualityTiers` must equal `VaultLookTable.standard.looks.count` (4) with a package test, as
Polar Waveglass's `PolarWaveglassGoldenTests` asserts (lesson "declare quality tiers at P05"). Settled at analyze
(P10): no task of this gate adds the core; T-029 asserts the table's four looks now, and T-046 carries the
declaration and its test to R03-G16-06 … 10.

Carried forward at T-R03G1605-046 (2026-12-26): `Packages/ExperiencesRound03/ColorVaults` still has no experience core
at `HEAD` (folders `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience`, `ExperienceTests`; no `qualityTiers`
declaration in the game). The table's four looks are asserted by `ColorVaultsLookTests.swift:1779`. The first of
R03-G16-06 … 10 that adds `ColorVaultsExperienceCore` declares `qualityTiers` = 4 and adds a package test that it
equals `VaultLookTable.standard.looks.count`, as `PolarWaveglassExperienceCoreTests.swift:189` and
`PolarWaveglassGoldenTests.swift:229` do for Polar Waveglass; that feature's analyze confirms it.
