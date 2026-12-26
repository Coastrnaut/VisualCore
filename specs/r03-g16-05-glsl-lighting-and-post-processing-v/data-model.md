# Data model: R03-G16-05 — Color Vaults look

| Entity | Fields | Rules |
|---|---|---|
| `LitShading.lamp` (shared, new) | colour, albedo, base, specular (colour), core → linear RGB | `colour * (albedo * base + SIMD3(repeating: core)) + specular`, uncapped, pure, O(1); GPU twin `vc_litLamp` (`vc/lamp.glsl`) within 2/255 after the fit; bit-identical to the inline game sites |
| `VaultLook` | tier, light (`LitLight`), floorTint, tileTint, filterAlbedo, warnTint, poolLevel, poolRadius, poolFalloff, solvedGain, tubeCore, beaconCore, starCore, pointerCore, dimLevel, filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod (Int), backdrops (`[RadialGradient]`, 5, palette order), glow (`GlowSetting?`) | ranges of research D9; refusals `VaultLookError` (`r3-g16.look`), first failure named; filmMin < filmMax; pulse + rhythm amplitude ≤ 0.8; every backdrop channel ≤ 0.05; glow soft start above 0.25 |
| `VaultLookTable` | looks[4] | tiers 0 … 3 in order; tier 3: filmShare 0, pulseAmplitude 0, glow nil; light, colours, pools, cores, backdrops equal on every tier; `digest` = SHA-256 of the `LookEncoding` lines (research D9), pinned |
| `VaultPalette` | prism, amber, glacier, orchid, ember | `init(name:)` gives prism for an unknown name; index = encoding order |
| `VaultVariety` | glassSheen, poolGlow, tubePulse | 0.85 … 1.15, 0.8 … 1.2, 0.9 … 1.1 (refusals `variety.*`); `.neutral` (1, 1, 1); `init(entry:)` does not throw (nil or out-of-range entry → `.neutral`); effects: film share × glassSheen (≤ 1), pool level × poolGlow, pulse length × tubePulse |
| `VaultPartClass` | floorLit, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube, beaconHeld, beaconDim, starHeld, warn, backdrop | `VaultShading.partClass(kind:code:states:gate:)`; floorLit takes `solved`; warn covers a failing dark target and every clash bar; a code at or past its count → the part's non-emitting case (plan §Fail-closed) |
| `VaultProgram` | vault 0, gate 1, lights 2, targets 3, clashes 4, backdrop 5 | one GLSL program per case; backdrop drawn first |
| `VaultPartCodes` | `scale` 16, `pointerCode` 12, run builders (`vaultRuns`, `gateRuns`, `lightsRuns`, `targetsRuns`), `coded`, `codedParts` | runs by merge order and exact counts at the snapshot's detail row (research D1); total ≠ vertex count or `cappedTube` refusal → `.codes(part:)`; clashes uncoded |
| `VaultStateUniforms` | rooms[12] (`SIMD4<Float>`: x, z, radius, hue), roomLit[12], tiles (per gate 1 … n − 1: 12 flags), pointers (per gate: pass, hue), tubes[11] (`SIMD2<Float>`: parent hue, shift), targets[11] (`SIMD2<Float>`: stored target, holds), solved, roomCount, tubeCount, targetCount, palette, variety | from the snapshot's records and judgement and the drawing's palette and variety only; arrays padded with 0 to the rules maxima (12, 11, 11); `UniformArrayPadding.padded(_:count:)` takes `[Float]`, so the vector arrays are flattened first and padded to 48 (rooms), 22 (tubes) and 22 (targets) floats, the scalar arrays to 12 (analyze A24) |
| `VaultShading` | constants (`steel`, `frosted`, `red`, `albedo`, `tubeAlbedo`, `cap`, `metalCap`, `floorCap`, `tileCap`, `glassCap`, `rimPower`, `rimIntensity`, `glowThreshold`, `filmEdgePower`; `constants` as `[LookConstant]`); `hue(step:)`, `poolWeight(q:look:)`, `pool(hue:q:look:variety:)`, `filmThickness(q:look:)`, `warnColour(look:)`, `tubeGain(s:look:variety:beat:)`, `linear(...)`, `color(...)`, `backdropLinear(q:look:palette:)`, `backdrop(q:look:palette:)`, `partClass(...)` | Double twin of the GLSL, term by term; colours fitted to ≤ 1 before encoding |
| `VaultLitKey` (iOS, internal) | kind (`VaultPartKind`), index | key of `LitPartDrawing` and `CodedPartCache` |
| `ColorVaultsLitDrawing` (iOS, `@MainActor`) | level, cache (`VaultSceneCache`), snapshot, look, palette, variety, states, coded parts, beat, reduceMotion, reduceFlashing, `fallbackReason`, `codeReason`, `sceneReason` | GL objects owned by its context, made, used and released on the main actor with the context current; released on teardown, memory warning and context loss; falls back to `ColorVaultsGeometryDrawing`; `LitPartRenderScene` witnesses and the static `GlowLitScene.glow(of:)` as contracts/look.md (analyze A1, A2) |

State transitions:

- A turn (new setting) → `VaultSceneCache.snapshot(setting:tier:)` → `CodedPartCache.code` recodes the parts whose
  mesh changed (the turned gate's subtree, lights, clashes) → new `VaultStateUniforms` → uniforms only for the rest.
- A tier change (governor) → `look(tier:)` → a new snapshot at that detail row (all parts recoded once per row) and a
  new glow graph (`GlowLitScene.apply`).
- A frame → `setBeat(frameIndex mod beatPeriod)`; Reduce Motion → beat 0; Reduce Flashing → glow intensity halved
  plus the flash limit.
- A program build or draw failure → flat fallback (terminal for the context); a code failure → `codeReason`, that part
  uncoded; a refused later snapshot → `sceneReason`, previous picture kept.

Validation rules come from the spec (FR-R03G1605-013) and research D9; impossible states (spec §Impossible states)
each have a test named in tasks.md.
