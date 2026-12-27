# Research: R03-G21-05 — the look of Phase Garden

Sources: the spec, the scene of R03-G21-04, the sibling plans R03-G17-05 … R03-G20-05, the shared sources read at
`5eda4c654`, and the independent model `g2105`. (M) marks a model prediction. Nothing here is a measurement.

## D0 — The model, and where it differs from the spec

The model reproduces 17 committed pins first: ten fixture fingerprints, two readout hashes, the resource SHA-256, the
catalog digest, the records and counts digests of R03-G21-04 and Color Vaults' look digest. It then compares 118
figures of the spec: **0 differ** at the printed precision. 74 of 74 checks pass; prediction digest
`c3ca26672538b13987dcc8a2763077e7746fdeb2780e30f9e2a82a2303443516`.

Two bounds of the spec are rounded down and stay true: a badge is at least 2.647 times its sector ("2.64") and a lit
bead 2.356 times the reached sync ring ("2.35"). Points the spec could not see:

1. The glow band of pg-081 falls below 0.02 at 512 px (D8, ruling R4).
2. A pointer turned as a body would miss the upper mesh by up to 0.1000, against SC-004's 1e-12; the spec now shifts it
   by its centre's turn (D4, ruling R3).
3. "Pulse plus rhythm above 0.4" cannot be reached inside the field ranges (ruling R7).
4. The largest uniform list is petals with 18, then loop and pollen with 17; the draft had estimated 19.
5. No stored still holds a reached hold ring, a left pip, a dark corolla or a wilt frame; the drawn checks hold them.
6. The slot pointer covers 0 … 9 px in the 512-px stills (ruling R8).

## D1 — Present and step

**Decision**: `BloomPresent` over the shared `TickBlend`; G and O on top. **Rationale**: the blend drops the
direction, so mirrored frames are bit-equal; over 748 steps the state at p = 1 equals the resting upper tick with
difference 0 (M). **Rejected**: elapsed time; a blend that knows its direction.

## D2 — GhostTrail, two branches

The four functions of `GhostTrail` and their GLSL twin are planned by R03-G20-05 (its contract `ghost-trail.md`,
committed in `db2b96377`) and are not in HEAD at `5eda4c654`. The contract takes an already computed scalar:
`tick(at coordinate:origin:pitch:)`. Phase Garden passes √(x² + z²), 2.40 and 0.40, so no change is needed there.

- **Branch A**: `GhostTrail` is in HEAD. Row `ghost-present` lists both halves; the gate adopts it.
- **Branch B**: it is not. Agents may draft against that contract in scratch copies; nothing that names `GhostTrail` is
  installed before the lift commit. This gate never writes a second ghost weight or band rule.

The chain is R03-G17-05 and R03-G19-05 recorded, then R03-G20-05's lift window, then this gate's installs.

## D3 — Shared pieces and possible lifts

The plan's copy check compared this look with the round-three looks:

| Rule | Other caller | Outcome |
|---|---|---|
| held share clamp((p − hold) ÷ (1 − hold)) | `LabyrinthShading.doorShare` (R03-G20-05, planned) | two callers: ruling R2, decided after row 4 by `held-caller` (plan §Work order) |
| a turn about an axis | Pendulum Timeglass (inline), Time-Lock Labyrinth (`vc_rotate`) | not needed here (D4) |
| a lit vertex stage with motion | Pendulum Timeglass, Time-Lock Labyrinth | the frame is shared text, the bodies differ: ruling R5 |
| growth share clamp(p ÷ hold) | none | local |
| rosette, petal age, ring that fills before it opens | none | local |

## D4 — What moves, and how the pointer moves

Petals and pips scale about their base, the corolla about its foot, the cursor's ring grows by 0.40 p along each
vertex's own direction, and the pointer is shifted by the way its centre goes. (M): loops of 2 … 8 slots, all slots:
turning the sphere's vertices ends up to 0.1000 away from the upper mesh; shifting ends within 9.9e-16. **Rejected**:
weakening SC-004 for the pointer; `vc_rotate` (correct centre, wrong sphere).

## D5 — Exact glass

`translucentClasses` keeps the caller's order and sorts nothing. Heads by `farToNear`, petals by `farToNear`, and the
triangle list permuted in petal blocks. 205,200 pairs, 0 wrong (M). In one turn of the eye the order changes 2P times
for P = 3 … 12 (M). **Rejected**: one part per petal (up to 48 draws); no order (up to 27.7/255 wrong, M).

## D6 — Programs

