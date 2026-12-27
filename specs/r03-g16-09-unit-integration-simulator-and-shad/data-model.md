# Data model: R03-G16-09

Date: 2026-12-27. "Model" marks a figure computed by a read-only Python script from the committed catalog; it is a
prediction until a test reproduces it. "Read" marks a figure taken from the source.

## 1. Regression failure (shared)

`RegressionFailure(level, part)`; text "level `<level>` `<part>`"; sorted by level, then part. Item: cv-001 … cv-100 or
`catalog`. Parts: `witness`, `budget`, `fewest`, `moves`, `unique`, `target`, `digest`.

## 2. The committed catalog (model)

| Figure | Value |
|---|---|
| Levels, failures | 100, 0 |
| Witness turns | 751 |
| Stored solver work, largest | 2,260; 37 |
| Budget minus moves | 4 on 40 levels, 3 on 40, 2 on 20 |
| Gates half a ring from the target | 42 in 36 levels; first is cv-038 gate 2; all stored turns there are +1 |

These agree with the spec.

**Reproduced at analyze, 2026-12-27**, in a scratch build of Core and Scene at e16220b3d with a draft of the checker:
0 failures, 751 turns, the parts of all ten rows of section 3 with their controls, both save refusals, and the settings,
moves and outcomes of steps 3 to 8 of section 7. That is no evidence for the gate; rows 8 and 16 give it.

## 3. The alterations

Each is an in-memory copy made with the public initializers: `VaultCurriculumEntry.init`, `ColorVaultsLevel.init` (its
checks run) and `ColorVaultsCurriculum.init(id:seed:entries:rejections:)`. The copy holds the altered entry and its
untouched neighbour (`RegressionExpect.pair`, `VC/VisualCoreTestSupport/RegressionKeys.swift:37`), and is checked
against its own digest. The expected list is exact: these parts, this level, nothing for the neighbour.

| # | Kind | Entry | Change | Expected parts (model) |
|---|---|---|---|---|
| 1 | dropped turn | cv-001 | `turns` without its last (3 → 2); `moveCount` stays 3 | `moves`, `witness` |
| 2 | reversed half-ring route | cv-061 | each of the six `g1 +1` → `g1 −1` | `moves` |
| 3 | budget below the moves | cv-037 | `level.budget` 9 → 4; 5 turns | `budget`, `witness` |
| 4 | changed move count | cv-001 | `moveCount` 3 → 4 | `fewest`, `witness` |
| 5 | second solving setting | cv-029 | `level.targets[2]` 1 → −1 (no target) | `fewest`, `moves`, `target`, `unique` |
| 6 | changed target | cv-001 | `target` [0, 3] → [0, 4] | `target`, `witness` |
| 7 | changed catalog digest | pair of cv-001 | one hex digit of the expected digest flipped | `catalog digest` |
| 8 | flipped byte in a save | `solved` | bit 0 of the byte after the first quote | refusal `r03-g16.save.damaged` |
| 9 | altered kept solution | `solved`, cv-021 | the last turn reversed | refusal `r03-g16.save.badSolution` |
| 10 | changed contrast (extra) | cv-001 | `contrast` → nil | `target` |

Facts behind the rows (model):

- Row 2. cv-061 gate 1 goes from step 4 to 10; the turns are `g1` × 6 and `g4` × 5; 11 moves, budget 14; gates 2 and 3
  are pinned. The reversed route ends at the same setting with the same count, so nothing but the route differs. The
  same holds for gate 1 of cv-081 and of cv-100. Control: only one of the six turns reversed gives `moves`, `witness`.
- Row 3. cv-037 has parents −1, 0, 1, gate 1 pinned, five turns `g2 −1`, step 9 → 4. The play refuses the fifth turn.
  Control: budget 5 gives no failure.
- Row 5. cv-029 is the first level in catalog order for which removing one target gives a second solving setting. The
  solver then counts 9 settings and takes [0, 10, 9, 8]; stored is [0, 10, 1, 8]. The stored witness still solves, so
  `witness` is not named. `unique` never stands alone: no removal or darkening of one target and no narrowing of one
  filter by one step or to clear glass gives only `unique` in any of the 100 levels.
