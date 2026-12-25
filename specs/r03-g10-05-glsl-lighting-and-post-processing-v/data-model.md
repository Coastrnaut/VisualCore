# Data model: R03-G10-05 — Standing Wave Garden look

| Entity | Fields | Rules |
|---|---|---|
| `GardenLook` | tier, light (`LitLight`), crestColours[5] (palette order), crestBase, crestSpan, solvedGain, seedCore, socketCore, warnTint, filmMin, filmMax, filmIndex, filmShare, markCore, pulseAmplitude, beatPeriod, backdrops ([RadialGradient] 5, palette order), glow (`GlowSetting?`) | ranges of the spec's input schema; refusals `GardenLookError` with reason code `r3-g10.look`; filmMin < filmMax; pulseAmplitude 0 … 0.5 and pulseAmplitude · 1.15 (the largest ripple) ≤ 0.5 (spec §Limits) |
| `GardenLookTable` | looks[4] | tiers 0 … 3 in order; tier 3 glow nil, pulse 0, film share 0; `digest` = SHA-256 of `LookEncoding` lines |
| `GardenPalette` | meadow, tidewater, dusk, coral, frost | `init(name:)` gives meadow for an unknown name |
| `GardenVariety` | ripple, glow, seedSize | 0.85 … 1.15, 0.8 … 1.2, 0.9 … 1.1 (refusals `variety.ripple`, `variety.glow`, `variety.seedSize`); `.neutral` = (1, 1, 1) for a level outside the curriculum; `init(entry:)` does not throw (a missing or out-of-range value gives `.neutral`); scaled glow intensity ≤ 1.5 through the shared `GlowSetting.scaled(by:softStartAbove:)` |
| `GardenPartClass` | metal, membrane, paleGlass, wallMark, seedPlaced, seedUnplaced, socketLit, thornFrost, thornSnagged, backdrop | shading class per vertex from part kind, code and states (`GardenShading.partClass(kind:code:states:)`); frame code 0 metal, code 1 wall mark; membrane code 0 membrane, code 1 pale glass when the bed's mode may change, else metal; an adjustable wall pale glass, a lock metal; a seed code placed or unplaced by `placed[s]`, a socket code lit or metal by `placed[s]`, a thorn code frosted or snagged by `snagged[t]`; a code 0 or past its count in the seeds, sockets or thorns part is metal |
| `GardenPartCodes` | scales (frame 4, membrane 4, seeds 16, sockets 16, thorns 16), run builders, `eta` | runs by merge order and exact counts (research D1); total ≠ vertex count → `.codes(part:)` |
| `GardenStateUniforms` | heights per bed ([[Float]], each ≤ 97), left per bed, placed[12], snagged[12], solved, palette, variety, seedCount, thornCount, wallAdjustable[4], modeAdjustable[5] | from the snapshot's records and the drawing's palette and variety arguments; judgement only for solved |
| `GardenShading` | class constants (`albedo`, `steel`, `gold`, `amber`, `red`, `green`, `paleGlass`, `frost`, `white`, `cap` 0.25, `metalCap` 0.07, `glassCap` 0.12, `markCap` 0.10, `rimPower`, `rimIntensity`, `glowThreshold`); `linear`, `color`, `backdrop`, `backdropLinear`, `pulse(look:variety:beat:)`, `crestGain(eta:look:variety:beat:solved:)`, `filmThickness`, `warnColour`, `partClass` | Double twin of the GLSL, term by term; colours fitted to ≤ 1 |
| `StandingWaveGardenLitDrawing` (iOS) | snapshot, look, states, coded parts, beat, reduce flags, `fallbackReason`, `codeReason`, `sceneReason` | GL objects owned by its context; released on teardown, memory warning, context loss |
| `UniformArrayPadding.padded` (shared, VisualCoreShaderSource) | values, count | result has exactly max(count, 0) elements; values beyond count dropped; missing slots 0; non-finite values 0 |
| `GlowSetting.scaled` (shared, VisualCoreEffectsGraph) | factor, softStartAbove | intensity min(intensity · factor, 1.5); other fields kept; a factor not finite or ≤ 0, or a refused rebuild, returns the setting unchanged |

State transitions: a setting change → new snapshot (R03-G10-04 cache) → new coded copies for the changed membrane and
wall parts and the seeds part, new state uniforms; a tier change → new look and glow graph; a beat → one uniform;
Reduce Motion → beat 0; Reduce Flashing → glow intensity halved plus flash limit; a build failure → flat fallback
(terminal until the next context).