Nine part programs and the backdrop. One program per drawn kind keeps each list short: 5 … 18 vectors (M) against 32.
**Rejected**: one large program (its own lists add up to 56 vectors); uniform buffers (no shared path).

## D7 — Encoding

The spec's sentence on palettes and backdrops has two readings. This plan takes "all palettes, then all backdrops", as
R03-G19-05 encodes. Digest `7e22c576…7e38a35` (M). A different digest at `host-look` is a finding to explain, never a
value to pin silently.

## D8 — Pixel sizes, class order and the glow band

A software raster at the authored camera predicts (512 px, before the glow):

| Still | Class order | Smallest masks |
|---|---|---|
| pg-001 tick 3 | holds | pointer 9, free mark 26, tag 32 |
| pg-021 tick 4 | holds | pointer 0, locked mark 22, free mark 35 |
| pg-041 tick 5 | holds | pointer 2, free mark 14, pollen 17 |
| pg-061 tick 10 | holds | pointer 4, pollen 9, locked mark 11 |
| pg-081 tick 7 | holds | pointer 2, petal low 15, pollen 15 |

No class falls below 4 px in every still that holds it. The six drawn checks also keep the order; the red frame covers
50 px (pg-005, tick 4) and 32 px (pg-061 start, tick 6), the lit hold ring 2,387 px (pg-001, tick 4).

The glow band needs an emitter of some size. pg-041 and pg-081 hold only three present beads each: gain 0.0202 and
0.0101 at 512 px, 0.0477 and 0.0386 at 1,024 px. **Decision**: measure all five at 1,024 px (R4), in
`glowBandAndDarkBackdrop`, row 25; memory and time are in plan §Memory budget. Polar Waveglass met the same limit at 256
px and moved to 512. **Rejected**: a higher presentLevel (the bead would pass 0.96); a lower bound; other still ticks
(clarify Q5).

The raster uses one convex cell per arc step, no driver rules and a model of the shared blur. The simulator decides.

**Compared at analyze (2026-12-26).** R03-G19-05's raster had predicted 0.0373, 0.0303, 0.0325, 0.0316 and 0.0218 at 512
px; iOS 27.2 measured 0.0299, 0.0143, 0.0146, 0.0133 and 0.0073, a factor of 1.2 to 3. This model was run again at 1,024
px for all five stills: 0.0453, 0.0922, 0.0477, 0.0613 and 0.0386. A factor of 3 would leave pg-001 with 0.0114 and
pg-061 with 0.0134 at 512 px, and pg-041 with 0.0159 and pg-081 with 0.0129 at 1,024 px. The two rasters are not the
same program and the factor was read at 512 px only, so this is a warning, not a prediction.

## D9 — Flashes

pg-001's target between ticks 2 and 3, N = 16, 128 px, 180 frames to and fro: largest region change 0.2807, 2 flashes
in any 60 frames, with 0 … 4 resting frames at each turn (M). The scene can be counted and is safe. Time-Lock
Labyrinth's plan had to add rests; here one change per step is monotone, because petals, corolla and beads turn to
light once.

## D10 — Fail-closed codes

`VertexCode.uncoded` sets code 0. Code 0 is an arc, a stem, the cursor's ring and the sync ring; the loop gets L = −1.
No code 0 emits, so an uncoded part is dark without a second rule.

## D11 — Test route

Host suites for everything pure; iOS 27.2 through a `git archive` export outside the Documents folder; one build, then
three runs under 540 s. The five scene digests are compared in debug builds only. No test asserts wall-clock time. CI
group g took 149.2 s in its last mirror (`R03-G22-03.ci-mirror-g`), after the scene suites of R03-G21-04 were
committed.

## D12 — The pictures of iOS 27.2 (2026-12-27, simulator, 256 × 256 px; no device evidence)

- **pg-001 tick 3**: two open heads of light over a low ring of petals; the lit bead of tick 3 stands on each trail.
- **pg-021 tick 4**: three lit heads read at once; the calm sector is lower and greyer than the windy ones.
- **pg-041 tick 5**: three glass heads, nothing lit but three beads; the single petals are too small to count here.
- **pg-061 tick 10**: three lit heads; the sync ring is brighter than the thin hold ring outside it.
- **pg-081 tick 7**: three glass heads, a nearly empty low ring and three lit beads; the petals are too small to count.

The same five scenes were also drawn once at 1,024 px, only to look at them (no record, not stored). There the heads
stand apart, the low petals can be counted one by one, and the raised ones differ by colour; where a head is seen from
the side its rear petals run together. No value was changed; R03-G21-10 judges the count at full screen.