- Row 6. The stored target [0, 4] is one step past the solving one.
- Row 7. Changing only `turns` would not do: the digest covers the level, the move count and the target line
  (`ColorVaultsCurriculum.digestLine`, `CV/Core/ColorVaultsCurriculum.swift:502`), not the route. The shared
  `RegressionExpect.digestAlterationProblems` (`RegressionKeys.swift:62`) flips the expected digest.

Rows 8 and 9 use `PuzzleSaveAlteration.flippedByteProblems(…, insideFirstKey: true)` and `keptProblems` with
`alteringLast` (`VC/VisualCoreTestSupport/PuzzleSaveAlteration.swift:46, 93, 69`). The save suite already flips the
first byte, the first quote and the last byte of 14 states, and every bit of two states; the byte after the first
quote of `solved` is not among them. The shared body always flips the other three as well; that repeat is accepted. New
in row 8: `ColorVaultsExperienceCore.restore` of the damaged save throws a refusal with the code `r03-g16.save.damaged`.
`restore` is a static function that returns a new core, so "the running core is unchanged" could not fail and is not
tested (amended at analyze, A5). `solved` is level run 1 … 20, then cv-021 by its witness
(`CV/SceneTests/Fixtures/save-fixtures.json`), so it keeps 21 solutions, cv-021 last.

## 4. Golden frames

| Key | Level | Setting | Tier | Beat | Edge px |
|---|---|---|---|---|---|
| `cv-001-t0`, `-t1`, `-t2`, `-t3` | cv-001 | target | 0, 1, 2, 3 | 0 | 256 |
| `cv-021-t0`, `-t1`, `-t2`, `-t3` | cv-021 | target | 0, 1, 2, 3 | 0 | 256 |
| `cv-041-t0`, `-t1`, `-t2`, `-t3` | cv-041 | target | 0, 1, 2, 3 | 0 | 256 |
| `cv-061-t0`, `-t1`, `-t2`, `-t3` | cv-061 | target | 0, 1, 2, 3 | 0 | 256 |
| `cv-081-t0`, `-t1`, `-t2`, `-t3` | cv-081 | target | 0, 1, 2, 3 | 0 | 256 |
| `hero` | cv-100 | target | 0 | 0 | 256 |
| `start` | cv-081 | start | 0 | 0 | 1,024 |

What the frames show (model): the solved cv-081 has four dark chambers (2, 3, 5, 8) and the solved cv-100 one
(chamber 3), so dark floors and closed pointers stand in solved frames too. At 256 px such a pointer may cover about a
pixel or less (estimate; the one of `start` covers 1 px at 512), so the class grids guard its colour. A warning and dim
beacons occur in `start` only.

Palettes (read): amber cv-021, prism cv-041, glacier cv-061, cv-081 and cv-100, ember cv-001. At its start cv-081 is
judged `unmatched:4,6,7:3:` (model): chambers 4, 6 and 7 miss their targets, chamber 3 leaks light and chamber 6 is
dark. So the picture holds a warning, dim beacons, a dark floor and one closed pointer (about 4 px).

Fixture `ExperienceTests/Fixtures/golden-frames.json`, written by `GoldenManifest.text`:

```json
{"frames": {"<key>": "<64 hex, SHA-256 of the RGBA bytes>"}, "schema": 1}
```

Exactly 22 keys, sorted, LF. The first commit holds an empty `frames` object; the suites then fail by key until the
write run. Stills: `docs/apps/color-vaults/stills-golden/ios27/golden-<key>.png` and `SHA256SUMS`.

## 5. Shader text pins

One dictionary `static let pins: [String: String] = [ … ]` with one entry `"<name>": "<64 hex>",` on each line. This is
the form that `parse_shader_pins` reads (`scripts/check_package_manifest.py:256`; entry pattern `:220`). The tool
refuses `RECORD`, a missing, an additional and a repeated name.

