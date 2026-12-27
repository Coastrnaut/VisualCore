# Research: R03-G24-04 — Snowflake Foundry scene

Inputs: the clarified spec; the archived plan prompt with its overrides; the executed plan of R03-G23-04; the plan draft
of R03-G25-04 as the second caller; the code at `37037af35`; the independent model. "Model" marks a predicted figure.

## Model

Place: `.autonomy/private/lead-scripts/g2404` (the specify step's scripts are beside it in `g2404-draft`). It is written
from the rule text and the spec, reads only the stored curriculum, and imports no repository code. Growth, facets and
records are integers. Vertex counts come from the builders' formulas and are checked against meshes built again in
Python. Floats measure places, gaps and pixels only.

It reproduces the spec's scene table, rules bound, row sums and step counts, and both records digests. It predicts
`probe.txt` (334 lines) and:

- counts digest at the last ticks `8fae55ae500132def61a6aace2f8d7c63a99aea41b9a5f5a312b10e785fddcfe`;
- counts digest at every tick `ddef682670542a902f7a9c2d7ba99615c30065cd02ca345fc815064bacf03543`.

### Differences from the spec

The spec was amended on 2026-12-27 (plan R3); its column shows the draft's figures.

| Figure | Spec | Model | Reason and effect |
|---|---|---|---|
| Cache keys, every tick | 5,966 in all, at most 147 | 5,335, at most 132 (sf-100) | the spec counted absent arms and repeated rules |
| Cache keys, last ticks | at most 27 | at most 26 | the same |
| Eviction on one row | cannot happen | the same: at most 19.0 of 32 MiB (sf-085, rows 0 and 1) | `MeshCache` counts 32 bytes per vertex and 12 per triangle; several rows can evict, and a test rebuilds and compares |
| A code for every arm | codes 0 … 255 | 163 arms in the curriculum, 342 in the rules | hand-over to R03-G24-05 |
| Clock in the omission check | at least 100 pixels | 86 pixels show it in sf-001 and sf-021 | plan R1 |
| Mould cells | 7 … 127 | 7 … 127 | the doc line SnowflakeFoundryMould.swift:51 says 19 … 127; the bounds 1,1,1,1,1,1 give 7 |

Mesh and scene digests are unknown until Swift runs.

## D1 — The lift, and when

Six pieces in one commit of this gate, before scene code. Four have two existing callers that were read line by line;
L5 and L6 serve this gate and R03-G25-04. Exact signatures, differences and forwards: contracts/lift.md. The lead ruled
that each gate makes its own VisualCore commit with its own baseline update and regression. Corrected at tasks,
2026-12-27: only one such change is open among all gates, until its reference rows are green (plan R4).

- Rejected: lifting after the scene (a changed curriculum would be found late); generic callbacks for the error type in
  L3 (both callers throw one case only); one repair with a mode switch (the callers differ in counting, not in choice).

## D2 — `HexLayout` as a namespace

R03-G25-04 calls `HexLayout.point(_ cell: HexCell, origin: Vec3)` and expects an `enum`. An earlier draft of this plan
had a value with an origin inside. The namespace serves both: Geode Locksmith passes zero, this scene passes (−cx, 0, cr
· √3 ÷ 2) and adds the height of each shape itself. A second `point` takes fractional places, because walls stand at
offset 7/8.

- Rejected: a stored origin (two forms for one formula); a `LatticeLayout` option (that lattice is square).

## D3 — The nearest raster

Four private rasters were compared: Pendulum Timeglass, Time-Lock Labyrinth, Phase Garden, Aurora Geode. Projection,
skip limits, inside test, screen-linear depth and the "less" rule are the same in all. They differ in what they keep.
Both hexagonal scenes need only which mesh and which triangle is in front, so `nearest` returns two index lists.

- Guarded by `DEBUG || VISUALCORE_AUTOMATION` like `exclusivePixels`; the shipped app has no use for it.
- Rejected: a sample type with position and normal (no caller in either gate); editing the recorded copies; the
  test-support target (it does not depend on VisualCoreScenes).

## D4 — One readout, one path

Every part, record and the verdict use one `readout`; `readoutHash` and `judge` give the closing lines. `compile` asks a
fresh cache, so cached and uncached scenes cannot drift apart. The judgement of a certified-impossible level is
`impossible`, but the verdict shape follows the physical judge (fixture cx-symmetry: excess at 0.-2).

- Rejected: recomputing neighbour counts for the arms from the rule; arms follow from the frame alone.

## D5 — Shapes the spec left open

| Point | Decision | Reason |
|---|---|---|
| Plain spire (rows 2, 3) | the profile without its fourth point | same height and foot, so ages read the same |
| Four-point arm | radii 0.26 and 0.15 | keeps length and widest width; arms at one cell stay 0.24 apart |
| Lock bar bevel | 0.02 | as the walls; far below half of 0.14 P |
| Inert disc | 0.05 P high | lower than the thaw ring's 0.10 P, so the three values differ in height too |
| Clock row | 0.15 P south of the console's north edge | 0.0362 P clear of the tiles |
| Snapshot | carries `ice` with `frozenAt` and `age` | R03-G24-05 animates births without counting again |

Bar axes: facet i runs along `HexCell.directions[i + 1]`. The model checks this for all facets.

## D6 — Cache

Keys are packed integers without collisions: row, kind, index and an exact code (contract §5). The rule number replaces
a hash. Level parts are kept once per row outside the cache.

One row with every tick of a witness stays below both limits (132 of 256 entries, 19.0 of 32 MiB). All four rows do not
(528 entries, 55.8 MiB); then parts are rebuilt. The row is in every key, so a clock, which looks the same on all rows,
is built once per row.

- Rejected: raising a limit (a player stays on one row); a clock key without the row (a second key form for a mesh of at
  most 288 vertices); keying arms and ice by their cells (longer keys, few extra hits).

## D7 — Camera and visibility

At pitch 1.0 and 512 × 512, 11 of 1,862 empty plinths and 355 of 2,772 plinths under a spire are less than half visible;
the least share is 0.22. At the shared pitch 0.35 it would be 170 and 2,154. Both agree with the spec.

At 256 × 256 every spire, plinth, star, arm, tile, value and mark covers at least one pixel in all 200 scenes on rows 0
and 3. Floors are about four fifths of the least value, and lower for values up to 12 pixels, where one pixel is a large
share. Studs are the exception and carry no
state: 177 of 3,656 on empty cells miss every pixel centre at 256; at 512 none does. A radius of 0.10 instead of 0.07
would leave 3 at 256, but it changes the spec's picture and is not needed.

The test leaves `mould` and `console` out: both end at y 0.20, below every other shape seen from above.

## D8 — Closed parts and gaps

Every shape is a closed solid and shapes of one part do not touch, so a part stays closed when merged. One exception is
meant: a rod of the solved frame ends inside its corner balls. Its axis stops 0.05 short of the ball's middle. If it
ran to the middle, the two rods of a corner would share two vertices there (12 in the frame), because both would have a
ring about the same point. At 0.05 their ends stay 0.0266 apart. The least gap,
0.0362 P between pips and tiles, is between two parts. All gaps: data-model.md. The model checked all 26,520 legal
moulds for walls and layout.

## D9 — Test cost

The sweeps have 10,842 distinct meshes with 6.87 million vertices. Closure is checked once per distinct mesh, scenes run
as concurrent jobs per level, and the suites share one sweep per process. Aurora Geode's comparable suite took 85 … 89 s
(`R03-G23-04.host-scene`); 90 … 110 s are expected here. The visibility test rasters 214 pictures at 256 × 256. No test
asserts a time.

Measured on the draft, 2026-12-27, on a loaded Mac: the short sweep takes 65 … 90 s and 234 … 381 CPU seconds, the full
sweep 108 … 127 s and 290 … 324. The first version took 154 s and about 1,000. About half of the rest is the search for
equal positions in the shared mesh validation.

## D10 — Pins

Five scene digests, "RECORD" until two debug runs agree. Records and counts digests are asserted from the model at once.
Sines and cosines inside the shared builders may differ in the last bit under the optimiser, so mesh digests are
compared in debug only.

## D11 — CI

Group a's mirror took 397 s on a loaded machine on 2026-12-27; group h took 131 s (R03-G23-04) and 170 s (R03-G23-05)
with Aurora Geode alone. Moving the game keeps both under 432 s by estimate (h: 311 … 331 s); `ci-mirror-h` and
`ci-mirror-a` decide before the push.

## D12 — Not a duplicate

No scene of this game exists. The builders, cache, budget, planner, framing, coverage and part drawing are called, not
copied. Geode Locksmith shares the lattice only. The spire has one caller and stays in the game.

## Risks carried on

- Codes for arms (R03-G24-05), seed star at phone size (R03-G24-05), dial distances under bars (R03-G24-07).
- Four look tests still hold their own raster. A later gate may let them forward by widening `visitInside`.
