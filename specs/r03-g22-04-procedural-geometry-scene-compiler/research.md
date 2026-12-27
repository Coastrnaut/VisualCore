# Research: R03-G22-04 — Moire Observatory scene

All facts were read on 2026-12-26 at `6174855ab` (specify and clarify at `c74441056`). No Swift was built or run for
this plan. "After <row>" marks what only Swift can answer.

## 1. The model

Ten files, installed as `.autonomy/private/lead-scripts/g2204`:

| File | Content |
|---|---|
| `rules.py`, `levels.py` | the rules and the ten fixed levels, copied unchanged from R03-G22-03's plan model |
| `facts.py` | committed pins with their source lines; the spec's figures |
| `mesh.py` | count formulas of the shared builders, and twins that build positions and triangles |
| `scene.py` | layout, shapes, records, cache keys, rules bound, first view |
| `run_all.py` | the checks |
| `out.txt`, `probe.txt` | its output; the 354 promised probe lines |
| `pixels.py`, `relief.py` | added at checklist: the front pixels of §2 and the heights of §3; not part of `run_all.py` |

Run: `python3 -I -B <folder>/run_all.py`, about 20 s. The repository is found by walking up from the current directory
or given as an argument. Result: **80 PASS, 0 FAIL, 15 DIFF**, exit 0. Two runs from different directories gave equal
output.

**Reproduced first** (25 checks; the run stops if one fails): file SHA-256 `b64e96b9…`; catalog digest `ab7c5836…`; ten
level fingerprints; readout hashes `f2ef54a9…` and `299b1590…`; nine judgement digests; the ids; every start missing,
every target solved, every witness reaching its target.

**What the model proves and what it does not.** Truth is integer or exact rational arithmetic. The builder twins check
counts, closure, winding, degenerate triangles, shared positions and bounds over 4,508 distinct parts. They are a second
writing of the builders, not the builders: the Swift meshes are closed as well (`everyPartIsClosed` in `host-scene`).
Mesh digests are not
predicted, because the last bits of sine and cosine depend on the library.

The spec's own drafting script was not kept, so this model is new. It shares only the rule files with R03-G22-03.

## 2. The spec's figures

**Equal:** the piece table; all 12 scenes of the scene table on four rows; the rules bound on four rows; the sums over
200 scenes; 9 … 15 parts; the least and largest scenes; the records digests `0fd8ae84…` and `3ac3ff27…` and the records
text; 491 settings with 2,905,432 vertices; 691 gratings, 691 dials, 491 fields; at most 33 keys per level; 391 edits
with 391, 336, 244 and 135 changes; the curriculum facts; 17 bars and 72 lit points as limits; both memory figures; the
16 starts of counterexample 1; counterexamples 2 and 3; 363 combinations.

**Different** (the 15 DIFF lines):

| Figure | Spec | Model | Reason |
|---|---|---|---|
| distinct star keys | 324 | 333 | 324 distinct star texts; D11 keys by the setting, and 333 settings show a star |
| distinct keys in all | 2,197 | 2,206 | follows |
| targets with a crossing that is no star | 4 | 5 | mo-077 was missed; it has five such points, all on drawn bars of all three layers |
| bounding radius mo-001, 021, 041, 061, 081 | 7.1, 8.3, 9.3, 10.2, 16.5 | 6.845, 8.118, 9.032, 9.946, 16.416 | measured from the placed shapes |
| least dial distance, all skies, 2 / 3 / 4 layers | 46.8 / 45.1 / 44.4 | 47.60 / 45.76 / 44.70 | follows from the radii |
| least dial distance, curriculum | 48.3 / 45.1 / 44.4 | 49.67 / 45.76 / 44.70 | follows |
| cell width, 12 × 12, 4 layers | 8.6 points | 8.48 points | middle of the board, in the board's plane |

With the radii a world unit is 14.7 … 6.1 px in the stills and a bar 1.33 … 0.55 px.