| Order | Pin name | Class |
|---|---|---|
| 1 | `vertex` | part vertex stage |
| 2 | `backdrop-vertex` | backdrop vertex stage |
| 3 | `color-vaults-vault.frag` | 0 |
| 4 | `color-vaults-gate.frag` | 1 |
| 5 | `color-vaults-lights.frag` | 2 |
| 6 | `color-vaults-targets.frag` | 3 |
| 7 | `color-vaults-clashes.frag` | 4 |
| 8 | `color-vaults-backdrop.frag` | 5 |
| 9 | `color-vaults-vault-highlight.frag` | 6 |
| 10 | `color-vaults-gate-highlight.frag` | 7 |
| 11 | `color-vaults-targets-highlight.frag` | 8 |
| 12 | `color-vaults-vault-clue.frag` | 9 |
| 13 | `color-vaults-targets-clue.frag` | 10 |
| 14 | `color-vaults-vault-clue-highlight.frag` | 11 |
| 15 | `color-vaults-targets-clue-highlight.frag` | 12 |

Each text is expanded by the throwing `ColorVaultsShaders.expanded(_:named:)`, equals the text the drawing compiles, and
holds neither `#include` nor `#error`; otherwise its pin name is reported and nothing is written for it.

All 15 values start as `RECORD`. The row for the tool's `EXPERIENCES` table belongs to R03-G16-10.

## 6. Parity pairs

44 pairs = 11 classes × 4 tiers, 64 × 64 cells each, bound 2/255. The 11 pairs of tier 0 are in the existing 13 surface
grids: floorLit has two (solved and unsolved) and tube two (two beats). With the 33 new grids that makes 46 grids for
44 pairs. `ParityGrid.pairs` returns a set, and `tierCases` skips a representative without a base case. So the test
counts the new grids (33), their pairs (33, none at tier 0) and all names (each once), and compares the set of all pairs
with the 44. The 33 new grids copy one existing case each:

| Class | Base case | New grids |
|---|---|---|
| floorLit | `floorLit-unsolved` | `floorLit-tier1` … `-tier3` |
| floorDark | `floorDark` | `floorDark-tier1` … `-tier3` |
| tileOpen | `tileOpen` | `tileOpen-tier1` … `-tier3` |
| tileFilter | `tileFilter` | `tileFilter-tier1` … `-tier3` |
| pointerPass | `pointerPass` | `pointerPass-tier1` … `-tier3` |
| pointerClosed | `pointerClosed` | `pointerClosed-tier1` … `-tier3` |
| tube | `tube-b120` | `tube-tier1` … `-tier3` |
| beaconHeld | `beaconHeld` | `beaconHeld-tier1` … `-tier3` |
| beaconDim | `beaconDim` | `beaconDim-tier1` … `-tier3` |
| starHeld | `starHeld` | `starHeld-tier1` … `-tier3` |
| warn | `warn` | `warn-tier1` … `-tier3` |

The tube is taken at beat 120 because the pulse amplitude is one of the values that differ by tier; at beat 0 the pulse
could hide a wrong one. Of the 11 classes only `tube`, `floorLit` and `tileOpen` give other bytes at tiers 1, 2 and 3
(largest differences 146, 11 and 11 between tiers 1 and 2, and 141, 41 and 65 between tiers 2 and 3; scratch run at
analyze); tiers 0 and 1 give equal bytes in every class. The test expects these differences between the expected
tables, because a tier that is ignored would leave shader and twin equal (A1). The states stay those of the tier-0
snapshot: a tier changes the look, not the hues.

## 7. Session transcript

Level cv-001: source hue 3, target hue 6, gate 1 with a filter of hues 11, 0 and 1, start step 0, budget 7, witness
three `g1 +1` (model, read). View 390 × 844 points; panel 390 × 240; frame 128 × 128; tier 0; beat 0; seed 0; digest
domain `r03-g16.color-vaults`.

That domain is the experience id with which the digest builder starts, as in the engine. The core then writes its own
domain `r03-g16.color-vaults.v2` as the first field. Both are fixed; the session gives only the first.

The host sends no guide record (`guide.card`, `guide.step`): those belong to R03-G16-10. cv-001 has no idea card; the
card levels start at cv-021.

