# Data model: R03-G16-05 — Color Vaults look

| Entity | Fields | Rules |
|---|---|---|
| `LitShading.lamp` (shared, new) | colour, albedo, base, specular (colour), core → linear RGB | `colour * (albedo * base + SIMD3(repeating: core)) + specular`, uncapped, pure, O(1); GPU twin `vc_litLamp` (`vc/lamp.glsl`) within 2/255 after the fit; bit-identical to the inline game sites |
| `VaultLook` | tier, light (`LitLight`), floorTint, tileTint, filterAlbedo, warnTint, poolLevel, poolRadius, poolFalloff, solvedGain, tubeCore, beaconCore, starCore, pointerCore, dimLevel, filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod (Int), backdrops (`[RadialGradient]`, 5, palette order), glow (`GlowSetting?`) | ranges of research D9; refusals `VaultLookError` (`r3-g16.look`), first failure named; filmMin < filmMax; pulse + rhythm amplitude ≤ 0.8; every backdrop channel ≤ 0.05; glow soft start above 0.25 |
| `VaultLookTable` | looks[4] | tiers 0 … 3 in order; tier 3: filmShare 0, pulseAmplitude 0, glow nil; light, colours, pools, cores, backdrops equal on every tier; `digest` = SHA-256 of the `LookEncoding` lines (research D9), pinned `5c9ae0cc…0b30` (`ColorVaultsLookTests.swift:82`), equal on the host, iOS 27.2 and 26.5 |
| `VaultPalette` | prism, amber, glacier, orchid, ember | `init(name:)` gives prism for an unknown name; index = encoding order |
| `VaultVariety` | glassSheen, poolGlow, tubePulse | 0.85 … 1.15, 0.8 … 1.2, 0.9 … 1.1 (refusals `variety.*`); `.neutral` (1, 1, 1); `init(entry:)` does not throw (nil or out-of-range entry → `.neutral`); effects: film share × glassSheen (≤ 1), pool level × poolGlow, pulse length × tubePulse |
| `VaultPartClass` | floorLit, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube, beaconHeld, beaconDim, starHeld, warn, backdrop | `VaultShading.partClass(kind:code:states:gate:)` (`VaultShading.swift:253`); floorLit takes `solved`; warn covers a failing dark target (a stored target in [11.5, 12.5), I3) and every clash bar; a code at or past its count → floorDark (vault), tile 0's class or pointerClosed (gate), beaconDim with hue 0 (targets) and the warn class (lights, I2) (plan §Fail-closed) |
| `VaultProgram` | vault 0, gate 1, lights 2, targets 3, clashes 4, backdrop 5 | one GLSL program per case; backdrop drawn first |
| `VaultPartCodes` | `scale` 16, `pointerCode` 12, `runs`, `coded`, `codedParts` (public); run builders `vaultRuns`, `gateRuns`, `lightsRuns`, `targetsRuns` (internal) | runs by merge order and exact counts at the snapshot's detail row (research D1); total ≠ vertex count or `cappedTube` refusal → `.codes(part:)`; clashes uncoded |
| `VaultStateUniforms` | rooms[12] (`SIMD4<Float>`: x, z, radius, hue), roomLit[12], tiles (per gate 1 … n − 1: 12 flags), pointers (per gate: pass, hue), tubes[11] (`SIMD2<Float>`: parent hue, shift), targets[11] (`SIMD2<Float>`: stored target, holds), solved, roomCount, tubeCount, targetCount, palette, variety | from the snapshot's records and judgement and the drawing's palette and variety only; arrays padded with 0 to the rules maxima (12, 11, 11); `UniformArrayPadding.padded(_:count:)` takes `[Float]`, so the vector arrays are flattened first and padded to 48 (rooms), 22 (tubes) and 22 (targets) floats, the scalar arrays to 12 (analyze A24); uploaded by the shared `ShaderProgram.setIfPresent(_:vec4Floats:)`, `(_:vec2Floats:)` and `(_:floats:)` (implement amendment I1) |
| `VaultShading` | constants (`steel`, `frosted`, `red`, `albedo`, `tubeAlbedo`, `cap`, `metalCap`, `floorCap`, `tileCap`, `glassCap`, `rimPower`, `rimIntensity`, `glowThreshold`, `filmEdgePower`; `constants` as `[LookConstant]`); `hue(step:)`, `poolWeight(q:look:)`, `pool(hue:q:look:variety:)`, `filmThickness(q:look:)`, `warnColour(look:)`, `tubeGain(s:look:variety:beat:)`, `linear(...)`, `color(...)`, `backdropLinear(q:look:palette:)`, `backdrop(q:look:palette:)`, `partClass(...)` | Double twin of the GLSL, term by term; colours fitted to ≤ 1 before encoding |
| `VaultLitKey` (iOS, internal) | kind (`VaultPartKind?`, nil for the backdrop quad), index (the chamber of a gate part, else 0) | key of `LitPartDrawing` and `CodedPartCache`; `VaultLitKey.backdrop` = (nil, 0) |
| `ColorVaultsLitDrawing` (iOS, `@MainActor`) | level, cache (`VaultSceneCache`), setting, snapshot, look, palette, variety, states, coded parts (`CodedPartCache<VaultLitKey>`), uncodedKinds, beat, reduceMotion, reduceFlashing, `codeReason`, `sceneReason`; `fallbackReason` from the shared `LitPartRenderScene` extension | GL objects owned by its context, made, used and released on the main actor with the context current; released on teardown, memory warning and context loss; falls back to `ColorVaultsGeometryDrawing`; `LitPartRenderScene` witnesses and the static `GlowLitScene.glow(of:)` as contracts/look.md (analyze A1, A2) |

State transitions:

- A turn (new setting) → `VaultSceneCache.snapshot(setting:tier:)` → `CodedPartCache.code` recodes the parts whose
  mesh changed (the turned gate's subtree, lights, clashes) → new `VaultStateUniforms` → uniforms only for the rest.
- A tier change (governor) → `look(tier:)` → a new snapshot at that detail row (all parts recoded once per row) and a
  new glow graph (`GlowLitScene.apply`).
- A frame → `setBeat(frameIndex)`, reduced modulo `beatPeriod` when drawn (`drawnBeat()`); Reduce Motion → beat 0;
  Reduce Flashing → glow intensity halved plus the flash limit (by the wrapping effect scene).
- A program build or draw failure → flat fallback (terminal for the context); a code failure → `codeReason`, that part
  uncoded and its kind's `u_counts` entry written 0 (`ColorVaultsShaders.setCounts`); a refused later snapshot →
  `sceneReason`, previous picture kept.

Validation rules come from the spec (FR-R03G1605-013) and research D9; impossible states (spec §Impossible states)
each have a test named in tasks.md.
