# Research: R03-G16-09

Date: 2026-12-27. Read at commit 37037af35. "Model" is a read-only Python script over the committed catalog; its figures
are predictions until a test reproduces them. `VC` = `Packages/VisualCore/Sources`, `CV` =
`Packages/ExperiencesRound03/ColorVaults`, `PW` = `Packages/ExperiencesRound03/PolarWaveglass`.

## D1. The checker follows Polar Waveglass, without a copied helper

- **Decision**: one enum `ColorVaultsRegression` on the shared `RegressionCheck`, shaped as `PolarRegression`
  (`PW/Core/PolarWaveglassRegression.swift`).
- **Why**: the shared pieces hold the order, the uniqueness and the replay. What is left is the reading of this game's
  entry.
- **Difference**: Polar Waveglass builds a `storedWitness`; Color Vaults has `ColorVaultsCurriculum.witness(_:)`
  (`CV/Core/ColorVaultsCurriculum.swift:518`), so no second one is written.
- **Rejected**: calling `ColorVaultsReplay.verify`, which answers yes or no and names no part.

## D2. A contrast difference is named `target`

- **Decision**: a stored contrast other than the solver's fails the part `target`; a tenth alteration proves it.
- **Why**: FR-001 demands that the contrast is reproduced; FR-002 fixes seven parts and has none for it. The contrast is
  computed from the level and the target, so it says something about the target.
- **Rejected**: an eighth part `contrast`, which breaks FR-002; leaving it out, which breaks FR-001.
- **Effect on the first nine alterations** (model): only the second-setting row has a contrast difference, and that row
  names `target` anyway.

## D3. The ten alterations are chosen from the model

- The exact table is in [data-model.md](data-model.md) section 3.
- **The second setting** needs a search, because the spec names no level. The first removal of one target, in catalog
  order, that admits a second setting is cv-029, chamber 2. It gives four parts. The test pins the level and the parts
  and does not search.
- **`unique` alone does not exist** among one-target removals, one-target darkenings and one-filter narrowings (model,
  all 100 levels). With more settings the solver finds a shorter one, or takes another first. Moving or widening a
  filter and edits of two fields were not searched.
- **The digest row** flips the expected digest with the shared body. Changing a route leaves the digest equal, so a
  route edit cannot serve there.
- **Rejected**: altering the resource file; a search at test time, which is slower and hides a change of the answer.

## D4. The 22nd frame stands beside the shared set

- `GoldenFrameSet.problems` (`VC/VisualCoreExperience/GoldenFrameSet.swift:86`) requires one size and the hero last.
  With `start` appended it would report "count 22, expected 21", "frame 21 start: extra" and "hero: not last".
- **Decision**: `solvedFrames` (21) go through the shared check; `startFrame` and the joined order are plain
  expectations. The manifest calls take any list of keys, so they get all 22.
- **Rejected**: a new parameter on the shared check for one frame of one game.

## D5. New iOS suites use Swift Testing and avoid the XCTest helpers

- Five of the seven existing iOS suites of the game are XCTest (Guide, HighlightParity, Input, LitStill, LookParity);
  Still and PersistenceStill use Swift Testing. The shared session script records through closures and fits both.
- **Finding**: `ColorVaultsLitStillTests.finish` (line 259) and `.coded` (line 217) assert with `XCTAssert…`. Called
  from a Swift Testing test, a failed XCTest assertion is not recorded as a failure of that test. Leaks would pass
  unseen.
- **Decision**: golden, session and memory suites are Swift Testing as in Polar Waveglass, and use `#expect` with
  `destroyCountingLeaks()`. The parity suite stays XCTest, because it is edited in place.
- **Early proof**: the first run of the session suite is made with one deliberate wrong expectation in the leak line, in
  the export only; it must fail.

## D6. Four tiers in the memory cycles without a shared change

- `PuzzleMemoryCycles.run` passes its constant tier 0 to `prepare` and never reads the tier back. The suite's closure
  picks `(cycle − 1) % 4`.
