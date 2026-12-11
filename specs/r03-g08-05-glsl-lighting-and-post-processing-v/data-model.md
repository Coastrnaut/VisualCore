# Data model: R03-G08-05 — Phase Prism look

| Entity | Fields | Rules |
|---|---|---|
| `PrismLook` | tier, light (`LitLight`), packetColours[3], beadBase, beadSpan, solvedGain, ringCore, cageTint, filmThickness[4], filmIndex, filmShare, sourceCore, pointerCore, shimmerLength, shimmerAmplitude, rhythmAmplitude, beatPeriod, backdrops ([RadialGradient] 5, palette order), glow (`GlowSetting?`) | ranges of the spec's input schema; refusals `PrismLookError` with reason code `r3-g08.look`; shimmer + rhythm amplitude ≤ 0.8 |
| `PrismLookTable` | looks[4] | tiers 0 … 3 in order; tier 3 glow nil, shimmer 0, film 0; `digest` = SHA-256 of `LookEncoding` lines |
| `PrismPartClass` | metal, chamber, pointer, source, bead, ringFull, ringDim, cageLit, backdrop | shading class per vertex from part kind, code and states (`PrismShading.partClass`); light code 0 → metal; seven program classes 0 … 6, backdrop (6) drawn first |
| `PrismPartCodes` | scales (light 64, rings 32, cages 16, chamber 8, source 8), run builders | runs by merge order and exact counts (research D1); total ≠ vertex count → `.codes(part:)` |
| `PrismStateUniforms` | intensities[packet][48], rings[24], cages[12], dials[24], solved, palette | from the snapshot's records and the palette argument; judgement only; flags 0.0 or 1.0 |
| `PrismShading` | class constants (with `glassCap` 0.12, `filmEdgePower` 0); `linear`, `color`, `backdrop`, `backdropLinear`, `shimmer`, `partClass` | Double twin of the GLSL, term by term; colours fitted to ≤ 1 |
| `PhasePrismLitDrawing` (iOS) | snapshot, look, states, coded parts, beat, reduce flags, `fallbackReason`, `codeReason`, `sceneReason` | GL objects owned by its context; released on teardown, memory warning, context loss |

State transitions: a setting change → new snapshot (R03-G08-04 cache) → new coded copies for changed chamber,
source and light parts and new state uniforms; a tier change → new look and glow graph; a beat → one uniform; Reduce
Motion → beat 0; Reduce Flashing → glow intensity halved plus flash limit; a build failure → flat fallback (terminal
until the next context).
