# Data model: R03-G18-05 — Wavefront Weaver look

All values are Swift value types, `Sendable`, created in memory; nothing is persisted. Signatures: `contracts/look.md`.

| Entity | Fields | Rules |
|---|---|---|
| `WeaveLook` | tier, light, 12 shading values, pulseLength, pulse, chase and rhythm amplitudes, period, 5 backdrops, glow | ranges of spec §Input schema; first refusal named in the order of research D14 |
| `WeaveLookTable` | 4 looks | digest over 6 lines; tiers equal `WavefrontSceneDetail.table` rows and the later `qualityTiers` |
| `WeavePalette` | shallows, lagoon, twilight, abyss, aurora | unknown name → shallows |
| `WeaveVariety` | nodeGlow, shellOpacity, wavePace | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; bad entry → neutral |
| `WeavePartClass` | 15 surface classes, backdrop | one class per fragment |
| `WeaveShading` constants | 9 colours, 4 hue steps, 8 scalars with `blockTint` (A2) | one owner, read by the GLSL; the constants line of the digest |
| `WeaveProgram` | 6 programs | shells translucent; draw order backdrop, ground, source, shells, marks, nodes (A1) |
| `WeavePartCodes` | runs of source (3) and shells (≤ 6) parts, from part, snapshot and level | the level of equal fingerprint gives the lattice size (analyze A23); totals equal the vertex count, else uncoded |
| `WeaveStateUniforms` | lattice, field, marks, sources, centres, radii, woven, palette, variety | derived from the snapshot; mark cells from the level of equal fingerprint |
| `WavefrontWeaverLitDrawing` | cache, coded copies, uniforms, look, beat | main actor; owns GPU objects of one context |

## Class selection

| Part | Input | Class |
|---|---|---|
| ground, rocks | part kind | bed, rock |
| marks | mark code of the cell, woven | 1 → ringLit or ringBlaze; 2 → ringDark; 3 → frameQuiet; 4 → frameBurning |
| source k | code, anchored, locked | 0 → bodyBlock or bodyBall; 1 → oscillator; 2 → handLocked or handTurn |
| shells k | v of the cell the fragment lies in, code | shell |
| nodes | mark code of the cell | 4 → nodeFault; any other → nodeBead |

A mark fragment whose cell has code 0 cannot occur (24,642 sampled points of every curriculum lattice find their own
cell, model); the twin and the GLSL both take ringDark, which never glows.

## State transitions

| Event | Changes | Unchanged |
|---|---|---|
| move or turn of source k | field, marks, woven, source k, its centre and radius count; meshes the cache rebuilt | look, programs, other coded copies |
| frame | beat | everything else |
| camera | eye, matrix, shells order | meshes, coded copies |
| tier change | look, snapshot of the new row, all coded copies, glow graph | programs, states |
| Reduce Motion | beat written as 0 | the caller's frame index |
| Reduce Flashing | glow intensity halved, limiter added | beat |
| resize | glow targets, view-sized target | programs, buffers |
| context loss, memory warning | GPU objects released, rebuilt on the next frame | coded copies, states |
| refused update | `sceneReason` | the drawn picture |
| build failure or GL throw | flat fallback, `fallbackReason` | play state |