- **Rejected**: a `tiers` parameter in VisualCoreRendering: a shared change for one line.

## D7. The picture after a memory warning

- US5 scenario 2 asks for the same picture. `RenderMemoryCycle.run` checks that parts exist again, not the pixels.
- **Found at checklist**: `ColorVaultsLitStillTests.testLifecycleRedrawsTheFirstFrame`
  (`CV/ExperienceTests/ColorVaultsLitStillTests.swift:960`) posts the memory warning, sees 0 parts and compares the
  next frame of cv-001 with the first one byte for byte. The rule is tested already.
- **Decision**: no new test. Row `suites-27` runs the existing one; it is the evidence for the scenario.
- **Rejected**: a second test on cv-081. The release path does not depend on the level, and the spec forbids repeats.

## D8. Copy check for O3: both bodies are lifted

Literal comparison of the bodies, whitespace at line starts removed, SHA-1 of the text:

| Game | `staleProblems` in the session test | `prepare(cycle:tier:)` in the memory test |
|---|---|---|
| Gradient Locksmith | 7 lines, equal to the three below after the game name is replaced | 5 lines, equal after the name is replaced |
| Bessel Fountain | equal | equal |
| Phase Prism | equal | equal |
| Polar Waveglass | equal | equal |
| Color Alchemy Spires | 6 lines, the cue is a parameter; otherwise the same checks | equal |
| Harmonic Archipelago | the same checks inline | equal; the level id is a literal |
| Ripple Clockwork, Prism Symphony | the same checks inline | first four lines equal, then scenes are compiled |
| Harmonic Helix | none | first four lines equal, then scenes are compiled |

- Color Vaults needs both, so it would be the ninth copy of the first and the seventh whole copy of the second.
- **Decision**: lift both, as O3 allows ("at most these two"). Signatures: contracts/regression.md section 7. The cue
  is a parameter, so all eight copies can adopt it.
- **Callers now**: Color Vaults and Polar Waveglass. The other games keep their bodies; adoption is a later clean-up and
  is not claimed here.
- **Not lifted**: `reportRefusal(of:)` of the session hosts, which nine games repeat. It names the game's play type and
  interaction, and O3 limits the lift to two bodies.
- **Cost**: two declarations and one extension member with `///`, host tests, the API baseline, the documented-API
  check, one README row, Polar Waveglass's two iOS suites and its package manifest, and the reference regression in
  two chunks (last times: 25 to 107 s and 32 to 105 s).

## D9. This gate makes its own VisualCore change

Other gates change VisualCore too: R03-G17-06, R03-G18-06 and R03-G24-04. The lead ruled on 2026-12-27:

- Each gate makes its own commit with its own lines in `docs/api/visualcore-public-api.txt` and runs its own reference
  regression. Two gates never have a VisualCore change open at the same time.
- The regression's second chunk runs from `<clone>`, a clone outside the documents folder, because a simulator test
  process stalls when it opens files below that folder.
- The two lifts here touch only VisualCoreTestSupport, which no app target links. The procedure is the full one all the
  same; rule 13 knows no exception.
- *Rejected*: one shared window with one reference run for several gates. It ties gates together that can finish alone.
- **Corrected at tasks, 2026-12-27** (K1, K2): the window opens with the lift commit and closes when the adoption passed
  on iOS 27.2 (`sim-build-27-lift`, `pw-27`) and both chunks of the reference regression ended with exit 0. This is
  before the first iOS suite of Color Vaults is installed. *Rejected*: the regression after the whole simulator pass,
  which would hold up every other gate with a VisualCore change.
- **Corrected at tasks, 2026-12-27** (K4): other gates change VisualCore and VisualCoreRendering while this gate runs
  (R04-F05 among them). So the row `vc-lift-only` lists the files of this gate's own commits in both packages, and
  `game-unchanged` no longer names VisualCoreRendering.

## D10. R03-G17-06 edits Color Vaults too