| # | Name | Input | Before (step, moves, outcome) | After | Save and undo | Panel |
|---|---|---|---|---|---|---|
| 1 | `fresh` | none | – | 0, 0, open | nothing kept; nothing to undo | empty |
| 2 | `tutorial` | panel presented | 0, 0, open | the same | unchanged | step `turn`, announced |
| 3 | `stale` | `.turn(gate: "g1", direction: 1, tick: −1)`, then `level.open [2]` | 0, 0, open | the same | digest and save unchanged after each | the locked text, announced; the stale turn adds no text, cue `none` |
| 4 | `drag` | sweep of gate 1 by −1: down, 6 moves, up, first event at 10 s | 0, 0, open | 11, 1, open | one undo step | step `check` |
| 5 | `voiceover` | `accessibilityIncrement` of element 201 | 11, 1, open | 0, 2, open | two undo steps | step `check` |
| 6 | `check` | `.check` (Space) | 0, 2, open | 0, 2, failed: chamber 1 astray, wall 0-1 clashes | undo steps unchanged | failure sentence, announced |
| 7 | `undo` | `.undo` (⌘Z) | 0, 2, failed | 11, 1, open | one undo step, one redo step | the sentence is gone |
| 8 | `solve` | `.restart`; `.nextGate` until gate 1; `.turn(direction: 1)` × 3; `.check` | 11, 1, open | 3, 3, solved | cv-001 kept with 4 actions; level 2 open | solved text as shown |
| 9 | `save` | `snapshotPayload` | 3, 3, solved | the same | payload equals the canonical save | the same |
| 10 | `restore` | `restore(payload:seed:)`, new host | – | 3, 3, solved | digest equals step 9 | as shown |
| 11 | `watch-start` | `watch.start [1]` through the shared script | 3, 3, solved | watching, position 0 of 4 | play unchanged | "Step 0 of 4" |
| 12 | `watch-end` | `watch.step` until the end | watching | position 4 of 4 at step 3 | play unchanged | "Step 4 of 4" is checked before `watch.stop`; the entry is taken after it and holds the solved sentence |

Checked in the source:

- A drag of −1 from step 0 reaches step 11: the ring has 12 steps and no stop. During the sweep the pending turn is
  `VaultPendingTurn(gate: 1, count: -1)` and the preview shows step 11.
- The failed check names chamber 1. The panel (`VaultGuideFeedback.sentence(for:)`,
  `CV/Core/ColorVaultsFeedback.swift:91`) says: "Chamber 1 shows hue 3 (triangle, one mark), wants hue 6 (square, one
  mark). The outer vault and chamber 1 also clash." The input model says the first half in other words and does not
  mention the clash (`CV/Scene/ColorVaultsInputMap.swift:277`). It speaks only through
  `ColorVaultsInteraction.accepted`, which neither the view nor the host calls. So the transcript holds the panel's
  sentence only.
- A check adds no undo step, so undo goes back over the VoiceOver turn: step 11, one move, outcome open.
- Hue 2 at step 11 and hue 3 at step 0 are seen in the gate's accessibility value.

Fixture `ExperienceTests/Fixtures/session-transcript.json`:

```json
{"checkpoints": [{"accessibility": "status: …", "core": "<64 hex>", "frame": "<64 hex>", "name": "fresh"}], "schema": 1}
```

12 entries in this order; the first commit holds an empty list. `accessibility` is
`SceneAccessibilitySummary.text(status:elements:)`.

## 8. Memory cycle

Cycles 1 … 12 at tiers 0, 1, 2, 3, 0, … (three cycles per tier); two drawings (lit, geometry); 3 frames, the warning, 1
frame, close; 128 × 128. After each warning and each close: 0 GPU parts and no leaked object. Printed:
`PROBE memory cycle=<n> footprint=<bytes>`. Bound 16 × 1,048,576 bytes from cycle 1, only with
`COLOR_VAULTS_MEMORY_ISOLATED=1`. Tier 0 opens the first cycle, so the richest look sets the reference.

## 9. Regression command

| Field | Value |
|---|---|
| host | `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults` |
| sim27, sim26 | golden suite alone with stills, then Core, Scene and the eight named experience suites |
| memory | `ColorVaultsExperienceTests/ColorVaultsMemoryTests` (1 test), `TEST_RUNNER_COLOR_VAULTS_MEMORY_ISOLATED=1`, sim-27.2 |
| stills | `compare_stills.py --dir docs/apps/color-vaults/stills-golden` (needs both runtimes; when selected before X-R03-G16 it says NOT RUN and the exit code is 1) |
| not selected | a part left out by `--only` or `--skip-simulator` has no line in the summary |
| limit | 540 s per simulator run |
