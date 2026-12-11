# Data model: R03-G09-05 — Polar Waveglass look

| Entity | Fields | Rules |
|---|---|---|
| `WaveglassLook` | tier, light (`LitLight`), rimColours[5] (palette order), rimBase, rimSpan, solvedGain, beadCore, gateCore, warnTint, filmMin, filmMax, filmIndex, filmShare, pointerCore, shimmerLength, shimmerAmplitude, rhythmAmplitude, beatPeriod, backdrops ([RadialGradient] 5, palette order), glow (`GlowSetting?`) | ranges of the spec's input schema; refusals `WaveglassLookError` with reason code `r3-g09.look`; shimmer + rhythm amplitude ≤ 0.8; filmMin < filmMax |
| `WaveglassLookTable` | looks[4] | tiers 0 … 3 in order; tier 3 glow nil, shimmer 0, film 0; `digest` = SHA-256 of `LookEncoding` lines |
| `WaveglassPalette` | moonglass, tidepool, nacre, aurora, ember | `init(name:)` gives moonglass for an unknown name |
| `WaveglassVariety` | shimmer, bloom, ripple | 0.6 … 1.0, 0.8 … 1.2, 0.85 … 1.15 (refusals `variety.shimmer`, `variety.bloom`, `variety.ripple`); `.neutral` = (1, 1, 1) for a level outside the curriculum; `init(entry:)` does not throw (a missing or out-of-range value gives `.neutral`); scaled glow intensity ≤ 1.5 |
| `WaveglassPartClass` | metal, disk, lensGlass, pointer, rim, beadHeld, beadMisplaced, beadStray, gateHeld, shardFrost, shardCrossed, backdrop | shading class per vertex from part kind, code, states and lens (`WaveglassShading.partClass(kind:code:states:lens:)`); a lens centre, petal or amplitude mark whose dial does not turn (a lock, a fixed cube) is metal; rim code 0 is the tube; a bead code past the crest count, and a gate or shard code 0 or past its count, is metal (an uncoded part is all code 0); seven program classes, backdrop drawn first |
| `WaveglassPartCodes` | scales (rim 16, gates 16, shards 32, lens 8), run builders, `rho` | runs by merge order and exact counts (research D1); total ≠ vertex count → `.codes(part:)` |
| `WaveglassStateUniforms` | radii[24] (`[Float]`), reach (`Float`, radius units), beads[12] (0 held, 1 misplaced, 2 stray), gates[12], shards[24], solved, palette, variety, crestCount, gateCount, shardCount, lenses (`WaveglassLensFlags`: centre, petals, amplitude adjustable) | from the snapshot's records and the drawing's palette and variety arguments; judgement only for solved |
| `WaveglassShading` | class constants (`albedo`, `steel`, `gold`, `amber`, `red`, `cyan`, `frosted`, `frost`, `cap` 0.25, `metalCap` 0.07, `glassCap` 0.12, `lensCap` 0.10, `rimPower`, `rimIntensity`, `glowThreshold`, `filmEdgePower`); `linear`, `color`, `backdrop`, `backdropLinear`, `shimmer`, `shimmerLength(look:variety:)` (whole waves per turn), `position(x:y:)`, `rimGain`, `filmThickness`, `warnColour`, `partClass` | Double twin of the GLSL, term by term; colours fitted to ≤ 1 |
| `PolarWaveglassLitDrawing` (iOS) | snapshot, look, states, coded parts, beat, reduce flags, `fallbackReason`, `codeReason`, `sceneReason` | GL objects owned by its context; released on teardown, memory warning, context loss |

State transitions: a setting change → new snapshot (R03-G09-04 cache) → new coded copies for the rim and the changed
lens parts, a new disk, new state uniforms; a tier change → new look and glow graph; a beat → one uniform; Reduce
Motion → beat 0; Reduce Flashing → glow intensity halved plus flash limit; a build failure → flat fallback (terminal
until the next context).