Its plan adopts lifts in `ColorVaultsPicking.swift` and `ColorVaultsInputMap.swift`, and since its lift L5 a command
ends a sweep in Color Vaults too. The transcript depends on picking and input. So `<base>` is taken, and the write run
made, after that adoption is committed; the transcript then pins the adopted code.

- The adoption adds one host test, so 372 are expected at `<base>` and 391 at the end. The count 371 is that of today:
  row 2 notes the count at `<base>`, and row 11 expects 19 tests and 2 suites more.
- **Corrected at tasks, 2026-12-27** (K5): `<base>` also follows the repair commit of R03-G17-06 (T-R03G1706-020). It
  edits Polar Waveglass's input map, one of its suites and its package manifest. Taken before it, `pw-manifest-write`
  would mix the changes of two gates. The adoption is T-R03G1706-009, its commit -010, its reference regression -011.
- **Amended at analyze, 2026-12-27** (A8): the four tasks are ticked and their commits are in HEAD, so this wait is
  over; the ledger record of R03-G17-06 is not needed. `<base>` and the host part do not need the VisualCore window
  either. Only T-007 does. On this day R03-G24-04 has its own window W1 open, with uncommitted edits in the
  tree; it comes first.
- After the check run another gate may still change shared code. Row `since-export` shows a changed file; then the
  simulator rows run again from a new export.

## D11. The write run and the check run need different trees

- Since 2026-12-26 a simulator test process stalls when it opens files below the documents folder. All simulator runs
  use an export made with `git archive` outside it.
- The write run changes the export's sources through `#filePath`; the lead copies two JSON files, 22 PNG files and 15
  pin values back.
- **Trap**: a fresh export already holds the committed stills. If the check run does not draw them again,
  `golden-copy-equal-27` compares a file with its own copy. So the still folder of the export is removed first and
  `TEST_RUNNER_VC_WRITE_STILLS` is set for `golden-27`. That switch writes PNG files only; it never writes a pin.
- **Second trap**: five older suites read the same switch. It is unset again before any other row.

## D12. The pin source must be able to fail

- `ColorVaultsShaders.programSource(classIndex:)` returns the drawing's table. When an include does not expand, the
  table holds the raw text; for an unknown class the lookup gives an `#error` text. Neither throws. A write run would
  pin such a text.
- **Decision**: each fragment goes once more through `ColorVaultsShaders.expanded(_:named:)`, which throws on an unknown
  include and changes nothing in an expanded text. The result must equal the text the drawing compiles and must hold
  neither `#include` nor `#error`. Polar Waveglass expands with the throwing function as well.
- **Rejected**: trusting the table, because the drawing's fallback would be seen only by the frames, not by the pins.

## D13. Times

| Run | Last measured | Expected here |
|---|---|---|
| Color Vaults host suites with build | 103.7 s | 110 to 135 s |
| 33 parity grids | – | 2 to 3 s (30 grids run in a few seconds today) |
| sim build | 76.5 and 98.1 s; 154.3 s after shared changes | 80 to 200 s |
| golden, session, memory of Polar Waveglass | 42.6, 32.2 and 30.9 s | the same order |
| all suites of Polar Waveglass, one runtime | 288.2 s | 150 to 300 s |

"Expected" is an estimate, not a measurement.

## Results of the write run, 2026-12-27

- **Leak line.** With one wrong expected value in the export only, the session suite fails at that very line; the file
  was put back and equals the commit.
- **Transcript.** 12 checkpoints in the planned order; statuses, hues, steps and undo as in data-model §7. `watch-end`
  is taken after the shared script stopped the watch, so it holds the solved sentence, not "Step 4 of 4".
- **Pictures, all 22 looked at.** The hue pools are told apart; the hero shows nested rooms, tubes and lit targets; tier
  3 has the same hues without the soft pools; no frame is empty, cut off or grey. `start` shows one black, unlit
  chamber and dull beacons. Its red warning is a star of about 9 pixels over the farthest chamber in a picture of 1,024:
  right, but easily missed. The panel's sentence carries the warning; a larger mark is handed to R03-G16-10.
- **Size.** 1.1 MB for 22 files.
