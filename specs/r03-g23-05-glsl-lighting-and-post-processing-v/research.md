# Research: R03-G23-05 — Aurora Geode look

Date 2026-12-27. (M) is a result of the independent model `g2305` (standard library Python, seven modules and a runner,
no repository code imported). It first reproduces the records digest of the 200 stored scenes of R03-G23-04
(`d94f22a1…aa45d`), then compares the spec's figures. Its scenes have exact spheres, capsules, prisms and boxes, but no
bevels. Its ray cast predicts pixels; it is no simulator evidence.

## Model results against the spec

| Figure of the spec | Model | Verdict |
|---|---|---|
| palette counts, variety extremes, N counts, beat 218 … 267, still levels | equal | reproduced |
| states 816, 0, 0 and 473, 343, 224; check scenes 9, 14, 13, 3, 9 | equal | reproduced |
| 2,274 kept, 469 begin, 350 end; 155 both, 21 neither; 53 and 19 turns; 15 and 16 curtains | equal | reproduced |
| 35,367 overlaps, 0 wrong | equal | reproduced |
| palette luminances, base 0.809 and 0.070, composites, beat ranges, red shares | equal | reproduced |
| least interior distance 0.7071; 30,441 vertices, 974 kB | equal | reproduced |
| least contrast 3.50 matched, 2.44 dark | 3.49 and 2.43 without the frame (full colour instead of grey) | agrees |
| phone view 4.08 and 2.43 | 3.75 and 2.41 with the dropped frame, which touches a neighbour's sample point; 4.08 when it is also turned | agrees |
| SC-003 with **all** occluders | **83 of 343 dark badges below 2.4, least 1.89** | **miss**: R1 |
| covered by marks at 1.05: 68 + 21 | 66 + 21 (outlines instead of discs) | rejected variant, close |
| opaque curtains 508 and 29; badge light 0.25: 507 | 507 and 27; 496 | rejected variants, close |
| old diamond hides 13 of 224, plate 1 of 224, diamond at 2.00 touches 28 | 14, 6 (7 when thicker), 42 | R6; O2 stands |
| glow band at least 0.02 | 0.0263 … 0.0333 | met, small margin |
| flash bound 3 over steps | 2 in any 60 of 180 frames; largest change 0.138 | met |
| 21 draws in a step | 17 | better: D3 |
| slab about 24 vectors | 25 by hand count | below 32 |

Not re-derived: marks at opacity 0.35 (16 dark badges), a rejected option of O1; the dot sizes at 256 px, marked (E).

## D1 — Marks and curtains as two merged parts

**Decision**: over the union of both snapshots, in lane order; weights and states are uniforms. **Rationale**: the order
must be common to all curtains (C5), and a merge per frame would upload buffers. A union has at most 16 lanes (M).
**Rejected**: a part per facet; only the drawn snapshot's lanes, which would rebuild in the middle of a step.

## D2 — Motion in a vertex stage

**Decision**: three small stages, each with the twin `moved`. **Rationale**: lifted marks, dots, plate and step touch no
mesh, record or pin. **Rejected**: editing the scene compiler (five pins), CPU rebuild.

## D3 — One fan per light

**Decision**: older fan for p < 0.5, newer from 0.5. Both are stubs of 0.45 there, and the older fan turned
forward by half the turn lies, band on band, where the newer one turned back by half does, so nothing jumps.
**Rationale**: 17 draws instead of 21, one weight per light for its traces, never six rays.

## D4 — The slab's uniforms

**Decision**: distances of the eight compass facets in two vectors, light places in two, twelve exits in six, one weight
vector. **Rationale**: written plainly (8 planes, 12 segments) the program needs 36 vectors. **Checked by**
`uniformVectorsStayBelow32`.

## D5 — Glass albedo

`GlassShading.colour` needs an albedo and the spec named none before R5. 0.30 is the lamp albedo of the look family. At
it the slab reaches its cap 0.04 in four palettes and 0.036 in obsidian; panes 0.141 … 0.150 (M).

## D6 — Dots

The faces of a die on a 0.09 lattice. Three dots on a diagonal stand 0.127 apart, not 0.18 as the outer dots of a four
(spec O3 is corrected); at 1,024 px in ag-081 they are three regions of 37, 38 and 40 px (M), at 512 px in ag-082 they
merge. Rejected: an equal-sided three with spacing 0.18; it is no die face, but it is the fallback if the simulator
merges them.

## D7 — Camera of a step

`camera(_:aspect:)` frames the snapshot, whose height is 1.065 for one or two lights without a stray verdict and 1.225
with one. A step across that border moves the view centre by up to 4.4 px at 1,024 px (M). The level camera is constant
per level; readability holds in it (3.24 and 2.43 before R12, 3.50 and 2.50 with it, M). Rejected: blending the camera
with p (everything drifts, although
O5 says that kept curtains do not change); changing the compiler.

## D8 — The frame

The figures are those of the drafted opacity and nine points, before R12 (D12).

| Variant | Dark below 2.4 | Matched below 3 | Least dark, matched |
|---|---|---|---|
| at its built height (y 0.20) | 83 | 0 | 1.89, 3.49 |
| dropped by 0.10 | 0 | 0 | 2.43, 3.24 |
| dropped and turned 45° on straight facets | 0 | 0 | 2.43, 3.49 |
| scaled by 1.4 | 28 | 7 | 1.62, 2.57 |
| turned only | 52 | 0 | 2.11, 3.49 |

The drop alone is enough; the turn adds a rule per facet for 0.25 of contrast.

## D9 — Caustic lines