Counterexample 1 counts crossings of full lines. Bars end 0.35 past their last lit point. With bars instead of lines the
five targets stay five and the starts fall from 16 to 14 (not mo-001 and mo-015). The 16 starts: mo-001, 005, 006, 012,
013, 014, 015, 017, 019, 035, 043, 047, 062, 063, 081 and 092. Crossings per target, whole lines and
drawn bars: mo-045 3 and 1, mo-049 3 and 3, mo-066 6 and 6, mo-077 5 and 5, mo-095 2 and 2.

**Pixels of the stills** (added at checklist; the model's twin meshes at row 0, projected at 256 × 256 with the square
first view, one sample per pixel centre, nearest surface wins; no GL ran):

| Still | Covered | Coverage without gratings | Front pixels: grating | stars | marks | field | frame | dial | verdict |
|---|---|---|---|---|---|---|---|---|---|
| mo-001 | 13,146 | 0.9999 | 463 | 177 | 109 | 154 | 446 | 1,162 | 569 |
| mo-021 | 12,533 | 0.9997 | 542 | 122 | 78 | 161 | 460 | 1,596 | 383 |
| mo-041 | 15,044 | 0.9999 | 869 | 114 | 58 | 229 | 507 | 1,568 | 418 |
| mo-061 | 15,095 | 0.9997 | 818 | 99 | 85 | 269 | 467 | 1,535 | 382 |
| mo-081 | 12,955 | 0.9999 | 469 | 18 | 24 | 114 | 264 | 2,394 | 164 |

So the coverage measure cannot see a missing grating, and the front pixels predict how many pixels change when a kind is
left out. Every bar has at least 5 front pixels. At mo-081 78 of 126 balls, 16 of 120 posts and 3 of 3 masts have none.
(Corrected on 2026-12-26 at implement: the model had drawn every ball in the last layer's plane; no count, bound or
record of the model changes, and `probe.txt` is the same.)

## 3. Layout decisions

- **Frame.** Read from the outermost points, a bar's end reaches at most √(0.35² + 0.045²) = 0.353 and the rail's inner
  edge is at 0.395. Read from the board's edge the frame would stand outside the board. So the first reading holds.
- **The camera must not move on an edit.** The bounding sphere is made from all parts. If a mast, cap or hoop reached
  further forward than the level-only parts, every appearing star would move the camera. The caps' front is at z_top +
  0.41, so the corner posts end at z_top + 0.42, one hundredth in front of it. Pips, tags and rods stay inside the
  board's edge. The model finds the sphere of board and frame for all 491 witness settings and 14 named scenes, on the
  finest and the coarsest row.
- **Corners.** Two capsules of equal radius whose axes end in one point share ring and pole positions. In mo-001 at
  row 0 the frame would share 32 positions and have 24 edges with more than two triangles, the verdict 16 and 12. The
  shared validation would refuse both parts, and FR-R03G2204-009 forbids shared positions. An offset of 0.01 at the
  upright ones removes all of them on every row.
- **Four-cornered bands.** `aligned(along: (0, 0, 1))` puts the first corner of a 4-segment band on an axis, so the
  frame of a forbidden point stands on its corner. Its sides are 0.283 from the centre at the outer edge. Ring and frame
  stay apart in outline, which is what tells them apart.
- **Gaps** (least, world units): bar end to rail 0.042; tag to post 0.040; diamond to rod 0.030; lock mark to dial ring
  0.038; needle to sectors 0.076; hoop to neighbouring cap 0.220; ring to neighbouring four-cornered frame 0.220; two
  such frames 0.200 (only `r03-g22-wide` has that pair). These are formulas over the layout constants, so a line that
  repeats them proves nothing about a mesh. The Swift test measures the compiled parts against them (contracts/scene.md
  §8 Gaps). At analyze the same measurement was made on the model's twins, 14 scenes on four rows and the 200 curriculum
  scenes on rows 0 and 3: no gap is below its formula.

