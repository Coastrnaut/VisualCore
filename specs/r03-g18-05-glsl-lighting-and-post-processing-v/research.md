# Research: R03-G18-05 — Wavefront Weaver look

Sources read at `bb6374af0` … `1769e6c06` (the game's files are equal at both). Number tags: **[M]** model g1805,
**[R]** read from source, **[C]** measured before, with its check name, **[E]** estimate.

The model reproduces Color Vaults' look digest `5c9ae0cc…0b30` and R03-G18-04's records digest `bc5fd415…79b5` before it
predicts. Prediction digest `c050673b85915a053e010f1f05406dcf278ee3922335f1d7b30c444508397ba5`; two runs were
byte-equal; 0 self-checks failed. Its raster repeats the shared builders and camera but approximates the oscillator
tube's frames; it predicts, the GL still tests measure. No Swift or GLSL of this gate had been compiled when this was
written. "The spec's"
value or position below means the spec before the amendments A1 … A8 of the checklist step (2026-12-26), which follow
the decisions here.

## D1 — Part codes

Decision: spec clarify 1 unchanged. Source runs body, oscillator, hand; shells one run per drawn radius with 6 vertices
per facet point. The builder takes the level beside the snapshot, because `crestShell` needs the lattice size and the
snapshot holds none (:201 [R]; analyze A23). Over the 200 scenes at row 0: 326,144 coded vertices, 0 totals that differ
from the part [M]. The run builder calls the internal `crestShell` (WavefrontWeaverSceneCompiler.swift:105 [R]), so it
stays in the Scene module. Drawn radius counts of the 338 source readings: 23 have 0, 263 have 1, 48 have 2, 4 have 3;
none has more [M].

## D2 — States

Decision: field, sources, radii and judgement come from the snapshot; target and forbidden **cells** come from the
level, because the snapshot holds their states only (WavefrontWeaverScene.swift:201 [R]). The drawing takes the level it
compiled; a different fingerprint is refused as `sceneReason`. The spec's "records only" was corrected at the checklist
step (A8). Rejected: parsing the marks part's records text.

| [M] | starts | targets |
|---|---|---|
| targets lit / dark | 21 / 228 | 249 / 0 |
| forbidden quiet / burning | 76 / 1 | 77 / 0 |
| nodes, off every mark | 129, 107 | 316, 67 |
| scenes without a node / without shells | 53 / 8 | 0 / 2 |
| trough cells of 2,092 | 5 | 33 |
| woven | 0 | 100 |

Field values equal 1 exactly on nodes; 24,642 sampled points on 9 lattice sizes find their own cell [M].

## D3 — A shell is a mosaic

A crest plane of a 3-axis taxicab lattice also cuts cells one step nearer and farther. In the seven raster scenes only
20 … 70 % of the drawn shell fragments lie in cells of value 1 (57.0 % at ww-001, 20.1 % at ww-081) [M]; the rest show
their own cell's colour. This follows clarify Q2 and is truthful, but the spec's edge case "both of the shell's own
values" and "every crest cell" text describe the crest cells only. No code change; ruling R7 corrected the sentences
(A7).

## D4 — Class values

Linear luminance after the fit over 66 normals, 4 views and 4 sources, specular included [M]:

| Class | Least … largest | Cap |
|---|---|---|
| bed | 0.000716 … 0.070000 | 0.07 |
| rock | 0.002683 … 0.070000 | 0.07 |
| ringLit | 0.250000 (constant) | 0.25 |
| ringBlaze | 0.619532 … 1 | none |
| ringDark | 0.070000 (constant) | 0.07 |
| frameQuiet, handLocked | 0.007378 … 0.070000 | 0.07 |
| frameBurning, nodeFault | 0.140055 … 0.250000 | 0.25 |
| bodyBall | 0.008500 … 0.200000 | 0.20 |
| bodyBlock | 0.006552 … 0.070000 | 0.07 |
| oscillator (gain 0.7 … 1.3) | 0.051420 … 0.250000 | 0.25 |
| handTurn | 0.250000 (constant) | 0.25 |
| shell (gain 0.75 … 1.25) | 0.002694 … 0.250000 | 0.25 |
| nodeBead (nodeGlow 1) | 0.709198 … 1 | none |

Unwoven rings and turnable hands lie at their caps at every normal, so they are flat discs without modelling. Accepted:
they are signs, and their steady level separates lit from dark by 3.57. Without specular a bead is 0.568222 (nodeGlow
0.8, darkest normal) … 0.987050 (curriculum's largest), a woven ring 0.619532 … 0.893581, all in 0.55 … 1 [M].
The spec's drafting figures 0.571770, 0.987098, 0.619558 and 0.893678 differ by at most 1e-4. With specular 1 … 36 bead
pixels per 512-px still fit to white [M]. Shell luminance and opacity never fall with v on the grid [M].
Opacity 0.090658 … 0.344085.

## D5 — Marks are drawn after the shells

Every target cell is crossed by shells, so marks drawn before them are veiled, by an amount that depends on the camera.
Mean luminance at 512 px [M]:

| Still | woven ring, before | after | quiet frame, before | after |
|---|---|---|---|---|
| ww-001 | 0.611318 | 0.684619 | — | — |
| ww-021 | 0.594888 | 0.691808 | — | — |
| ww-041 | 0.572847 | 0.700283 | 0.036773 | 0.036773 |
| ww-061 | 0.640446 | 0.685860 | 0.072108 | 0.036933 |
| ww-081 | 0.456393 | 0.695368 | 0.076284 | 0.036238 |

At ww-081 the woven ring falls below 0.55, and a veiled quiet frame looks twice as bright as an open one. That is the
reason clarify Q3 gave for the beads. Decision (ruling R1): order backdrop, ground, source, shells, marks, nodes. It
costs nothing: the shared drawing takes the order from the caller. Rejected: a higher ringCore (still camera dependent);
only woven rings late (one part, one class). Sources stay under the shells; none of their classes carries a threshold.

## D6 — Programs and uniforms

Six programs with 8, 25, 12, 28, 26 and 5 declared vectors [M], all ≤ 32. The spec's "about 48" is not needed: constants
are interpolated and the shells' unused world centre is dropped.

## D7 — Look table

Values are the spec's. `blockTint` 0.2 is a literal in the spec's class text and missing from its constants list; a
change to it would not change the digest. Decision (ruling R2): a named constant encoded after glassCap. Predicted
digest `c5a4dbeff2524a5c48023a650a46797dfd294ba579ca20bf2b0f7dfeb37674c4`; with the spec's list
`98d7b8da0d0d0e67eb8f7533625093a0aebaf26a292c57820e5199a2217faf17` [M]. Lines hold 2, 40, 75, 75, 75 and 71 fields.

## D8 — Chase

`TravellingWave.gain` is core · (1 + wave · sin 2π(x − b/P)) (TravellingWave.swift:30 [R]); its crest is at x = 1/4, not
0. At the spec's position θ/2π − φ/12 the bright spot at beat 0 stands at 90°, 180°, 270°, 0° for phases 0, 3, 6, 9: a
quarter turn past the hand, against US4 AC2 [M]. Decision (ruling R3): add 1/4. Then it stands at 30° · φ for all 12
phases and moves towards rising phase, as a turn does [M].

## D9 — Pulse direction

At position (i + 0.5)/R and length 0.5 the lag between neighbouring shells is 2/R turns. For R = 2 that is a whole turn
(both shells brighten together), for R = 3 two thirds, which the eye reads as one third **inward**. Lags in turns, over
the stored wavePace [M]:

| R | spec | position (i + 0.5)/6 |
|---|---|---|
| 2 | −0.088 … 0.109 | 0.304 … 0.370 |
| 3 | −0.392 … −0.261 | 0.304 … 0.370 |
| 4 | −0.446 … 0.456 | 0.304 … 0.370 |
| 6 | 0.304 … 0.370 | 0.304 … 0.370 |

Decision (ruling R4): divide by 6, the most drawn radii, so the pulse runs outward at one speed for every source. Look
values and digest unchanged. 263 of 338 source readings have one shell: there the pulse only breathes. Pulse and chase
pass rhythm 0; only beads breathe (FR-006).

## D10 — Glow band and still size

Gain of the 4-px band outside beads and rings with the tier-0 glow [M]:

| Still | 256 px, marks before | 256 px, after | 512 px, before | 512 px, after |
|---|---|---|---|---|
| ww-001 | 0.024541 | 0.029649 | 0.040862 | 0.051258 |
| ww-021 | 0.016550 | 0.019906 | 0.033557 | 0.042705 |
| ww-041 | 0.004799 | 0.008202 | 0.020117 | 0.029149 |
| ww-061 | 0.016716 | 0.019157 | 0.033048 | 0.038557 |
| ww-081 | 0.004972 | 0.014342 | 0.012381 | 0.035522 |

At 256 px a bead of ww-041 covers about 13 pixels and 4 of 5 stills miss 0.02. Decision (ruling R5): stored stills stay
at 256 px; class order and band are measured on unstored 512-px draws, as R03-G19-05 does. With R1 the least gain is
0.029149. Raising the intensity to 1.5 was tried while drafting: ww-041 stays below 0.02 at 256 px.

## D11 — Order of nested shells

The shared drawing orders parts, not triangles. Shells of one source nest and those of several cross, so some pixels
blend in the wrong order. Against per-pixel depth order: at most 4.36/255 in the seven 512-px scenes; over all 200
scenes at 96 px at most 13.28/255 (ww-084 target, three sources), 7,598 of 128,790 shell pixels above 2/255 [M]. The
order is computed on the CPU and is the same on every run, so stills stay reproducible. Accepted; the composite test
uses a pixel with known layers in draw order. Rejected: one part per facet (up to 48 per source), order-independent
transparency (a second pass design). The most layers at a pixel is 11 [M].

## D12 — Flashes

Every gain is one sine of the beat period, so a class level turns twice per period. In a 60-frame window at 240 frames
at most one turn occurs; at the shortest allowed period, 60 frames, two turns, one flash; the limit is 3. The largest
bead swing is 0.169171 over 120 frames [M]. The 240-frame run at 128 px confirms it once, on ww-001's target: of the
five still scenes it has the largest beads (418 pixels for 3 at 512 px) and the largest nodeGlow, 1.194147 [M]. At 128
px that is about 26 bead pixels in all, about 9 per bead, so a region changes little and this run can hardly fail; the
arithmetic bound above is the proof, tested on the host (analyze A32). A woven change is a step driven by a move, not by
the beat; R03-G18-06 keeps at least 10 frames between two drawn state changes.

## D13 — The bed is darker than the backdrop

The shared key comes from +z and slightly below (LitShading.swift [R]), so an upward face gets ambient light only: bed
0.0026 … 0.0029, backdrop behind it 0.0134 … 0.0222 in the five stills [M]. This is the bed drawn without the shells;
with them its pixels hold the composite and lie at 0.0042 … 0.0151 [M], so the still test measures the bed on the frame
drawn without the shells (analyze A24). SC-002's "every measured part above the backdrop" fails for the bed; every other
class passes. Decision (ruling R6): exempt the bed, as R03-G17-05 did; its mean is printed and must be above 0. "Shells
above the bed" holds with a wide margin.

## D14 — Refusals

Order: tier; non-finite fields; ranges in encoding order; amplitude sums; shell opacity; light; backdrops; glow. A wrong
number of backdrops is named `backdrops`; a channel above 0.05 is `backdrop.<palette>.inner.r` … `.outer.b`. 18 bad
values are refused by their own name [M]. `GlowSetting`, `RadialGradient` and `LitLight` check themselves, so of a
backdrop only a channel in 0.05 … 1 or a wrong number of backdrops, and of a glow only a soft start at or below 0.25,
can reach `WeaveLook.init`; the step "light" is a third guard that cannot fire (analyze A10, A36). Two spec refusals
cannot fire behind the ranges: 0.5 + 0.3 is not above 0.8, and 0.6 · 1.15 = 0.69 is not above 1. They stay as guards;
the test lists them as unreachable instead of claiming them.

## D15 — Stills

| Still | Palette | Lattice | Sources | Nodes | Targets | Frames | Rocks | nodeGlow |
|---|---|---|---|---|---|---|---|---|
| ww-001 | lagoon | 3 × 3 × 1 | 1 | 3 | 2 | 0 | 0 | 1.194147 |
| ww-021 | shallows | 4 × 3 × 1 | 1 | 4 | 2 | 0 | 1 | 1.106149 |
| ww-041 | twilight | 4 × 4 × 1 | 1 | 2 | 1 | 1 | 0 | 0.917683 |
| ww-061 | shallows | 4 × 3 × 2 | 1 | 5 | 3 | 1 | 2 | 0.913421 |
| ww-081 | aurora | 4 × 4 × 2 | 3 | 2 | 2 | 3 | 3 | 0.884250 |

Unstored checks: ww-058 start (`unwoven::1`, burning frame 0.171829, fault bead 0.200800, lit rings 0.25) and ww-002
start (lit 0.25, dark 0.07) [M]. In every scene beads and woven rings > shells > bed.

**The pictures** (looked at by the lead, iOS 27.2 simulator, tier 0, 2026-12-26; not device evidence):

- ww-001: two woven rings and three beads glow, the shells stand as clear folded glass, the block source sits in its
  teal contour. The cell ramp is only faint at 256 px.
- ww-021: one closed shell holds the ball source; four beads and two rings glow around it.
- ww-041: a wide low shell pair; the single ring and both beads are plain, the quiet frame is dark but readable.
- ww-061: rocks and source stand out behind the front shell; three rings and five beads glow.
- ww-081: three sources in teal, olive and violet contours, two rings; the quiet frames are the hardest thing to see.
- ww-084 (512 px, not stored): five rings and all beads read through many crossing shells; darker and lighter facets
  meet at the crossings, and no ring or bead is veiled there. The bounded order error does not mislead.

Two points go to R03-G18-07: quiet frames and the lowest cells of the ramp are weak at 256 px, so its clues must name
them.

## D16 — CI and simulator

Group c holds five games since `1769e6c06` (ci.yml:316 [R]). Its last mirror, 454.5 s, still had Phase Garden and Moire
Observatory (`R03-G20-04.ci-mirror-c-r2` [C]); the spec's 374.9 s is older. With the five games it took 314.8 s
(`R03-G20-04.ci-mirror-c-r3` [C], read at the analyze step). New host tests 5 … 15 s [E]. Simulator runs use a `git
archive` export, because the simulator hangs opening files under ~/Documents (2026-12-26).

## D17 — Reuse

No new lift. R03-G17-05's lift is in the source since `023c1a8fc` (analyze A33). `ww_cell`, the inverse of
`LatticeLayout.cellCentre`, has one caller; the 3-stop ramp and the 4-in-a-vector unpacking are two lines each. If
R03-G20-05 or R03-G21-05 needs one, that gate lifts it and names both callers.