At a trace's centre the uncapped sum is about 0.10 even in a dark line, so the cap 0.10 makes both equal. With the cap
at 0.04 + 0.06 · t · line the luminance runs 0.071 … 0.100, 0.064 … 0.100 and 0.057 … 0.100 at causticGlow 0.8, 1.0 and
1.2 (M) on tiers 0 and 1. On tier 2, with the share 0.40, the contrast is 1.15, 1.19 and 1.24, so FR-003 asks for 1.1
there. Rejected: a higher cap (rods would lose their 2 : 1), a lower `traceCore` (the trace itself pales).

## D10 — Glow band

A ray cast at 1,024 px with the shared pass at half size gives, for ag-001, 021, 041, 061 and 081: 0.0333, 0.0303,
0.0280, 0.0281, 0.0263. Counting curtain feet only (v ≤ 0.25) changes it by at most 0.002, so the diluted curtain tops
are not the risk; the solved ring is the largest emitter (15,650 … 20,732 px). Two scenes outside SC-007: ag-001's start
0.0305 (its light alone), ag-082's start 0.0153. The ray cast of R03-G19-05 was 1.2 to 3 times too bright against iOS
27.2 (S). A factor of 1.2 leaves 0.022 for ag-081, a factor of 1.4 misses.

## D11 — Flash safety

Steps at N = 20 back to back, ag-021's second edit, 128 px, glow on, level camera: 2 flashes in the worst 60 frames,
largest region change 0.138. A beat of 224 frames changes a region by 0.017. The largest red share of a drawn pixel is
0.59 in both sequences and 0.61 at ag-082's plate. The bound of the spec (3) is not reached, because no region both
loses a curtain and gains one at full strength in this edit; the rule for step starts stays necessary. The edit ends at
`solved`. A ring that appears at full light changes a region by 0.138 between two neighbouring frames, one whose
luminance rises with its share by 0.032; flashes and largest change stay the same (M, extra run). Over the 311 edits 111
have the same dark or stray verdict before and after, so an equal verdict stands still. Of the 257 corner beads of
changed lights 58 have a bead of the same band at the same corner afterwards; a bead still follows its light, since its
rod does.

## D12 — Readability over tiers and time

Tiers 0 … 3 at causticGlow 0.8 and 1.2 give the same least values, since no opacity or level depends on the tier except
the shimmer. Over 12 phases of a beat with shimmer and rhythm the least is 3.24 matched and 2.43 dark (M). Shimmer only
lowers the opacity, which helps the badge. With the level camera the least is 3.24 and 2.43 over a beat. On 390 × 844
either camera gives 3.75 and 2.41 calm and 3.72 and 2.41 over a beat (M, extra run of the model's modules, not among its
99 checks). The phone view's margin of 0.01 for a dark badge is the smallest of all.

**Corrected on 2026-12-27 (R12).** These figures took five points beside the triangle badge for badge. On finer and
finer equal parts of the triangle the least dark contrast goes 2.362 (9 parts), 2.425 (16), 2.395 (64), 2.396 (256),
2.401 (576), 2.400 (1,600). With alphaTop 0.06 the 64 and the 256 parts agree to three decimals: 2.501 dark and 3.492
matched in the authored view, 2.503 and 3.496 with the level camera, 2.532 and 4.081 on 390 × 844; over a beat 2.502
and 3.463, 2.504 and 3.468, 2.532 and 4.021 (M). The figures over a beat take the
shimmer at each curtain's own lane position (contracts/look.md); the check of `run_all.py` that does not prints 3.44
and 2.51. Both pass the limits.

## D13 — What only a build could tell

Known since 2026-12-27: look digest 605423a7…0ad07d on the host and on iOS 27.2; at most 25 uniform vectors; 460 public
declarations; 8-bit parity within 1/255; band gain 0.031 … 0.037; 74 scene tests in 105 s of the CI mirror.

## D14 — Copy check and the shared window share

**Decision**: the three windows of a step call `TickBlend.windowShare(_:from:to:)`, which R03-G20-05 lifts once for four
looks. **Rejected**: a local form until a second caller is committed. The comparison of this look with every round-three
look (FR-R03G2305-012) is made at T-002 and written here.

**Comparison (T-002, 2026-12-27)**, against the round-three looks at `bdb883507` and the Moire draft: the codes map this
game's own part kinds onto the shared `VertexCode.coded`; ring, stray, plate and curtain rules have no sibling; every
light, glass, level, blend and backdrop term is a call of a shared function. Three lift candidates, none lifted here
because each has one caller or one line: the red-flash count of the safety tests; `piece(of:start:count:)`, a vertex
range of a mesh as a mesh of its own; `breath`, one line around `TravellingWave.gain`, which Pendulum Timeglass,
Time-Lock Labyrinth and Moire Observatory have too and which the next gate that changes VisualCore should lift.

## D15 — The pictures of iOS 27.2 (2026-12-27, simulator, 256 × 256 px; no device evidence)

- **ag-001 target**: one light, three rays and three curtains on W with their lit signs, inside the bright ring; clear.
- **ag-021 target**: two lights and nine lit signs; the coloured rays read at once, and the light trace under them too.
- **ag-041 target**: two lights on violet glass; the rays start white and end coloured; clear.
- **ag-061 target**: three lights and fourteen lit signs, the three on the short N side close together but apart.
- **ag-081 target**: three lights and thirteen lit signs on the cut crystal; busy, not noise; no value was changed.
- **ag-001 start**: no ring; three dim signs, one inside the frame and whole, as R1 asks.
- **ag-082 start**: no ring; two broken curtains and one dark mark on a reddish plate; the bars are 1 to 2 px wide here.

At this size three things are too small to read: the dots on the lights (at most 3 px; at 1,024 px
`dotsAreCounted` counts 1, 2 and 3), the upper half of a curtain and the bars of a stray one. R03-G23-10 looks at
them on a full screen.