- **Height as a cue.** In the first view at 390 × 844 the raised sector of an offset dial stands 2.63 … 4.72 points
  above its neighbours over all 363 skies (0.70 … 3.60 with a fixed depth of 0.16), and one step of a field post 0.19 …
  0.94 points (from the layout's box).

## 4. The star outline

Callers, near copies and the proof are in contracts/star-outline.md. Both callers were read line by line: each appends
the outer, then the inner radius and calls `polar` with one sample from π ÷ 2. The shared source file is new, so no
existing builder changes. The task text named the callers' folder `Core`; both files are in `Scene`.

## 5. Cache

`MeshCache(maxEntries: 256)` and its default 32 MiB. 132 entries at most for one witness on all rows; at most 7,288,000
bytes. A rules-bound snapshot at row 0 is 1,732,688 bytes and its largest part 725,760, so 19 such snapshots fit. A long
play on the largest skies evicts by bytes. That costs a rebuild and changes nothing.

The setting code is exact: a rotation below 8 and an offset below 6 give 48 values per layer. The key ranges of 40
(row, slot) pairs are disjoint.

## 6. Refusals

Per level the model tries lists that are one too long or too short, every rotation −1 … 8 and every offset −1 … p on
every layer from the start: 5,136 settings, of which 3,148 are boards, 400 fail by "layers", 1,200 by "dial" and 388 by
"locked". The reason is nil exactly on the boards. The enumeration is written out in contracts/scene.md §8.

No legal scene steps down, so the step-down is tested through the internal budget parameter: mo-082's target (17,943 /
16,315 / 11,215 / 10,323) with 17,000, 12,000, 11,000 and 10,000 vertices takes rows 1, 2 and 3 and is refused once.

## 7. Time

| Suite | Work compared with R03-G21-04 | Estimate |
|---|---|---|
| scene tests | 800 curriculum scenes (5.8 million vertices) and 491 witness scenes (2.9 million); Phase Garden's suite took 123 … 137 s | 100 … 180 s |
| group g | 149.2 s before this gate, plus the scene suites and the probe | 270 … 340 s |
| release compile of mo-082's target | Pendulum Timeglass: 7.0 ms for 8,312 vertices; scaled to 17,943 | about 15 ms |

These are estimates. Measured: 120.9 s (`host-scene`), 277.5 s (`ci-mirror-g`), 21.609 ms (`compile-time`).

## 8. Unknown until Swift runs

| Question | Known after |
|---|---|
| Do the contract's declarations compile, with typed throws and `Sendable`? | the contract compile (wave 1) |
| Are all Swift meshes closed? | `host-scene` |
| The five scene digests | `host-scene` and `host-scene-a2` |
| Are the digests equal on iOS 27.2? | `sim-27-x` |
| Coverage of the five stills, and pixels that change without a kind | `sim-27-x` |
| The scene's public count (289 predicted for the game) | `documented-decls` |
| Compile time | `compile-time` |
| Time of group g | `ci-mirror-g` |
| iOS 26.5 | X-R03-G22 |

## 9. Risks

- **Shared files.** `Package.swift` and `README.md` were modified by another gate at this draft. Photon Orchard's
  public count rose from 302 to 424 while this plan was written (R03-G17-05, `85e631d24`); its star loop and pins did
  not change. Totals (6,591, 424, 536, 221) and line ranges can move again before implement.
- **Group g grows from two sides**, because R03-G21-05 adds look suites. Row 27 decides on the final tree.
- **R03-G22-03 is still pending in the ledger.** This gate is recorded after it. A change of the curriculum would change
  most predictions; the first block of the model would stop.
- **Thin bars** in the largest stills: the plan's pre-mortem.
- **Text formats of numbers.** The probe prints three and six decimals of floating-point values (`dial_distance`,
  `bounds`, `gaps`). A last-digit difference there is read by the lead, not hidden by a tolerance.
