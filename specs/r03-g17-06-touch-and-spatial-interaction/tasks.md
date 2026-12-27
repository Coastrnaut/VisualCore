# Tasks: R03-G17-06 — Photon Orchard: Touch and spatial interaction

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the ten contradictions found while drafting (K1 … K10) are settled in the
documents; T-003, T-012, T-016, T-019 and §Run-check rows follow them.

**Corrected at analyze, 2026-12-27**: 15 findings (A1 … A15). Harmonic Helix joins the repair as T-067, so eight
recorded games are repaired and the file holds 67 tasks. Between T-013 and T-020 every range includes T-067.

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [contracts/shared.md](contracts/shared.md) (lifts L1 … L5),
[quickstart.md](quickstart.md), [checklists/interaction.md](checklists/interaction.md) (40 of 40; F1 … F20 are in the
documents and bind here)

**Format**: `- [ ] T-R03G1706-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Proves and Depends on.
`[P]` runs beside the other owners' open tasks, because it writes other files. `[USn]` names the user story of spec.md.
The owner is the lead or one agent A … H. `T-0NN`, `FR-0NN` and `SC-0NN` are short for `T-R03G1706-0NN`,
`FR-R03G1706-0NN` and `SC-R03G1706-0NN`.

**[PACER]** marks a task that waits for `DrawnStatePacer` of R03-G18-06 in HEAD. Only T-049, T-050, T-054, T-058 and
T-066 carry it. Their drafts can be written before, against contract L1. Every task without the mark waits for nothing
of that gate.

**No device and no owner tasks.** Touch latency, sweep feel, finger reach, VoiceOver and hardware keyboards on D1 → D2 →
D3 belong to the device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No
argv here names a physical destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G17-06 --name <name> --timeout 540 --
  <argv>`; the three script-test runs take `--timeout 900`. A task names its rows; the exact argvs stand once, in
  §Run-check rows.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. Quotes are for the
    shell. A new name for every run: a rerun takes the next free `-rN`, a pin rerun `interaction-host-4` and up. A rerun
    of a simulator row also changes its `--result-name`.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell of `sim-27` alone, never in an argv.
- **Exit 0 is not enough.** A filter or an `--only-testing` name that matches nothing also exits 0, so every tick quotes
  the test counts of the log. A smaller number than the one named here fails the row; a test that is added or dropped
  changes the number here first.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The two rows that must fail (`cv-undo-red`, `repair-red`) are ticked after their failure was read. A tick names the
  date, the checks and every count. An agent's report is never evidence. `scripts/tick_task.py` commits the whole tree,
  so ticks go into the commit of their step by hand.
- **Time:** no task and no test asserts wall-clock time. Times are read from the records and written down.
- **`<base>`** is `a530b478a`, the commit at which the plan read the sources.
- **`<export>`** is a `git archive HEAD` export, **`<clone>`** an APFS clone of the working tree (`cp -c -R`, with the
  submodule and its build products). Both lie outside the Documents folder and are written as relative paths; the real
  path stands only in the attested argv. No folder of another gate is removed.
- **`<scratch>`** is a folder outside the repository for drafts and briefs.
- **Paths:** `PO` is `Packages/ExperiencesRound03/PhotonOrchard`, `CV` is `Packages/ExperiencesRound03/ColorVaults`,
  `R3` is `Packages/ExperiencesRound03`, `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCT` is
  `Packages/VisualCore/Tests/VisualCoreScenesTests`.
- **Order:** tests are drafted before or together with the code they prove, from the contracts, never from the code. A
  Swift target compiles only as a whole, so the host drafts of US1 … US5 are installed together (T-051) and the iOS
  drafts together (T-053); each story's tests are named in its phase and read there.
- **Install windows:** before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing
  and `git status --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the tree.
- **Commits:** by the lead, explicit paths, no trailers. Every push follows a pre-push scan whose result was read. No
  commit holds a pin literal "RECORD". Two commits are not pushed at once: T-010's waits for the reference regression
  (T-011) and T-053's for the first simulator build (T-055), because a broken shared or iOS commit must not reach
  `main`. A push takes every earlier commit along, so nothing is pushed in between, by any gate.
- **Script tests run alone:** no build, run-check, tick, ledger write or agent write of any gate runs beside them.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch` round
  typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams inside their `#if`; the game's GLSL defines only
  `po_` functions.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `R3/Package.swift`; `PO/SceneTests/PhotonOrchardInputPlanProbe.swift` (temporary); `CV/Scene/ColorVaultsPicking.swift`, `CV/Scene/ColorVaultsInputMap.swift`, `CV/SceneTests/ColorVaultsInteractionTests.swift`; `PO/Scene/OrchardShading.swift`; `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`; the eight `docs/apps/<game>/package-manifest.json`; `docs/apps/photon-orchard/stills-input/ios27/`; `README.md`, `docs/automatedtesting.md`; `.github/workflows/ci.yml` only by plan §CI groups; the pin; this spec directory | T-001 … T-004, T-008 … T-012, T-020, T-035, T-051, T-052, T-053, T-054, T-055 … T-066 |
| Agent A | `VCS/Pickable+Slices.swift`, `VCS/Mesh+MergedOrFirst.swift`, `VCS/TwistInputSettings.swift`, `VCS/TwistControlSession.swift` and `VCT/PickableSlicesTests.swift`, `VCT/MeshMergedOrFirstTests.swift`, `VCT/TwistInputSettingsTests.swift`, `VCT/TwistControlSessionTests.swift` | T-005 … T-007 |
| Agent B | `PO/Scene/PhotonOrchardPicking.swift`, `PO/Scene/PhotonOrchardInteraction.swift` | T-023, T-025, T-028, T-033, T-047 |
| Agent C | `PO/Scene/PhotonOrchardInputMap.swift` | T-022, T-032, T-042, T-048 |
| Agent D | `PO/SceneTests/PhotonOrchardInteractionTests.swift`, `PO/SceneTests/Fixtures/interaction-transcripts.json`, `PO/SceneTests/PhotonOrchardPacingTests.swift` | T-021, T-024, T-026, T-027, T-029, T-030, T-031, T-041, T-046, T-049 |
| Agent E | `PO/SceneTests/PhotonOrchardHighlightTwinTests.swift` | T-034 |
| Agent F | `PO/Experience/PhotonOrchardShaders.swift`, `PO/Experience/PhotonOrchardLitDrawing.swift`, `PO/Experience/PhotonOrchardGeometryDrawing.swift` | T-036, T-037 |
| Agent G | `PO/Experience/PhotonOrchardInputView.swift` | T-043 |
| Agent H | for each of eight recorded games its input map and its interaction suite (T-013 … T-019, T-067 name them); `PO/ExperienceTests/PhotonOrchardInputTests.swift`, `PO/ExperienceTests/PhotonOrchardHighlightParityTests.swift`, `PO/ExperienceTests/PhotonOrchardPacingFlashTests.swift` | T-013 … T-019, T-067, T-038, T-039, T-040, T-044, T-045, T-050 |

- Agents write in scratch copies, hand each file over separately and never build, run tests, tick, commit or push. After
  the install a file is the lead's.
- **Other gates.** R03-G16-09 writes Color Vaults files and R03-G18-06 has its own VisualCore commit: two gates never
  have a VisualCore change open at the same time, and `<base>` is compared again (`baseline-2`) before T-008 installs.

### RECORD rule

- `pinnedInteractionDigest` in `PhotonOrchardInteractionTests` is "RECORD" until `interaction-host-1` and `-2`, two
  exit-0 runs on one tree, print the same `PROBE po-interaction-digest <hex>`. The lead writes the hex; `-3` asserts it.
- The digest combines `PhotonOrchardReplay.digest` of all 38 transcripts in file order. No mesh digest enters it.
- A later change of a transcript, the controller or the rules' use resets the literal and repeats the three runs and
  `sim-27`. No other pin of the repository is written in this gate; a recorded pin that moves is a fault of the edit.
- PNG digests of the nine stills are printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

`PO/SceneTests/Fixtures/interaction-transcripts.json`, "schema 1, sorted keys, no coordinates", viewport 390 × 844, step
travel 24, format of research D8 with one more step, `forge` {action}: a raw rule action that no control can produce, as
in the recorded Color Vaults file. The level facts were computed at tasks time from the stored curriculum by a separate
re-reading of the rules, which also finds all 100 targets solved and no start solved. They are the expected side of the
tests, not evidence.

| Level | P, F, E, L | Pinned | Start directions of prisms 0 … | Budget | Fruits at the start | Beams lost at the start |
|---|---|---|---|---|---|---|
| po-001 | 1, 1, 1, 0 | none | +z | 5 | dark | 0 out of the orchard |
| po-021 | 4, 1, 1, 0 | 1, 2, 3 | +y, +x, +x, −z | 7 | dark | 0 out |
| po-041 | 3, 1, 1, 0 | 2 | +z, +x, +z | 8 | dark | 0 out |
| po-061 | 4, 2, 2, 3 | 2, 3 | −z, −y, +x, +y | 8 | dark, ripe | 0 at an emitter |
| po-067 | 5, 2, 2, 1 | 0, 3, 4 | −z, −x, −y, −y, −z | 7 | dark, bruised | 1 out |
| po-081 | 4, 2, 2, 4 | 0 | +x, −z, −x, +y | 9 | dark, dark | 0 and 1 out |
| po-084 | 7, 3, 3, 1 | 0, 4, 5, 6 | +x, −y, −x, −y, +x, −y, −z | 8 | dark, dark, ripe | 0 and 1 out |

- Other judgements: po-074 after p2 +1 has no dark fruit and fruit 0 bruised; po-023 after p1 +1 loses beam 0 in a loop;
  po-042 at its target after p0 +1 loses beam 0 at a leaf. po-005 and po-006 start with equal directions.
- Levels rebuilt in the tests, because a test target cannot import another: `r03-g17-cx-twin` (`certifiedImpossible`)
  and `r03-g17-cx-loop`, from the values of `PO/CoreTests/PhotonOrchardTestFixtures.swift`. The start of
  `r03-g17-cx-loop` must lose beam 0 and nothing else; T-003 confirms it with the Swift core and names the replacement.
- **End-to-end scenario:** every transcript runs events or commands → controller → `PhotonOrchardPlay.apply` →
  fingerprint and `PhotonOrchardReplay.digest`, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- `touchHit` returns a surface hit before it looks at the reach: a ground slab in the list swallows every near miss.
- A command that only clears the pending turn is not enough: the gesture restates its count and the release still
  commits.
- The highlight of a translucent body must not leave its class, or it is blended last.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line `SHA256SUMS: ok (9 stills)` is required.
- A frame is drawn at display scale 3: a parity grid counts its own pixels, not points.
- The stills switch reaches every suite of a run, so `sim-27-lit` runs with the switch unset.

## Phase 1: Setup (lead)

- [X] T-R03G1706-001 (lead) Baselines, before any edit.
  - Files: none in the repository; `.build/r03g1706-po-api-before.txt` (not committed).
  - Work: read the ledger state of R03-G18-06 and R03-G16-09 and `git log --oneline <base>..HEAD` over the paths of row
    `baseline`. If another gate moved one of them, compare every line number of plan §Where the drawing changes and
    §Copy check with HEAD first.
  - Expected: `baseline` prints nothing, for the eight games of the repair too. `api-before`: 0 undocumented, the count
    noted (6,603 at R03-G20-05's lift). `documented-decls-before`: 0 undocumented, the count noted.
  - Check: `baseline`, `api-before`, `documented-decls-before`.
  - Proves: the starting point of FR-012 and SC-006. Depends on: none. — Verified 2026-12-27: `baseline` exit 0 with
    nothing printed, `api-before` 6,603 declarations and 0 undocumented, `documented-decls-before` 424 and 0.
- [X] T-R03G1706-002 (lead) Manifest edit with a starter fixture file.
  - Files: `R3/Package.swift`; `PO/SceneTests/Fixtures/interaction-transcripts.json` (schema 1, no transcripts; agent D
    owns it afterwards).
  - Work: `PhotonOrchardExperience` and `PhotonOrchardExperienceTests` gain `VisualCoreUI` (package
    `VisualCoreRendering`, `condition: .when(platforms: [.iOS])`), as Color Vaults' targets have it.
    `PhotonOrchardSceneTests` gains `resources: [.copy("Fixtures")]`.
  - Expected: `git diff` shows these three targets only; the package builds with its tests.
  - Check: `host-build`. Proves: plan §Package graph. Depends on: T-001. — Verified 2026-12-27: `host-build` exit 0;
    three targets changed in the manifest, starter fixture without transcripts.
- [X] T-R03G1706-003 (lead) The planning probe of research D0; never committed.
  - Files: `PO/SceneTests/PhotonOrchardInputPlanProbe.swift` (temporary); `research.md` D0, and `spec.md` where a
    "(model)" figure is contradicted.
  - Work: print the eight items of D0, from the real meshes and the Swift core. Item 7 (prism 0 of po-001 after an orbit
    by π) serves the opposite transcript; item 8 judges the start of `r03-g17-cx-loop`, rebuilt in the probe.
  - Expected: every least extent is at least 8 points; each of the six fixture prisms has a point of both kinds; at most
    34 pickables without the ground; every foliage part divides by its leaf count and leaf cell l picks leaf l; the
    index bytes stay under 1 MB. Then the figures go into D0 with the date and the file is deleted. "If a real-mesh
    figure contradicts the spec's "(model)" figure, the probe wins and the spec is corrected."
  - Expected of `r03-g17-cx-loop`: its start reads `unripe:::0`: no dark and no bruised fruit, beam 0 lost. If it does
    not, `commitTexts` (T-046) uses the same level after three turns of prism 0 by −1 (−y → +y, a loop). The recorded
    Core test `PO/CoreTests/PhotonOrchardPlayTests.swift:803` pins that state as `failedCommit:unripe:::0`. The choice
    is written into D8.
  - Setup commit: manifest, starter fixture, changed documents, ticks.
  - Check: `probe`. Proves: the premises of SC-001, SC-002, SC-007 and of the 1 MB bound. Depends on: T-002. — Verified 2026-12-27: check `probe` exit 0 (1 test, 109 s): least extent 9.89 points, both kinds of points on all six fixture prisms, at most 16 pickables, 120 leaves in their cells, 109,728 index bytes, `r03-g17-cx-loop` starts as `unripe` with beam 0 lost. The figures stand in research D0; the file was deleted.
- [X] T-R03G1706-004 (lead) Agent briefs and the frozen name list.
  - Files: none in the repository (`<scratch>`).
  - Work: per agent its files, contracts, research sections, the fixtures table, the rules for every file and the test
    names of its tasks. The frozen list is contracts/interaction.md and contracts/shared.md; a change goes into the
    contract first. B owns the types of §Value types and the controller; C owns the settings aliases,
    `OrchardKeyCommand`, `PhotonOrchardInputMap` and the `command` and `accessibility` extension.
  - Expected: no file stands in two briefs; every name that two agents use has one declaration in a contract.
  - Check: none. Proves: plan §Implementation split. Depends on: T-001. The figures of T-003 follow when they exist; A,
    C, E, F, G and H start without them. — Verified 2026-12-27: briefs with one writer per file; every draft came back in its own files.

## Phase 2: Foundational — the VisualCore commit (blocks every story)

L2 … L5 with Color Vaults' adoption, one commit, the API baseline and the reference regression. Waits for nothing of
R03-G18-06.

- [X] T-R03G1706-005 [P] (agent A) L2 and L4: slices, coded pieces, merged blocker.
  - Files: `VCT/PickableSlicesTests.swift`, `VCT/MeshMergedOrFirstTests.swift`, then `VCS/Pickable+Slices.swift`,
    `VCS/Mesh+MergedOrFirst.swift`.
  - Work, tests first: `mergedBoxesCutIntoEqualSlices` (three boxes, count 3: ids `firstID` … + 2, a third of the
    triangles each, in order, every triangle once; count 1 is the whole mesh); `unevenOrEmptyInputGivesNoSlice` (count
    0, a negative count, an empty mesh, an index count that is not a multiple of 3, an uneven triangle count);
    `aRayPicksItsSlice` (a ray at the centre of box i picks `firstID` + i through `ScenePicker`);
    `codedPiecesTakeTheirCodes` ("codes 0, 1 and 3 with count 4 give the ids `firstID`, + 1 and + 3; count 0 gives
    none"); `mergedOrFirstTakesNoneOneAndMore`; `aRefusedMergeGivesTheFirst`.
  - Expected: 4 and 2 tests; bodies as contracts/shared.md §L2 and §L4, no game word.
  - Check: `visualcore-lift` at T-008. Proves: FR-012. Depends on: T-004. — Verified 2026-12-27: `visualcore-lift` exit
    0; `PickableSlicesTests` 4 and `MeshMergedOrFirstTests` 2 passed.
- [X] T-R03G1706-006 [P] (agent A) L3: the three input settings.
  - Files: `VCT/TwistInputSettingsTests.swift`, then `VCS/TwistInputSettings.swift`.
  - Work, tests first: `standardAndRangeEnds` (24, 22, 0.5; both ends of "`stepTravel` 8 … 64 (24), `touchRadius` 22 …
    44 (22) and `highlightGain` 0 … 1 (0.5)" accepted); `refusalsNameTheFirstBadField` (just outside each end, NaN,
    infinity: name and value; with two bad fields the first of stepTravel, touchRadius, highlightGain);
    `twoTagsGiveTheirOwnReasonCodes`. The source is contracts/shared.md §L3. "It can only be made valid. `Game` is a tag
    and is not stored."
  - Expected: 3 tests. Check: `visualcore-lift` at T-008. Proves: FR-012, the input schema. Depends on: T-004. —
    Verified 2026-12-27: `visualcore-lift` exit 0; `TwistInputSettingsTests` 3 passed.
- [X] T-R03G1706-007 [P] (agent A) L5: `TwistControlSession.endForCommand()`.
  - Files: `VCT/TwistControlSessionTests.swift` (4 tests added to 10), then `VCS/TwistControlSession.swift` (one method;
    the file header names the command path).
  - Work, tests first: `commandEndsASweepUntilThePointerLifts` (after a sweep to +1 and the call nothing is pending,
    further moves and the release give no event, the next touch turns again); `commandEndsAPressOnAControl` (no
    selection on release; one assertion more: a press on empty space is not ended, and the lift of its tap still clears
    the selection and any pending turn); `commandLeavesACameraDragRunning`; `commandKeepsAPendingTurnNoTwistOwns` (a
    turn set with `twisting` false stays, with no touch and with a finger resting on a control).
  - Expected: 14 tests in the suite; the ten recorded ones are not edited. The body is exactly §L5's.
  - Check: `visualcore-lift` at T-008. Proves: FR-007, FR-012, edge case "A command during a sweep". Depends on: T-004.
    — Verified 2026-12-27: `visualcore-lift` exit 0; `TwistControlSessionTests` 14 passed, the ten recorded ones not
    edited.
- [X] T-R03G1706-008 (lead) Open the VisualCore window and install agent A's eight files.
  - Files: those of T-005 … T-007.
  - Work: run `baseline-2` before the install. When it fails, another gate moved one of these files: read the change
    against the contracts and the line numbers used here, write down the commit that was compared, and repeat the row
    as `-r2` with that commit in place of `<base>`.
  - Expected: `visualcore-lift` prints 23 tests (4, 2, 3 and 14); no slow expression in the new files; the scan's object
    count is read, because a scan that compiled nothing proves nothing.
  - Check: `baseline-2`, `visualcore-lift`, `type-check-scan-vc`. Proves: FR-012. Depends on: T-005, T-006, T-007; no
    VisualCore change of another gate is open. — Verified 2026-12-27: `baseline-2` exit 0 with nothing printed;
    `visualcore-lift` 23 tests; `type-check-scan-vc` exit 0 with 1,030 objects, 9 of them of the new or changed files,
    and only the older `Matrix.swift:125` above 100 ms.
- [X] T-R03G1706-009 (lead) Color Vaults adopts L2 … L5.
  - Files: `CV/Scene/ColorVaultsPicking.swift`, `CV/Scene/ColorVaultsInputMap.swift`,
    `CV/SceneTests/ColorVaultsInteractionTests.swift` (one test, appended below the pin of line 48).
  - Work, in this order:
    1. install the test `undoDuringASweepSendsNoTurnOnRelease` alone: cv-001 with one accepted turn, a sweep of gate 1
       to +1, undo, release without another move. Expected actions: the undo and nothing else; nothing pending after the
       undo; the next sweep turns the gate again. Run `cv-undo-red`: this test **must fail** (the release sends a turn);
    2. `bars` calls `Pickable.slices` and keeps its 100-piece guard, `pieces` calls `Pickable.coded`, `blockerMesh` goes
       and its caller uses `Mesh.mergedOrFirst`; `VaultInputError` and `VaultInputSettings` become the tag and two
       aliases of contracts/shared.md;
    3. `command` and `accessibility` begin with `session.endForCommand()`, before any selection. Their doc comments say
       that every command ends a sweep first.
  - Expected: `cv-undo-red` exits non-zero with exactly this one failure and stays on record as a failed attempt. If it
    passes, the fault does not exist and the lead decides before step 3. `cv-adopt-host`: 41 tests (40 and this one),
    digest `90414106…0c7a29`. No other test is edited. "a pin that moves stops the repair".
  - Check: `cv-undo-red`, `cv-adopt-host`, `cv-pins`, `cv-no-copy`, `cv-no-copy-picking`. Proves: FR-012, SC-006.
    Depends on: T-008. — Verified 2026-12-27: `cv-undo-red` exit 1 with this test alone failing (the release sent a
    turn); after the adoption `cv-adopt-host` 41 tests, digest `90414106…0c7a29`; `cv-pins`, `cv-no-copy` and
    `cv-no-copy-picking` exit 0.
- [X] T-R03G1706-010 (lead) API baseline, package README and the VisualCore commit.
  - Files: `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` (rows of L2 … L5).
  - Work: update the baseline only now, with T-008 and T-009 green on this tree. One commit: agent A's files, the
    adoption, the baseline, the README, the ticks.
  - Expected: `git diff -- docs/api` shows only added lines, 11 of them (slices, coded, mergedOrFirst, endForCommand and
    seven of L3), none lost, 0 undocumented. L3 declares nine, but `stepTravel` and `reasonCode` have the text of
    existing lines of VisualCoreScenes, and equal text in one folder counts once. The enum case and the protocol
    requirement are not counted.
  - The commit is not pushed here but after T-011: a broken shared commit must not reach `main`.
  - Check: `api-update`, `api`, `documented-api-scenes`, `documented-api-cv-scene`. Proves: FR-012. Depends on: T-009. —
    Verified 2026-12-27: `api-update` 6,614 declarations, 11 lines added and none removed; `api`,
    `documented-api-scenes` and `documented-api-cv-scene` exit 0.
- [X] T-R03G1706-011 (lead) Reference regression in two chunks and the scenes tests, each alone; then the push.
  - Files: none. `<clone>` is made from the committed tree; chunk 2 needs its submodule and its build products,
    which a `git archive` export does not hold.
  - Expected: `reference-1` 3 of 3 steps, `reference-2-x` 4 of 4 steps, `visualcore-tests` without a failure. Its iOS 26
    steps are the reference regression's own; nothing else of this gate runs on iOS 26. After a failure nothing is
    pushed. A later VisualCore change of this gate repeats all three as `-r2`.
  - Check: `reference-1`, `reference-2-x`, `visualcore-tests`. Proves: FR-012, SC-006, constitution II-a. Depends on:
    T-010. — Verified 2026-12-27: `reference-1` 3 of 3. `reference-2-x` failed once (3 of 4): the pinned submodule's own
    test `testPrewarmWaitsForTheDelayAndANewerRequestWins` has a wall-clock budget of about 3 seconds, and it ran on a
    cold iOS 26 simulator, as on 2026-12-24; its package imports nothing of VisualCore. The repeat `reference-2-x-r2` on
    the same sources passed 4 of 4. `visualcore-tests` 934 tests without a failure.

**Checkpoint:** the lifts are usable by every game; this commit can stand alone.

## Phase 3: Repair of eight recorded twist games (one commit; waits for nothing but the VisualCore commit)

Six games hold the shared session and clear only the preview when a command arrives during a sweep; Ripple Clockwork
drives `TwistControlGesture` itself, and Harmonic Helix has a touch flow of its own. T-012 … T-019, T-067 are drafted
once
L5's contract is read and installed after T-010.

- [X] T-R03G1706-012 (lead) The rule every repair follows; read before T-013 … T-019, T-067 start.
  - Files: none in the repository (one page of the briefs).
  - Work: write down for agent H:
    - **Test**, the same name in each suite, `undoDuringASweepSendsNoTurnOnRelease`, appended at the end of the suite so
      that no pinned line moves: one accepted turn, a sweep to a pending +1, undo, release without another move. The
      undo is the only action, nothing is pending after it, the release sends nothing, and the next sweep acts again.
    - **Repair**: the first statement of `command(…)` **and** of `accessibility(…)` is `session.endForCommand()`, before
      the last state is read into a selection, because `accessibility` may select first. The second call of an
      accessibility action changes nothing.
    - **Keyboard-set turns.** `endForCommand()` keeps a pending turn that no twist owns. Prism Symphony, Harmonic
      Archipelago, Ripple Clockwork and Harmonic Helix set one by key and apply it by Return; the other four send a step
      at once and have no such turn. Ripple Clockwork and Harmonic Helix have no session, so T-019 and T-067 have
      their own rule for the count of a sweep.
    - **What must fail first.** Only the undo test. `keyboardPendingSurvivesACommandAndApplies` is a regression guard
      and is not expected to fail before the repair; `resetViewEndsTheSweepAndKeepsItsCount` is proven by
      `repair-scenes-1`.
    - **Pins.** No recorded test, fixture or pin is edited. A pin that moves stops the repair of that game; its files
      are taken back and the finding is reported.
  - Expected: H confirms the rule; no list of files overlaps another gate's open edit.
  - Check: none. Proves: contracts/shared.md §L5 "Adoption". Depends on: T-004. — Verified 2026-12-27: the rule was handed over and confirmed; no pin, fixture or recorded test was edited.
- [X] T-R03G1706-013 [P] (agent H) Prism Symphony.
  - Files: `R3/PrismSymphony/Scene/PrismSymphonyInputMap.swift` (`command` :375, `accessibility` :468),
    `R3/PrismSymphony/SceneTests/PrismSymphonyInteractionTests.swift` (pin :51, `7c525741…1344d`).
  - Work: the rule of T-012. **Its Return key must stay correct**: `pendingUp`, `pendingDown` and `place` set a count by
    key and `apply` sends it. A second test, `keyboardPendingSurvivesACommandAndApplies`: → sets +1, a finger rests on
    another part, Return sends exactly that turn, the finger's release sends nothing. Return during a sweep sends
    nothing, because the sweep's count is discarded first; the doc comment says so.
  - Expected: 17 tests in the suite (15 and 2). Check: `repair-red`, `repair-green`, `repair-scenes-1` at T-020. Proves:
    FR-012, SC-006. Depends on: T-012. — Verified 2026-12-27: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-1` exit 0; 17 tests in the suite; pin line unchanged.
- [X] T-R03G1706-014 [P] (agent H) Phase Prism.
  - Files: `R3/PhasePrism/Scene/PhasePrismInputMap.swift` (`command` :571, `accessibility` :649),
    `R3/PhasePrism/SceneTests/PhasePrismInteractionTests.swift` (pin :88, `84f45f7d…38de0e`).
  - Work: the rule of T-012. A step key sends its action at once; no keyboard-set turn exists.
  - Expected: 30 tests (29 and 1). Check: `repair-red`, `repair-green`, `repair-scenes-2` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-2` exit 0; 30 tests; pin line unchanged.
- [X] T-R03G1706-015 [P] (agent H) Polar Waveglass.
  - Files: `R3/PolarWaveglass/Scene/PolarWaveglassInputMap.swift` (`command` :542, `accessibility` :623),
    `R3/PolarWaveglass/SceneTests/PolarWaveglassInteractionTests.swift` (pin :86, `7205d0a3…ddac53`).
  - Work: the rule of T-012. `command` takes a snapshot; the call stands before the snapshot is read.
  - Expected: 32 tests (31 and 1). Check: `repair-red`, `repair-green`, `repair-scenes-2` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-2` exit 0; 32 tests; pin line unchanged.
- [X] T-R03G1706-016 [P] (agent H) Bessel Fountain.
  - Files: `R3/BesselFountain/Scene/BesselFountainInputMap.swift` (`command` :537, `accessibility` :621),
    `R3/BesselFountain/SceneTests/BesselFountainInteractionTests.swift` (pin :85, `f7e94ab2…468ce1`).
  - Work: the rule of T-012. `.step(dial:direction:)` clears the pending step and sends its action at once; no
    keyboard-set turn and no apply key exist.
  - Expected: 29 tests (28 and 1). Check: `repair-red`, `repair-green`, `repair-scenes-3` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-3` exit 0; 29 tests; pin line unchanged.
- [X] T-R03G1706-017 [P] (agent H) Harmonic Archipelago.
  - Files: `R3/HarmonicArchipelago/Scene/HarmonicArchipelagoInputMap.swift` (`command` :409, `accessibility` :540),
    `R3/HarmonicArchipelago/SceneTests/HarmonicArchipelagoInteractionTests.swift` (pin :105, `6c8c95e1…926d89`).
  - Work: the rule of T-012. **Its Return key must stay correct**: `phaseUp`, `phaseDown`, `modeUp`, `modeDown` and
    `modePlace` set a count by key and `apply` sends it. `keyboardPendingSurvivesACommandAndApplies` as in T-013, once
    by key and once by VoiceOver's activate on the element of the pending control: `accessibility` compares
    `pending?.control` after the call, so a keyboard-set count must still be there.
  - Expected: 19 tests (17 and 2). Check: `repair-red`, `repair-green`, `repair-scenes-3` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-3` exit 0; 19 tests; pin line unchanged.
- [X] T-R03G1706-018 [P] (agent H) Gradient Locksmith.
  - Files: `R3/GradientLocksmith/Scene/GradientLocksmithInputMap.swift` (`command` :377, `accessibility` :449),
    `R3/GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift` (pin :109, `2601989d…9ea6`).
  - Work: the rule of T-012. A turn key sends its action at once; no keyboard-set turn exists.
  - Expected: 31 tests (30 and 1). Check: `repair-red`, `repair-green`, `repair-scenes-3` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-3` exit 0; 31 tests; pin line unchanged.
- [X] T-R03G1706-019 [P] (agent H) Ripple Clockwork: read, test, and repair only if the test fails.
  - Files: `R3/RippleClockwork/SceneTests/RippleClockworkInteractionTests.swift` (pin :50, `354cec8a…34b06b`), and
    `R3/RippleClockwork/Scene/RippleClockworkInputMap.swift` (`handle(_ command:…)` :136) when `repair-red` shows the
    fault.
  - Work: the game has no `TwistControlSession`; its command path is `handle(_:state:tick:)`. The test of T-012 is
    written in any case. When it fails, `flow.makeInert()` becomes the first statement of that function, and nothing
    else changes. **Ruling of the lead (2026-12-27):** a command ends the sweep, and the count stays a visible, spoken
    pending turn like one set by key. Return sends it exactly once, Escape clears it, undo, redo, restart and check
    clear it as today, and the finger's release sends nothing. The doc comment of `handle` says so. Two more tests:
    - `keyboardPendingSurvivesACommandAndApplies` as in T-013 (`pendingUp`, `pendingDown`, `apply`);
    - `resetViewEndsTheSweepAndKeepsItsCount`: Reset view during a sweep to +1, then one assertion each: the release
      sends nothing; Return then sends exactly one turn with that count. The element's value reads "pending +1" between.
  - Expected: 16 tests (13 and 3). Check: `repair-red`, `repair-green`, `repair-scenes-1` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: the fault existed: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-1` exit 0; 16 tests; pin line unchanged.
- [X] T-R03G1706-067 [P] (agent H) Harmonic Helix: test, and repair only if the test fails.
  - Files: `R3/HarmonicHelix/SceneTests/HarmonicHelixInteractionTests.swift` (pin :40, `8e33f2c0…1d7ead`), and
    `R3/HarmonicHelix/Scene/HarmonicHelixInputMap.swift` (`handle(_ command:state:tick:)` :164) when `repair-red` shows
    the fault.
  - Work: the game uses neither the shared session nor the shared gesture; its phase is an enum of its own
    (`HarmonicHelixInteraction.Phase`). The release of a dial drag computes the pending turn again, so a command that
    clears only `pending` still costs a move. When the test fails, the first statement of `handle(_:state:tick:)` turns
    the phases `.spiralPress` and `.dialDrag` into `.inert`, as `handle(_:viewport:…)` does for a snapshot of another
    level; every other phase stays, and nothing else changes. The ruling and the three tests of T-019 apply, with dial
    turns: `undoDuringASweepSendsNoTurnOnRelease`, `keyboardPendingSurvivesACommandAndApplies` (`pendingUp`,
    `pendingDown`, `apply`) and `resetViewEndsTheSweepAndKeepsItsCount`. The doc comment of `handle` says so.
  - Expected: 14 tests (11 and 3). Check: `repair-red`, `repair-green`, `repair-scenes-1` at T-020. Proves: FR-012,
    SC-006. Depends on: T-012. — Verified 2026-12-27: the fault existed: `repair-red` exit 1 as required (the release sent a turn after the undo), `repair-green` 9 of 9, `repair-scenes-1` exit 0; 14 tests; pin line unchanged. The doc comment of `Phase.inert` in `HarmonicHelixInteraction.swift` was corrected too.
- [X] T-R03G1706-020 (lead) Install the repair in two steps, renew the manifests, commit.
  - Files: those of T-013 … T-019, T-067; `docs/apps/prism-symphony/package-manifest.json`, and the same file under
    `phase-prism`, `polar-waveglass`, `bessel-fountain`, `harmonic-archipelago`, `gradient-locksmith`,
    `ripple-clockwork` and `harmonic-helix`.
  - Work, in this order:
    1. install the eight test files only and run `repair-red`;
    2. install the input maps (those of Ripple Clockwork and Harmonic Helix only if their test failed) and run
       `repair-green`, `repair-scenes-1`, `-2`, `-3`, one after the other, then the eight `repair-pin-…` rows;
    3. write and check the eight manifests. All eight list their test files, so each goes stale even without a repair;
    4. one repair commit: test files, input maps, manifests, ticks. Then the scan and the push,
       which waits for T-011 because it takes the VisualCore commit along.
  - Expected: `repair-red` runs 9 tests of that name (Color Vaults' passes); each of the six session games **must fail**
    in the line about the release, and the results of Ripple Clockwork and Harmonic Helix decide T-019 and T-067. A
    game whose test passes is not repaired and is reported. `repair-green`: 9 of 9. The scenes rows pass with every
    recorded pin unchanged; their counts are the recorded ones plus the new tests. Each `--write` changes one or two
    file hashes and nothing else; each check prints `PASS`. A scenes row that reaches 540 s is split by game as `-rN`.
    No simulator run: no iOS file is edited.
  - Check: `repair-red`, `repair-green`, `repair-scenes-1`, `repair-scenes-2`, `repair-scenes-3`, `repair-pin-<game>`
    (8), `repair-manifest-write-<game>` (8), `repair-manifest-<game>` (8). Proves: FR-012, SC-006. Depends on: T-010,
    T-013 … T-019, T-067; the push: T-011. — Verified 2026-12-27: `repair-red` exit 1: 8 games failed at the release, Color Vaults passed. `repair-green` 9 of 9; `repair-scenes-1` 320 tests, `-2` 321, `-3` 415, exit 0; eight `repair-pin-*`, eight manifest writes and eight manifest checks exit 0. One or two hashes changed per manifest was expected; each changed two but Harmonic Helix three, the third being the doc comment of T-067.

**Checkpoint:** a command during a sweep never costs a move in any recorded twist game. Nothing below waits for this
commit, and it waits for nothing below.

## Phase 4: US1 — Sweep a prism (P1)

**Independent test:** a host transcript of pointer events on a compiled level gives a known action list and fingerprint.

- [X] T-R03G1706-021 [P] [US1] (agent D) The frame of the interaction suite and the fail-closed tests.
  - Files: `PO/SceneTests/PhotonOrchardInteractionTests.swift`, `PO/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder, the sweep expander along the projected ring, the rig (level, snapshot, controller, play), an own
    ray test and an own far-to-near sort, `r03-g17-cx-twin` and `r03-g17-cx-loop`. Tests:
    - `fixtureIsWellFormed`: schema 1, 38 unique names, rising timestamps, every kind with the number of research D8;
    - `levelFactsMatchTheFixture`: the table of §Fixtures;
    - `inputSettingsRefuseOutOfRange`: each field below, above and not finite throws `.setting` with `r3-g17.input`;
    - `pickablesCoverEveryPiece`: ids 100 + k, 200 + i, 300 + e and 400 + l and no other: 3, 6, 5, 11, 10, 12 and 14
      pieces on the seven levels of the table; beams and crowns give none; over all levels "at most 34 (8 + 6 + 4 + 16;
      a blocker replaces at least two pieces)";
    - `targetsOfEveryPick`: turnable `.control` limit 1, pinned limit 0, the others `.selectable`, no ring in any;
    - `uncodedAndUncutPartsFailClosed`: failed codes with one and with several objects, an uncoded prism part, a foliage
      part that does not divide, both merged parts failing (one id 900): the table of plan §Fail-closed paths.
  - Expected: 6 tests. Check: `interaction-host-1` at T-051. Proves: FR-001, FR-002, the input schema, edge cases "A
    part whose codes failed" and "A leaf part that cannot be cut". Depends on: T-004. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-022 [P] [US1] (agent C) The settings aliases.
  - Files: `PO/Scene/PhotonOrchardInputMap.swift`.
  - Work: `OrchardInputGame`, `OrchardInputError`, `OrchardInputSettings` and `highlightGain(_:increaseContrast:)` as in
    the contract. Expected: `inputSettingsRefuseOutOfRange` passes at T-051. Check: `interaction-host-1`. Proves: the
    input schema, FR-006. Depends on: T-004. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-023 [P] [US1] (agent B) Picking, ring and target.
  - Files: `PO/Scene/PhotonOrchardPicking.swift`.
  - Work: contracts/interaction.md §Picking with its rules. One `ScenePicker.touchHit` per pick; only ids 100 … 399 win
    the reach; the ground joins only when `camera.eye.y` is below 0.10 and reads as `.none`. `twist`: axis (1, 1, 1),
    radius 0.40 · √(2/3), `minimumExtent` 8. Slices, coded pieces and the blocker come from L2 and L4.
  - Expected: T-021 and the picking tests of T-030 pass at T-051. Check: `interaction-host-1`. Proves: FR-002, FR-003.
    Depends on: T-004; it compiles only after T-010. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-024 [P] [US1] (agent D) Sweep tests and their 22 fixtures.
  - Files: as T-021.
  - Work: `touchTranscripts` (SC-001), each run compared with its stored actions, moves and fingerprint: — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.

    | Level | plus | long (one turn) | returned | minus |
    |---|---|---|---|---|
    | po-001 | p0 +z → −x, fruit 0 ripe | p0 +1 | p0, nothing | p0 +z → +y |
    | po-021 | p0 +y → +z | p0 +1 | p0, nothing | p0 +y → +x |
    | po-041 | p0 +z → −x | p0 +1 | p0, nothing | p1 +x → −z (the wrap) |
    | po-081 | p1 −z → +x (the wrap) | p1 +1 | p1, nothing | p3 +y → +x |

    Also `screenAndOppositeTranscripts` (3: right is +1 and left −1 from within 8 points of the centre; +1 after an
    orbit by π) and `interruptedSweepsSendNoTurn` (3: second finger, system cancel, undo with one accepted turn as
    setup, which expects the undo as its only action). And:
    - `previewIsTurned`: while pending, `previewSetting` equals `PhotonOrchardField.turned`, nothing was sent and the
      play is unchanged; it is nil at 0, after release and for a play of another level; −z +1 shows +x, +x −1 shows −z;
    - `ringFollowsTheTurningOrder`: on all 180 turnable prisms and three windows the ring exists, its axis faces the
      authored eye, a counter-clockwise arc of 60° gives positive travel, and moving from pointer place h to h + 1 does;
    - `driftKeepsTheTouchedPrism`; `resizeDuringASweepSendsOneAction`; `nonFiniteEventsChangeNothing`;
    - `commitActionSendsOneTurnOrNothing`: ±1 give the action; 0, 2, a pinned prism and one outside the level give nil;
    - `commandsEndASweep`: every one of the 13 command kinds and each accessibility action during a sweep and during a
      press: nothing pending, no turn on release, no selection by the lift, no orbit; the command itself runs; a camera
      drag and a pinch go on.
  - Expected: 10 tests. After the orbit by π the eye is in neither octant of the edge case "View from another side", so
    the opposite transcript asserts the travel along the ring and not the order on screen.
  - Check: `interaction-host-1`. Proves: FR-001, FR-003, FR-007, FR-010, SC-001, US1-1 … US1-5. Depends on: T-021.
- [X] T-R03G1706-025 [US1] (agent B) The controller.
  - Files: `PO/Scene/PhotonOrchardInteraction.swift`.
  - Work: the value types and the controller of the contract on `TwistControlSession` and `TwistTouchHandling`: one pick
    per first touch-down through `ScenePickCache`, the ring asked once with `usable(at:touchRadius:)` at 8 points,
    `pending`, `previewSetting`, `commitAction` through `SteppedCommit.unitStep`, `reframe`, `time`, `cancel` and the
    `TwistTouchHandling` members. The pending count is "derived from the session"; "Nothing is persisted."
  - Expected: T-024 passes at T-051. Check: `interaction-host-1`. Proves: FR-001, FR-003, FR-010. Depends on: T-023; it
    compiles only after T-010. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.

**Checkpoint:** a sweep previews and applies one turn.

## Phase 5: US2 — Pinned prisms answer instead of moving (P1)

**Independent test:** drags on pinned prisms give no action, the cue, the text and an unchanged fingerprint.

- [X] T-R03G1706-026 [P] [US2] (agent D) `pinnedPrismsAnswerAndOrbit`.
  - Files: as T-021 (the `pinned` transcript of po-081 p0).
  - Work: the transcript, then the same drag on every pinned prism of po-021, po-041 and po-061 that the ray test can
    touch: `lockPrism` and "Prism k is pinned" once per drag, then orbiting, no action. A tap selects and reads the
    prism, ending with "pinned". The same on an ended level.
  - Expected: 1 test. Check: `interaction-host-1`. Proves: FR-009, SC-005 (the blocked drag), US2-1, US2-2, US5-4.
    Depends on: T-021. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-027 [P] [US2] (agent D) `pinnedPrismsByKeyAndAdjustment`.
  - Files: as T-021. Work: →, ←, increment and decrement on po-081 p0 give the same cue and text, send nothing and keep
    the fingerprint, on an open and on an ended level.
  - Expected: 1 test. Check: `interaction-host-1`. Proves: FR-007 … FR-009, US4-2. Depends on: T-021. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-028 [US2] (agent B) The `.blocked` event in the controller.
  - Files: `PO/Scene/PhotonOrchardInteraction.swift`. Work: cue, then `PhotonOrchardInputMap.blockedText`, once per
    drag, then the shared orbit; the pinned check comes before the ended check. Expected: T-026 passes at T-051. Check:
    `interaction-host-1`. Proves: FR-009. Depends on: T-025. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.

## Phase 6: US3 — Tap to read, pick in depth and look around (P1)

**Independent test:** taps on fixture points give the expected selection and texts; camera transcripts keep the limits
and leave the fingerprint unchanged.

- [X] T-R03G1706-029 [P] [US3] (agent D) Camera and drawn-snapshot tests.
  - Files: as T-021 (6 camera transcripts).
  - Work: `cameraTranscripts` (SC-003): on po-001 and po-081 an orbit past both pitch limits, a pinch past both distance
    limits and a double tap on empty space: "yaw 0.6 ± π, pitch −1.2 … 1.2, distance 1.2 r … 4 r" (portrait far limit
    max(4 r, d · 4 ÷ 2.2)) at every event, π/600 rad per point, an exactly equal authored view after the reset, no
    action, the fingerprint unchanged. The bodies' order is H's part (T-038). `touchUsesTheDrawnSnapshot`: a touch-down
    with the drawn snapshot and a newer play picks by the drawn one and reads by the play.
  - Expected: 2 tests. Check: `interaction-host-1`. Proves: FR-002, FR-005, SC-003, US3-2. Depends on: T-021. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-030 [P] [US3] (agent D) Picking tests.
  - Files: as T-021.
  - Work: `pickingAgreesWithTheRayTest` (SC-002): po-001, po-061 and po-081 at their starts, authored view, 390 × 844,
    reach 22: 64 of 64 cell centres of an 8 × 8 lattice over the projected box of the objects equal the own ray test:
    the nearest surface, else the nearest object within 22 points, else nothing; no action. The split surface, reach and
    nothing is printed (model 26/38/0, 18/29/17, 15/26/23). `stackedPointsPickTheNearest`: prism 1 before lantern 1
    (po-061), prism 3 behind a beam (po-084), leaf 0 before prism 4 (po-067). `groundBlocksOnlyFromBelow`: from above a
    tap is empty space and the reach works over the slab; with the eye below y 0.10 the slab stops the pick and reads as
    nothing.
  - Expected: 3 tests. Check: `interaction-host-1`. Proves: FR-002, SC-002, US3-1, US3-3, edge cases "Ground" and
    "Leaves", counterexamples 1 and 2. Depends on: T-021. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-031 [P] [US3] (agent D) Reading and selection tests.
  - Files: as T-021.
  - Work: `tapsSelectAndRead` (every visible prism, fruit and lantern of the five levels of SC-004; po-001 gives "Prism
    0 at (1, 0, 0), pointing +z, shift 0, light enters, turnable"); `leafTapReadsAndKeepsTheSelection`;
    `readingsAgreeWithTheJudgement` (the words equal `readout` and the judgement at start and target of the five levels;
    "lost in a loop" from po-023, "lost at a leaf" from po-042, several arriving hues joined by " and "; no text names a
    colour); `emptyTapClears` (selection and pending turn; the ground too); `levelChangeClearsTheSelection`.
  - Expected: 5 tests. Check: `interaction-host-1`. Proves: FR-004, FR-006, SC-004 (state words), US2-2, US3-4, edge
    cases "Leaves" and "Next level". Depends on: T-021. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-032 [P] [US3] (agent C) Labels and readings.
  - Files: `PO/Scene/PhotonOrchardInputMap.swift`. Work: `label`, `value`, `reading` and `leafText` with "The words of
    spec §Readings, built from one `PhotonOrchardField.readout`". Expected: T-031 passes at T-051. Check:
    `interaction-host-1`. Proves: FR-004. Depends on: T-022. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-033 [US3] (agent B) Selection, reading and camera paths of the controller.
  - Files: `PO/Scene/PhotonOrchardInteraction.swift`. Work: the lines `press(…)` of data-model.md §State transitions; a
    sweep selects its prism without reading it; "`touchSnapshot` | the snapshot drawn at the touch-down, for leaf
    readings"; another level clears selection and pending turn and its parts only block. Expected: T-029, T-030 and
    T-031 pass at T-051. Check: `interaction-host-1`. Proves: FR-004 … FR-006. Depends on: T-028. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-034 [P] [US3] (agent E) The highlight twin's tests.
  - Files: `PO/SceneTests/PhotonOrchardHighlightTwinTests.swift`.
  - Work, over every `OrchardPartClass`, twelve hues and fixed normals and views:
    - `strengthZeroReturnsThePlainColour`: 0, a negative and a non-finite strength return `plain` itself, bit for bit;
    - `highlightRolesPerClass`: "body and turning pointer: frosted; pinned pointer: steel", "crystal and badge: the
      fruit's hue; bruised crystal: the warn colour", "the lantern's hue"; zero for the classes without a highlight;
    - `riseAtDefaultGain`: at gain 0.5 mean encoded luminance rises by at least 0.05 per class;
    - `ripeCrystalExceptionsArePinned`: per hue, gain 0.5 and 1.0 and fruit glow 0.8, 1.0 and 1.2, saturation judged
      where the white rule applied: misses only for hues 2 … 6 (ruling O1), listed per case;
    - `badgeAlwaysRises`: at least 0.05 in every case of the test above;
    - `addedLightKeepsTheRoleHue`: within 15° at gain 0.5, on highlighted minus plain, linear; the figure at 1.0 is
      printed;
    - `greyRolesStayGrey`: a role of saturation below 0.10 adds light of saturation at most 0.25; a prism body with a
      film is judged by its final colour, never more saturated than the larger of plain colour and role (ruling in D5,
      2026-12-27);
    - `cappedClassesStayAtTheRaisedCap`: at most 0.40.
  - Expected: 8 tests; every least rise is printed as a `PROBE` line. Check: `look-twin` at T-035. Proves: FR-006,
    SC-007 (CPU). Depends on: T-004. — Verified 2026-12-27: 8 tests, `look-twin` exit 0. The rule for near-grey roles was corrected first: a filmed body is judged by its final colour (research D5).
- [X] T-R03G1706-035 [US3] (lead) `highlightRole` and `highlighted`; install with T-034; commit.
  - Files: `PO/Scene/OrchardShading.swift`, E's file.
  - Work: contracts/interaction.md §Highlight twin. `colour(…)` keeps signature and body; the highlight is a second step
    on its result.
  - Expected: 8 tests; look digest `a0113e2c…1b044b`; the five scene digests of lines 243 … 247 untouched.
  - Check: `look-twin`, `look-pin`, `scene-pin-lines`. Proves: FR-006, SC-006, SC-007 (CPU). Depends on: T-011, T-034. — Verified 2026-12-27: `look-twin` 8 tests, `look-pin` 1 test, `scene-pin-lines` equal; all exit 0. Least rises 0.1047 … 0.1253.
- [X] T-R03G1706-036 [P] [US3] (agent F) The four highlight variants.
  - Files: `PO/Experience/PhotonOrchardShaders.swift`.
  - Work: classes 10 … 13 for 2, 3, 4 and 8 under `#define PO_HIGHLIGHT`, `highlightVariant(of:)`, `baseProgram(of:)`
    and `po_highlighted`, line by line as T-035. The texts of classes 0 … 8 do not change, class 9 stays unknown and
    `OrchardProgram` gets no case.
  - Expected: T-039 passes at T-056. Check: `no-vc-copy` at T-053. Proves: FR-006. Depends on: T-004; the twin's text of
    T-035 is compared at the install. — Verified 2026-12-27: `no-vc-copy` and `sim-27-r2` exit 0; parity at most 1/255 in all ten classes; at most 22 active uniform vectors in the variants (limit 25).
- [X] T-R03G1706-037 [US3] (agent F) Camera, order and highlight of the two drawings.
  - Files: `PO/Experience/PhotonOrchardLitDrawing.swift`, `PO/Experience/PhotonOrchardGeometryDrawing.swift`.
  - Work: the table of plan §Where the drawing changes, and data-model.md §Drawing state: "nil or the controller's
    camera; the flat fallback gets the same one"; `variantKinds` "grows with the first highlight, emptied by
    `releaseGPU()`". The camera reaches the fallback in three places. Class 11 is translucent. A camera whose eye is not
    finite counts as nil. No GL call in either setter.
  - Expected: T-038, T-039 and T-040 pass at T-056. Check: `sim-27`. Proves: FR-005, FR-006, SC-003 (order). Depends on:
    T-036. — Verified 2026-12-27: its XCTests pass in `sim-27-r2` (exit 0, 17 of 17).
- [X] T-R03G1706-038 [P] [US3] (agent H) Camera tests of the drawing.
  - Files: `PO/ExperienceTests/PhotonOrchardInputTests.swift`.
  - Work: `testDrawingCameraIsThePickingCamera` (authored camera set equals nil byte for byte; after an orbit a
    highlighted pixel is picked as that object through the same camera); `testOrbitRenewsThePrismOrder` (after every
    camera change of the six camera transcripts `bodyIndices` equals an own far-to-near sort from the new eye and
    `partBuilds` is unchanged); `testFallbackAfterAnOrbitUsesTheSameCamera` (a fallback made after the orbit, one handed
    a snapshot after it, and one whose camera is set after it).
  - Expected: 3 XCTests. Check: `sim-27` at T-056. Proves: FR-005, SC-003, pre-mortem 6. Depends on: T-004. — Verified 2026-12-27: its XCTests pass in `sim-27-r2` (exit 0, 17 of 17).
- [X] T-R03G1706-039 [P] [US3] (agent H) Parity tests of the highlight.
  - Files: `PO/ExperienceTests/PhotonOrchardHighlightParityTests.swift`.
  - Work: `testHighlightGridsMatchTheTwin` (each covered class within 2/255 of the twin before the glow; an object
    outside the covered codes equals the base program); `testHighlightThroughPrismGlassMatchesTheTwin` (2/255 through
    one more body); `testVariantUniformVectorsStayWithinTheBudget` (at most 25 active vectors in classes 10 … 13, limit
    32); `testUnselectedFrameIsUnchanged` (nil, and again after a selection was cleared, equals the first frame byte for
    byte); `testSelectedBodyKeepsTheBlendingOrder` (po-081 with prism k at strength 1e-9 differs by at most 1/255);
    `testBaseSourcesHaveNoHighlight` (classes 0 … 8 contain neither `PO_HIGHLIGHT` nor `u_highlight`; class 9 is still
    an `#error` text); `testHighlightBuildsOnceAndReleases` (a second selection of a kind builds nothing; `releaseGPU()`
    empties `variantKinds`; no GPU object leaks).
  - Expected: 7 XCTests. Check: `sim-27` at T-056. Proves: FR-006, SC-007, pre-mortem 1 and 2. Depends on: T-004. — Verified 2026-12-27: its XCTests pass in `sim-27-r2` (exit 0, 17 of 17).
- [X] T-R03G1706-040 [P] [US3] (agent H) Stills, rises and the cases without a highlight.
  - Files: `PO/ExperienceTests/PhotonOrchardInputTests.swift`.
  - Work: `testSelectionAndPreviewStills`: `po-<n>-prism` (prisms 0, 0 and 1), `po-<n>-fruit` (fruit 0) and
    `po-<n>-preview` (a pending +1 of that prism with the prism selected) for n = 001, 041, 081, tier 0, authored
    camera, 256 × 256, gain 0.5, written only when `VC_WRITE_STILLS` names a folder. The selected object's mean encoded
    luminance rises by at least 0.05, printed for the whole prism and for its body alone; `po-001-preview` shows the
    ripe fruit. `testFallbackAndUncodedPartsDrawNoHighlight`: the frame equals the one without a selection; readings and
    play go on.
  - Expected: 2 XCTests, nine files. Check: `sim-27` at T-056. Proves: FR-006, FR-012, SC-007, edge cases "The lit
    drawing fell back to unlit" and "A part whose codes failed". Depends on: T-004. — Verified 2026-12-27: `sim-27-r2` exit 0, nine files written. Rises: prism 0.0939 … 0.0948, fruit 0.2647 … 0.2826.

**Checkpoint:** every object can be read and highlighted from every side.

## Phase 7: US4 — Play without precise touch (P1)

**Independent test:** keyboard, command and accessibility transcripts give the touch transcripts' actions and
fingerprints.

- [X] T-R03G1706-041 [P] [US4] (agent D) Parity, keys, commands and elements.
  - Files: `PO/SceneTests/PhotonOrchardInteractionTests.swift`.
  - Work:
    - `keyboardAndAccessibilityMatchTouch`: the 16 intents of T-024 by keys and by adjustments: equal actions, moves and
      fingerprints, 16 of 16 each, printed; `returned` intents send nothing;
    - `keyTableAndCommands`: exactly the 14 rows of `bindings`; ⌘Z, ⇧⌘Z, ⌘R and Space send one action at the caller's
      tick; 0 resets the view; every command runs without a key (the buttons' path);
    - `selectionCyclesWrapAndRead`: prisms with pinned ones, fruits and lanterns wrap both ways and announce the
      reading;
    - `noSelectionStarts`: a forward key takes the first, the Shift form the last; arrows send nothing and announce
      "Select a prism first"; next prism, then turn forward on po-001 sends one +1;
    - `accessibilityControls` on the five levels: 3, 6, 5, 8 and 8 elements in the order prisms, fruits, lanterns, ids
      equal to the pickable ids, "adjustable" or "static", labels, values and the four custom actions; frames of at
      least 44 × 44 points; no element for an object outside the view; activate selects and reads; an adjustment selects
      its prism first; "Reset view" while the orbit is moved.
  - Expected: 5 tests. Check: `interaction-host-1`. Proves: FR-007, FR-008, FR-010, SC-004, US4-1 … US4-4. Depends on:
    T-021, T-024. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-042 [US4] (agent C) Commands, keys and elements.
  - Files: `PO/Scene/PhotonOrchardInputMap.swift`.
  - Work: `OrchardKeyCommand`, `history`, `bindings`, `command(input:modifiers:)`, `controls` and the extension with
    `command` and `accessibility`, each beginning with `session.endForCommand()` before anything else, one path for
    keys, buttons and adjustments. "The container, not an element, carries the shared action "Reset view" while the
    orbit is moved." "At most 18".
  - Expected: T-024 (`commandsEndASweep`), T-027 and T-041 pass at T-051. Check: `interaction-host-1`. Proves: FR-007,
    FR-008. Depends on: T-032; it compiles only after T-010. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-043 [P] [US4] (agent G) The input view.
  - Files: `PO/Experience/PhotonOrchardInputView.swift` (`#if os(iOS)`).
  - Work: contracts/interaction.md §Input view on `SceneInteractionView`, with the conformances of
    `ColorVaultsInputView`. `update` takes the drawn snapshot and the current play. The key titles are those of the
    contract. No GL object.
  - Expected: T-044 passes at T-056. Check: `sim-27`. Proves: FR-007, FR-008. Depends on: T-004. — Verified 2026-12-27: its XCTests pass in `sim-27-r2` (exit 0, 17 of 17).
- [X] T-R03G1706-044 [P] [US4] (agent H) View tests.
  - Files: `PO/ExperienceTests/PhotonOrchardInputTests.swift`.
  - Work: `testTouchesDriveThePureController`; `testKeyCommandsDriveThePureController` (14 rows and their titles);
    `testElementsPerPrismFruitAndLantern` (po-081: 8 elements, frames at least 44 × 44 points; one pushed out of the
    view by a zoom has none and is back after the reset); `testElementActionsDriveThePureController` (activate, both
    adjustments, the four named actions, the container's "Reset view").
  - Expected: 4 XCTests. Check: `sim-27` at T-056. Proves: FR-007, FR-008, SC-004. Depends on: T-004. — Verified 2026-12-27: the first pass `sim-27` failed one test (exit 65): it counted vertices of other fruits, because a cut piece keeps all vertices of its merged part. It now counts the vertices its triangles use; `sim-27-r2` exit 0.
- [X] T-R03G1706-045 [P] [US4] (agent H) `testCameraDragOffersResetView`.
  - Files: as T-044. Work: a camera drag shows the container's "Reset view"; running it restores the authored view.
    Expected: 1 XCTest; 10 in the class with T-038, T-044 and T-040. Check: `sim-27`. Proves: FR-005, FR-008. Depends
    on: T-004. — Verified 2026-12-27: its XCTests pass in `sim-27-r2` (exit 0, 17 of 17).

## Phase 8: US5 — Clear answers to impossible moves, and a calm picture (P2)

**Independent test:** one transcript per refusal reason gives its cue and text with an unchanged fingerprint; a wanted
setting that alternates every frame gives drawn changes at least 10 frames apart.

- [X] T-R03G1706-046 [P] [US5] (agent D) Refusal, text and drawn-state tests and the replay.
  - Files: as T-021 (9 refusal transcripts).
  - Work: `refusalsAnnounceAndKeepTheState`, 9 transcripts and the drag of T-026, 10 of 10 (SC-005); nothing is retried: — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.

    | # | Reason | Set-up | Cue | Text |
    |---|---|---|---|---|
    | 1 | levelEnded, solved | po-001: p0 +1, check, then a turn | none | `SceneAnnouncements.levelEnded(failed: false)` |
    | 2 | levelEnded, impossible | `r03-g17-cx-twin`: check, then a turn | none | "No setting ripens this orchard" |
    | 3 | staleTick | po-001: a turn at the last accepted tick | none | nothing |
    | 4 | unknownPrism | po-001: forged "p9" | `shakePrism` | `SceneAnnouncements.notPossible` |
    | 5 | badDirection | po-001: forged direction 2 | `shakePrism` | `SceneAnnouncements.notPossible` |
    | 6 | pinnedPrism | po-081: forged turn of p0 | `lockPrism` | "Prism 0 is pinned" |
    | 7 | budgetExhausted | po-001: five turns, then a sixth | `flashBudget` | `SceneAnnouncements.noMovesLeft` |
    | 8 | nothingToUndo | po-001 at its start | none | the shared text |
    | 9 | nothingToRedo | po-001 at its start | none | the shared text |
    | 10 | blocked drag | po-081 p0 | `lockPrism` | "Prism 0 is pinned" |

    Also:
    - `sweepOnAnEndedLevelExplainsOnce`: solved and impossible, turnable prism: nothing pending, the text once a
      gesture;
    - `acceptedTexts`: after a turn the prism's reading; after undo, redo and restart the selection's, or nothing;
    - `commitTexts`: "Not solved yet — fruit 0 is dark" (po-001), "… fruit 0 is bruised" (po-074 after p2 +1), "… the
      beam of lantern 0 is lost" (`r03-g17-cx-loop`), solved and impossible;
    - `failedCheckLeavesThePlayOpen`: a turn after a failed check is accepted;
    - `drawnStateNamesLevelSettingAndSelection`: "(the level's fingerprint, `previewSetting(play) ?? play.setting`,
      `selection`)"; po-005 and po-006 at their starts, equal directions and no selection, differ;
    - `highlightGainFollowsIncreaseContrast`: 1.0, else the setting's;
    - `transcriptsReplayAndDigestIsPinned` (SC-006): each of the 38 transcripts twice with equal actions, fingerprint
      and digest; the Core alone replays every action list; `PROBE po-interaction-digest <hex>` while the pin is
      "RECORD".
  - Expected: 8 tests; 41 in the suite (6, 10, 1, 1, 2, 3, 5, 5 and 8). Check: `interaction-host-1`. Proves: FR-006,
    FR-009 … FR-011 (the state), SC-005, SC-006, US5-1 … US5-4, edge cases "A failed commit" and "Stale tick". Depends
    on: T-021; the lost-only level: T-003.
- [X] T-R03G1706-047 [US5] (agent B) `accepted`, `rejected`, the `.explain` event and `drawnState`.
  - Files: `PO/Scene/PhotonOrchardInteraction.swift`. Work: "`feedback` keeps its order: cue, then text"; no retry; no
    local change; `drawnState` "is derived, not part of the output". Expected: T-046 passes at T-051. Check:
    `interaction-host-1`. Proves: FR-009, FR-011. Depends on: T-033. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-048 [US5] (agent C) The fixed text table.
  - Files: `PO/Scene/PhotonOrchardInputMap.swift`. Work: `selectPrismFirst`, `impossibleText`, `blockedText`,
    `refusalText`, `commitText` and `endedText`, from `SceneAnnouncements` wherever a shared text fits; the first list
    of the judgement that is not empty: dark, then bruised, then lost. Expected: T-046 passes at T-051. Check:
    `interaction-host-1`. Proves: FR-009. Depends on: T-042. — Verified 2026-12-27: its tests pass in `interaction-host-1`, `-2` and `-3` (exit 0, 41 tests each); installed as drafted, read by the lead.
- [X] T-R03G1706-049 [P] [US5] **[PACER]** (agent D) Spacing tests on the host. Draft now, install at T-054.
  - Files: `PO/SceneTests/PhotonOrchardPacingTests.swift`.
  - Work, by frame indices only, with `DrawnStatePacer<OrchardDrawnState>(spacing: 10)`:
    - `alternatingPreviewIsSpaced` (SC-008): 120 frames between (dark, prism 0) and (solved, prism 0) of po-001: the
      first change at once, changes at least 10 frames apart, at most 6 in every window of 60, the last wanted state
      within 10 frames;
    - `newLevelWaitsItsTurn`: from po-005 to po-006, equal directions and no selection: a change that waits its frames;
    - `everyCauseIsSpaced`: preview, turn, undo, redo, restart, a held key, a selection, and a replay of 9 turns that
      asks `isReady(at:)`: at least 10 frames between two changes, at least 80 from the replay's first to its last;
    - `equalAndLowerFrameIndices`: the same index means no time has passed; a lower one keeps the drawn state and counts
      afresh.
  - Expected: 4 tests. Check: `pacing-host` at T-054. Proves: FR-011, SC-008 (host), US5-5, edge cases "Next level" and
    "A frame index that does not rise". Depends on: T-004; installation: the pacer in HEAD. — Verified 2026-12-27: 4 tests, `pacing-host` exit 0.
- [X] T-R03G1706-050 [P] [US5] **[PACER]** (agent H) The flash count. Draft now, install at T-054.
  - Files: `PO/ExperienceTests/PhotonOrchardPacingFlashTests.swift`.
  - Work: `testAlternatingPreviewStaysWithinThreeFlashes`: the 120 frames of T-049 drawn at 128 × 128 with the beat
    running and counted with `FlashCounter`: at most 3 flashes per 8 × 8 region in any 60 frames; the largest number is
    printed.
  - Expected: 1 XCTest. Check: `sim-27-pacing` at T-058. Proves: SC-008 (iOS 27.2), counterexample 3. Depends on: T-004;
    installation: the pacer in HEAD. — Verified 2026-12-27: `testAlternatingPreviewStaysWithinThreeFlashes` is installed and prints its largest count; passed at T-058.

**Checkpoint:** all drafts exist.

## Phase 9: Install, pin and the iOS layer (lead)

- [X] T-R03G1706-051 (lead) Install the host drafts of B, C and D and run them once.
  - Files: `PO/Scene/PhotonOrchardPicking.swift`, `PO/Scene/PhotonOrchardInteraction.swift`,
    `PO/Scene/PhotonOrchardInputMap.swift`, `PO/SceneTests/PhotonOrchardInteractionTests.swift`, the fixture file.
  - Work: compare every cross reference with the frozen list first. A test that contradicts the code is decided by spec
    and contract, and the tick says why.
  - Expected: 41 tests in one suite; `PROBE` lines show 64/64 on three levels, 16/16 twice and one digest.
  - Check: `interaction-host-1`. Proves: SC-001 … SC-006 on the host. Depends on: T-011, T-021 … T-033, T-035, T-041,
    T-042, T-046 … T-048. — Verified 2026-12-27: 41 tests, `interaction-host-1` exit 0; 64/64 on three levels, 16/16 twice, refusals 10/10, 14/14 pinned prisms; digest 242a4c44…09ae, equal to the independent prediction.
- [X] T-R03G1706-052 (lead) Pin the digest, run the scene bundle, commit.
  - Files: `PO/SceneTests/PhotonOrchardInteractionTests.swift` (the literal); `contracts/interaction.md` and
    `data-model.md` where an implemented name differs.
  - Work: the RECORD rule. Then one interaction commit: the files of T-051, the documents, the ticks.
  - Expected: three runs, one digest. `host-scene-all`: the recorded scene tests (71 at R03-G17-05's last record), 41
    and 8, so 120; the look digest and the five scene digests unchanged. No pacing test is among them unless T-054 came
    first (then 124).
  - Check: `interaction-host-2`, `interaction-host-3`, `host-scene-all`. Proves: SC-006, FR-010. Depends on: T-035,
    T-051. — Verified 2026-12-27: runs 1 and 2 gave the same digest, the pin was written, run 3 asserts it (exit 0 three times). `host-scene-all` exit 0: 120 tests in 8 suites, 150 s; no pacing test among them.
- [X] T-R03G1706-053 (lead) Install the iOS layer of F, G and H, scan, commit; not pushed before T-055.
  - Files: `PO/Experience/PhotonOrchardShaders.swift`, `PhotonOrchardLitDrawing.swift`,
    `PhotonOrchardGeometryDrawing.swift` and `PhotonOrchardInputView.swift` beside it;
    `PO/ExperienceTests/PhotonOrchardInputTests.swift`, `PhotonOrchardHighlightParityTests.swift` beside it.
  - Work: read F's diff: no program text of classes 0 … 8 changes. Read that every test seam stands inside its `#if`,
    because only CI builds these files in Release. Before the scan remove the game's build folders in
    `.build-typecheck`.
  - Expected: no slow expression in a host-compiled file of this gate, with the number of new objects read. The
    scan and `release-build` compile for the Mac, so everything inside `#if os(iOS)` is first compiled by `sim-build-27`
    (T-055); the scene target builds in Release; `no-vc-copy` lists its file.
  - The commit is not pushed here but after the first exit 0 of T-055: a broken iOS commit must not reach `main`.
  - Check: `type-check-scan`, `release-build`, `no-vc-copy`. Proves: FR-006, §Portability. Depends on: T-036 … T-040,
    T-043, T-044, T-045, T-052. — Verified 2026-12-27: `type-check-scan` exit 0, 74 new objects, no slow expression of the game; `release-build` exit 0; `no-vc-copy` exit 0 and lists `PhotonOrchardShaders.swift`. Pushed only after `sim-build-27`.
- [X] T-R03G1706-054 **[PACER]** (lead) Install the two pacing files and run the host part.
  - Files: those of T-049 and T-050. The lead reads `git log -1 -- Packages/VisualCore/Sources/VisualCoreParameters` and
    compares the installed `DrawnStatePacer` with contract L1 first.
  - Expected: 4 tests. Its own commit, when it comes after T-053.
  - Check: `pacing-host`. Proves: FR-011, SC-008 (host). Depends on: T-052, T-049, T-050, **`DrawnStatePacer` in HEAD**. — Verified 2026-12-27: `DrawnStatePacer` in HEAD since ba0c2c24f, equal to contract L1; `pacing-host` exit 0, 4 tests.

## Phase 10: Evidence on iOS 27.2 (lead)

One pass on the iOS 27.2 phone from `<export>` (plan §Simulator route). iOS 26.5 belongs to X-R03-G17.

- [X] T-R03G1706-055 (lead) Export the commit, build cold, prove that the recorded picture did not move, push.
  - Files: none. Work: export HEAD, clone the ANGLE frameworks into it, leave the stills switch **unset**; read the
    exported commit before each row.
  - Expected: `sim-build-27` prints `TEST BUILD SUCCEEDED`. `sim-27-lit`: 23 XCTests (16 and 7); the five lit digests
    equal `docs/apps/photon-orchard/stills-lit/ios27/SHA256SUMS`. If the build reaches 540 s, `sim-build-27-r2` goes on
    in the same folder. A compile error is fixed, committed, exported again and built as the next `-rN`. The push
    follows the first exit 0.
  - Check: `sim-build-27`, `sim-27-lit`. Proves: FR-005, FR-006, SC-007 (last bullet). Depends on: T-053. — Verified 2026-12-27: `sim-build-27` TEST BUILD SUCCEEDED, pushed after it; `sim-27-lit` exit 0, 23 XCTests, the recorded pictures unchanged; `sim-build-27-r2` after the test fix.
- [X] T-R03G1706-056 (lead) Transcripts, view, camera order, parity and stills.
  - Files: none. Work: create the export's `stills-input/ios27` folder and set the switch to it in the shell of this row
    only; unset it afterwards.
  - Expected: 41 tests in the scene bundle and 17 XCTests (10 and 7). Every interaction `PROBE` line equals
    `interaction-host-3`'s, the digest included; parity at most 2/255; at most 25 uniform vectors; nine files written; 0
    leaks. A failed run stays on record; its cause is found before `-r2`.
  - Check: `sim-27`. Proves: FR-005 … FR-008, FR-010, SC-001 … SC-007. Depends on: T-055. — Verified 2026-12-27: `sim-27` exit 65 with 16 of 17 (see T-044), `sim-27-r2` exit 0: 41 tests and 17 XCTests; the digest and all `PROBE` lines equal the host; parity at most 1/255; nine files.
- [X] T-R03G1706-057 (lead) The nine stills.
  - Files: `docs/apps/photon-orchard/stills-input/ios27/` (nine PNGs and `SHA256SUMS`).
  - Work: copy by name before the export is refreshed, write the sums with `shasum -a 256`, look at each picture and
    write one sentence per picture into `research.md`: the selected object must be found at once without reading colour.
    Stills commit.
  - Expected: 9 stills, largest difference 0/255, `SHA256SUMS: ok (9 stills)`; the recorded stills untouched.
  - Check: `stills-copy-equal`, `lit-stills-unchanged`. Proves: FR-012, SC-007. Depends on: T-056. — Verified 2026-12-27: `stills-copy-equal` exit 0, 9 stills, difference 0; `lit-stills-unchanged` prints nothing; each picture looked at, notes in research D5.
- [X] T-R03G1706-058 **[PACER]** (lead) The flash count on iOS 27.2.
  - Files: none. Work: when T-054 was ready before T-055, this row runs from the same build. Otherwise refresh the
    export with T-054's commit, build as `sim-build-27-rN` and run only this row, with the switch unset.
  - Expected: 1 XCTest; at most 3 flashes. Check: `sim-27-pacing`. Proves: FR-011, SC-008. Depends on: T-054, T-055. — Verified 2026-12-27: `sim-build-27-r3` and `sim-27-pacing` exit 0 on a fresh export: 1 XCTest, largest count 3 flashes in any 60 frames (limit 3), region swing 0.59, so the count is not empty.

## Phase 11: Polish and close (lead)

- [X] T-R03G1706-059 (lead) Declarations and their documentation.
  - Files: `contracts/interaction.md` (the count).
  - Expected: 0 undocumented. The difference to the count of T-001 is listed line by line, and every new name stands in
    a contract. Equal text in one folder counts once, so the number can be smaller than the contract's declarations.
  - Check: `documented-decls`, `documented-api-po-scene`, `documented-api-po-experience`. Proves: FR-012. Depends on:
    T-053. — Verified 2026-12-27: `documented-decls` 523 declarations after 424, 0 undocumented, none lost; the 99 new lines read against the contract, which gained the three members every input view has; both `documented-api` rows exit 0.
- [ ] T-R03G1706-060 (lead) CI group mirrors, each alone, on the final tree.
  - Files: `.github/workflows/ci.yml` and `docs/automatedtesting.md` only by the lines of plan §CI groups.
  - Work: read both filters again in `ci.yml`. Group a holds three of the repaired games. Above 432 s group a is
    measured once more on an idle machine and the value written down; above 459 s Photon Orchard moves to a new group
    with the next free letter before the push. Tests are never shortened to fit.
  - Expected: exit 0 twice; the times are read from the records (about 370 s and 104 s estimated).
  - Check: `ci-mirror-a`, `ci-mirror-f`. Proves: §Exit gates. Depends on: T-020, T-057; T-054 when it is there (else the
    mirror of group a is repeated after it as `-r2`).
- [ ] T-R03G1706-061 (lead) README and testing document.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: the R03-G17 row and the date; the testing entry with commands, counts as the logs print them, the pin rule,
    the repair of the recorded twist games and the lesson that a command must end a sweep. `README.md` is staged as a
    blob of HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git hash-object -w`, `git
    update-index --cacheinfo`), then a plain `git commit`; the working tree holds a foreign hunk today.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs`, `autocreator`. Proves: CLAUDE.md rules 16 and 17. Depends on: T-060.
- [ ] T-R03G1706-062 (lead) The script tests, alone and one after the other.
  - Files: none. Expected: OK three times with their counts, each with `--timeout 900`.
  - Check: `script-tests-a`, `script-tests-b`, `script-tests-c`. Proves: §Exit gates. Depends on: T-061.
- [ ] T-R03G1706-063 (lead) Read CI; never wait for it.
  - Files: none. Expected: the state as printed. While the pushed head has no finished run the tick says "CI read
    deferred" with the run id and claims no green run. A real failure is fixed before the next gate; a capacity cancel
    is rerun with `gh run rerun --failed`.
  - Check: `ci-read`. Proves: §Exit gates. Depends on: T-062.
- [ ] T-R03G1706-064 (lead) Reconcile the documents and write the hand-over into this file.
  - Files: the spec directory.
  - Work: "proposal" and "nothing is built" go where a thing exists; measured figures replace "(model)"; deviations
    become dated amendments. `git show --stat` of the gate's commits names no `project.yml`, registration, scheme,
    entitlement, `Vendor/angle` or `External/projectm-ios` path. The hand-over names gate and duty:
    - R03-G17-07: the colour-free clue of a prism's shift, onboarding;
    - R03-G17-08: the core's `qualityTiers` equals the four looks, with a package test;
    - R03-G17-10: the cues, the 44-point buttons, one pacer kept over a level change, the frame index at 60 per second,
      the drawn snapshot for the input view, Increase Contrast;
    - X-R03-G17: the same classes on iOS 26.5 and the still comparison of at most 2/255;
    - device campaign: touch latency, finger reach, VoiceOver and keyboards, as prepared rows behind `guard-device`.
  - Expected: each line names its gate; `docs-r2` exits 0. Check: `docs-r2`. Proves: §Handed on. Depends on: T-063.
- [ ] T-R03G1706-065 (lead) Converge until nothing is appended.
  - Files: this file and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. An
    edit in `PO/Scene` or `PO/SceneTests` repeats the pin run; one in a file the simulator compiles refreshes the
    export, builds and repeats its rows; one in VisualCore repeats T-010 and T-011.
  - Expected: a last round with nothing appended. Rounds may run before the pacer lands; the last one runs after T-058.
  - Check: the rows that the appended tasks name. Proves: every FR and SC. Depends on: T-064; the last round: T-058.
- [ ] T-R03G1706-066 **[PACER]** (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record, except the two that must fail; no pin is "RECORD"; no argv names a physical
    destination or an absolute path. `planning_index.py build` if the index is stale, then `catalog` last. Then `seal`,
    `record --result pass`, the README row "R03-G17-06 pass" with its date, the pre-push scan read, the push and
    `migration_ledger.py next`.
  - Expected: the ledger shows R03-G17-06 pass and names the next gate. The failed attempts are listed by name.
  - Check: `catalog`. Proves: every FR and SC. Depends on: T-020, T-058, T-065. SC-008 is a success criterion, so the
    gate is not recorded without the pacer.

## Run-check rows

The rows of plan.md §Run-checks with the task that runs them. `\|` in a cell is `|` inside one argument. `<base>`,
`<export>` and `<clone>`: §Conventions.

| Name | Task | Argv |
|---|---|---|
| `baseline` | T-001 | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/ExperiencesRound03/Package.swift Packages/ExperiencesRound03/PrismSymphony Packages/ExperiencesRound03/PhasePrism Packages/ExperiencesRound03/PolarWaveglass Packages/ExperiencesRound03/BesselFountain Packages/ExperiencesRound03/HarmonicArchipelago Packages/ExperiencesRound03/GradientLocksmith Packages/ExperiencesRound03/RippleClockwork Packages/ExperiencesRound03/HarmonicHelix Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources docs/api` |
| `api-before` | T-001 | `python3 scripts/check_public_api.py` |
| `documented-decls-before` | T-001 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1706-po-api-before.txt --update` |
| `host-build` | T-002 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| `probe` | T-003 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardInputPlanProbe` |
| `baseline-2` | T-008 | `git diff --exit-code --stat <base> HEAD -- Packages/ExperiencesRound03/PhotonOrchard Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources Packages/VisualCore/Tests/VisualCoreScenesTests docs/api ':(exclude)Packages/ExperiencesRound03/PhotonOrchard/SceneTests/Fixtures'` |
| `visualcore-lift` | T-008 | `timeout 540 swift test --package-path Packages/VisualCore --filter 'PickableSlicesTests\|TwistInputSettingsTests\|MeshMergedOrFirstTests\|TwistControlSessionTests'` |
| `type-check-scan-vc` | T-008 | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `cv-undo-red` (must fail) | T-009 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease` |
| `cv-adopt-host` | T-009 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInteractionTests` |
| `cv-pins` | T-009 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsInteractionTests.swift 48 48` |
| `cv-no-copy` | T-009 | `git grep --no-index -L -F -e "struct VaultInputSettings" -e "enum VaultInputError" -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsInputMap.swift` |
| `cv-no-copy-picking` | T-009 | `git grep --no-index -L -F -e "func blockerMesh" -e "mesh.subMesh(triangles: slice" -e "PickShape.codedMesh(coded" -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsPicking.swift` |
| `api-update` | T-010 | `python3 scripts/check_public_api.py --update` |
| `api` | T-010 | `python3 scripts/check_public_api.py` |
| `documented-api-scenes` | T-010 | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` |
| `documented-api-cv-scene` | T-010 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Scene` |
| `reference-1` | T-011 | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2-x` | T-011 | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `visualcore-tests` | T-011 | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` |
| `repair-red` (must fail) | T-020 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease` |
| `repair-green` | T-020 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter undoDuringASweepSendsNoTurnOnRelease` |
| `repair-scenes-1` | T-020 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelixSceneTests\|PrismSymphonySceneTests\|RippleClockworkSceneTests'` |
| `repair-scenes-2` | T-020 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrismSceneTests\|PolarWaveglassSceneTests'` |
| `repair-scenes-3` | T-020 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountainSceneTests\|HarmonicArchipelagoSceneTests\|GradientLocksmithSceneTests'` |
| `repair-pin-prism-symphony` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyInteractionTests.swift 51 51` |
| `repair-pin-phase-prism` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismInteractionTests.swift 88 88` |
| `repair-pin-polar-waveglass` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassInteractionTests.swift 86 86` |
| `repair-pin-bessel-fountain` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainInteractionTests.swift 85 85` |
| `repair-pin-harmonic-archipelago` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoInteractionTests.swift 105 105` |
| `repair-pin-gradient-locksmith` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithInteractionTests.swift 109 109` |
| `repair-pin-ripple-clockwork` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkInteractionTests.swift 50 50` |
| `repair-pin-harmonic-helix` | T-020 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/HarmonicHelix/SceneTests/HarmonicHelixInteractionTests.swift 40 40` |
| `repair-manifest-write-<game>` (8) | T-020 | `python3 scripts/check_package_manifest.py --experience <id> --write`, `<id>` in turn `r03-g03.prism-symphony`, `r03-g08.phase-prism`, `r03-g09.polar-waveglass`, `r03-g07.bessel-fountain`, `r03-g04.harmonic-archipelago`, `r03-g06.gradient-locksmith`, `r03-g02.ripple-clockwork`, `r03-g01.harmonic-helix` |
| `repair-manifest-<game>` (8) | T-020 | `python3 scripts/check_package_manifest.py --experience <id>`, the same eight ids |
| `look-twin` | T-035 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardHighlightTwinTests` |
| `look-pin` | T-035 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLookPinTests` |
| `scene-pin-lines` | T-035 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` |
| `interaction-host-1` | T-051 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardInteractionTests` |
| `interaction-host-2`, `-3` | T-052 | the argv of `interaction-host-1` |
| `host-scene-all` | T-052 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` |
| `type-check-scan` | T-053 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| `release-build` | T-053 | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target PhotonOrchardScene` |
| `no-vc-copy` | T-053 | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift` |
| `pacing-host` [PACER] | T-054 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPacingTests` |
| `sim-build-27` | T-055 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` |
| `sim-27-lit` | T-055 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardLitStillTests PhotonOrchardExperienceTests/PhotonOrchardLookParityTests --result-name r03g1706-sim-27-lit` |
| `sim-27` | T-056 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardSceneTests/PhotonOrchardInteractionTests PhotonOrchardExperienceTests/PhotonOrchardInputTests PhotonOrchardExperienceTests/PhotonOrchardHighlightParityTests --result-name r03g1706-sim-27` (switch in the shell) |
| `stills-copy-equal` | T-057 | `python3 scripts/compare_stills.py --a docs/apps/photon-orchard/stills-input/ios27 --b <export>/docs/apps/photon-orchard/stills-input/ios27 --ids po-001-prism po-001-fruit po-001-preview po-041-prism po-041-fruit po-041-preview po-081-prism po-081-fruit po-081-preview --limit 0` |
| `lit-stills-unchanged` | T-057 | `git diff --exit-code --stat <base> -- docs/apps/photon-orchard/stills docs/apps/photon-orchard/stills-lit` |
| `sim-27-pacing` [PACER] | T-058 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardPacingFlashTests --result-name r03g1706-sim-27-pacing` |
| `documented-decls` | T-059 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1706-po-api.txt --update` |
| `documented-api-po-scene` | T-059 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhotonOrchard/Scene` |
| `documented-api-po-experience` | T-059 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhotonOrchard/Experience` |
| `ci-mirror-a` | T-060 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|SnowflakeFoundry\|GeodeLocksmith'` |
| `ci-mirror-f` | T-060 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults` |
| `docs`, `docs-r2` | T-061, T-064 | `python3 scripts/validate_docs.py` |
| `autocreator` | T-061 | `python3 scripts/validate_autocreator.py` |
| `script-tests-a` | T-062 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` |
| `script-tests-b` | T-062 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` |
| `script-tests-c` | T-062 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` |
| `ci-read` | T-063 | `gh run list --workflow ci.yml --branch main --limit 3` |
| `catalog` | T-066 | `python3 scripts/build_catalog.py --check` |

## Dependencies

- T-001 → T-002 → T-003. T-001 → T-004 → every agent. T-003 → `commitTexts` of T-046 (the lost-only level).
- **VisualCore commit:** T-005, T-006, T-007 → T-008 → T-009 → T-010 → T-011.
- **Repair commit:** T-004 → T-012 → T-013 … T-019, T-067 (drafts) → T-020, which also needs T-010, and T-011 for its
  push.
  Only T-060 and T-066 wait for it.
- **Host chains:** B: T-023 → T-025 → T-028 → T-033 → T-047. C: T-022 → T-032 → T-042 → T-048. D: T-021 → T-024 → T-026
  → T-027 → T-029 → T-030 → T-031 → T-041 → T-046 → T-049. `[P]` means parallel to other agents, never to the same
  agent's tasks.
- **Highlight:** T-034 → T-035 (after T-011); T-036 → T-037. **iOS drafts:** F, G and H start after T-004.
- **Installs:** T-011 → T-035 → T-051 → T-052 → T-053 → T-055 → T-056 → T-057 → T-059 → T-060 → T-061 → T-062 → T-063 →
  T-064 → T-065 → T-066. T-020 stands between any two of them after T-010, while no other build runs.
- **Pacer:** T-049 and T-050 (drafts, now) → T-054 → T-058 → last round of T-065 → T-066.
- **Stories:** US1 has no story before it. US2 needs US1's controller. US3 needs US1's picking and controller. US4 needs
  US3's readings. US5 needs US1's controller and US4's command path. Each story's drafts are complete on their own.

## Parallel groups

| Group | When | Agents and first tasks |
|---|---|---|
| 1 | after T-004, one message | A T-005 … T-007; B T-023; C T-022; D T-021; E T-034; F T-036; G T-043; H T-012's rule, then T-013 … T-019, T-067 |
| 2 | their chains go on without waiting | B T-025, T-028, T-033, T-047; C T-032, T-042, T-048; D the rest of its chain; F T-037; H T-038, T-039, T-040, T-044, T-045, T-050 |
| 3 | while agents draft | the lead: T-002, T-003, then the VisualCore window T-008 … T-011 |
| 4 | after T-010 | the lead: T-020 and T-035, one after the other |

- The eight repair drafts touch sixteen different files. If H is the bottleneck, the lead may give T-013 … T-019, T-067
  to two
  agents; one writer per file still holds, and at most ten agents run at once.
- Always alone: every `swift build` and `swift test`, each mirror, each reference chunk, every simulator run and every
  script-test run.

## Implementation strategy

- **MVP:** phases 1 and 2, then US1: a sweep previews and applies one turn, proven by the 16 touch transcripts. The
  VisualCore commit and the repair commit are each shippable alone, and the repair helps players of recorded games at
  once.
- **Increments:** US2 (pinned answers), US3 (readings, depth, camera, highlight), US4 (keys, VoiceOver, view), US5
  (refusals, spacing), then the evidence.
- **Without the pacer** everything up to T-064 closes; only the installation of T-049 and T-050 (T-054), T-058, the last
  converge round and T-066 stay open. Work then goes on with the next gate.
- The gate is recorded only with all five stories and SC-008.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-001 pure controller on the shared flow | T-021, T-024, T-025, T-051 |
| FR-002 one pick, nearest in depth, drawn snapshot | T-003, T-021, T-023, T-029, T-030 |
| FR-003 twist ±1, preview, one action | T-023 … T-025 |
| FR-004 readings | T-031 … T-033 |
| FR-005 orbit, pinch, reset, drawing camera, order | T-029, T-033, T-037, T-038, T-045, T-055 |
| FR-006 selection, highlight, bit-identity, nothing persisted | T-022, T-025, T-031, T-033 … T-037, T-039, T-040, T-055 |
| FR-007 keys and commands; a command ends a sweep | T-007, T-024, T-027, T-041 … T-044 |
| FR-008 elements and actions | T-027, T-041 … T-044, T-045 |
| FR-009 refusals | T-026, T-027, T-028, T-046 … T-048 |
| FR-010 equal cost, deterministic replay | T-024, T-025, T-041, T-046, T-052, T-056 |
| FR-011 10 frames between drawn changes | T-046, T-047, T-049, T-054, T-058 |
| FR-012 lifts, adoption, repair, reference, real stills | T-005 … T-020, T-040, T-057, T-059 |

| Success criterion | Tasks |
|---|---|
| SC-001 16 of 16, and 6 more | T-003, T-024, T-051, T-056 |
| SC-002 64 of 64 on three levels, three stacked points | T-003, T-030, T-051, T-056 |
| SC-003 camera 6 of 6, exact reset, order | T-029, T-037, T-038, T-051, T-056 |
| SC-004 parity 16 of 16 twice, elements, state words | T-031, T-041, T-044, T-051, T-056 |
| SC-005 10 of 10 refusals | T-026, T-046, T-051 |
| SC-006 replay, pin, adopters' pins | T-009, T-011, T-013 … T-020, T-035, T-046, T-052, T-056 |
| SC-007 rise, hue, parity, lit stills, nine PNGs | T-034 … T-036, T-039, T-040, T-055 … T-057 |
| SC-008 spacing and flashes | T-049, T-050, T-054, T-058 |

| Scenario | Tasks | | Scenario | Tasks |
|---|---|---|---|---|
| US1-1 pending and preview | T-024 | | US4-1 arrow keys | T-041, T-042 |
| US1-2 one turn on release | T-024, T-025 | | US4-2 adjustment, pinned too | T-027, T-041, T-044 |
| US1-3 clockwise is −1 | T-024 | | US4-3 undo, redo, restart, check | T-041, T-044 |
| US1-4 long and returned sweep | T-024 | | US4-4 next prism, then turn forward | T-041 |
| US1-5 drift | T-024 | | US5-1 budget spent | T-046 |
| US2-1 drag on a pinned prism | T-026, T-028 | | US5-2 nothing to undo | T-046 |
| US2-2 tap on a pinned prism | T-026, T-031 | | US5-3 never retried | T-046, T-047 |
| US3-1 prism before lantern | T-030 | | US5-4 ended level | T-026, T-027, T-046 |
| US3-2 orbit, pinch, reset | T-029, T-038, T-045 | | US5-5 trembling finger | T-049, T-050, T-058 |
| US3-3 beam before a prism | T-030 | | US3-4 empty tap clears | T-031 |

| Edge case or counterexample | Tasks |
|---|---|
| Second finger; touch cancelled | T-024 |
| A command during a sweep or a resting press | T-007, T-009, T-013 … T-020, T-024, T-042 |
| Direction wrap | T-024 (po-041 minus, po-081 plus, `previewIsTurned`) |
| Long sweep | T-024 |
| A turn that changes nothing visible in the fruits | T-024 (po-021 plus: accepted, one move) |
| View from another side | T-003, T-024 (opposite) |
| Finger down within 8 points of the centre | T-024 (screen) |
| Ground | T-030, T-031 |
| Leaves | T-030, T-031 |
| A part whose codes failed | T-021, T-040 |
| A leaf part that cannot be cut | T-021 |
| A failed commit | T-046 |
| Next level | T-031, T-046, T-049 |
| A frame index that does not rise | T-049 |
| Resize during a gesture | T-024 |
| The lit drawing fell back | T-038, T-040 |
| Stale tick | T-046 |
| Counterexamples 1 and 2 | T-030 |
| Counterexample 3 | T-049, T-050, T-058 |
| Impossible states | T-024, T-026, T-029, T-030, T-046, T-049 |

## Measured results (2026-12-27)

| Criterion | Measured | Record |
|---|---|---|
| SC-001, 003 … 006 | 41 controller tests; refusals 10 of 10; digest `242a4c44…09ae` on the host, in the Python model and on iOS 27.2 | `interaction-host-1` … `-3`, `sim-27-r2` |
| SC-002 | 64 of 64 points on three levels, 16 of 16 twice | `interaction-host-1` |
| SC-007 | parity at most 1/255 in ten classes; rises: prism 0.0939 … 0.0948, fruit 0.2647 … 0.2826; at most 22 active uniform vectors in a variant (limit 25); the older lit stills unchanged | `sim-27-r2`, `sim-27-lit`, `lit-stills-unchanged` |
| SC-008 | at most 3 flashes in any 60 frames (limit 3); swing of the counted region 0.59 | `pacing-host`, `sim-27-pacing` |

Deviations from the plan, all in the documents they concern: near-grey roles of a filmed body are judged by the final
colour (research D5); the contract gained the three members that every input view has; an element test counts only the
vertices that the triangles of a cut fruit use (T-044).

## Hand-over

- **R03-G17-07**: a clue for a prism's shift that needs no colour; onboarding.
- **R03-G17-08**: `qualityTiers` of the core equals the four looks, with a package test.
- **R03-G17-10**: the cues; the 44-point step buttons; one pacer kept over a level change, which swaps drawing and level
  only when it returns the new level; the frame index at 60 per second, also on a 120 Hz display; the drawn snapshot for
  the input view; Increase Contrast.
- **Flat fallback, for R03-G17-10** (found at the checklist of R03-G20-06, 2026-12-27): the caller asks the pacer
  as under Reduce Motion as soon as the drawing reports a `fallbackReason`. The flat drawing cannot blend, so a step
  would jump at a frame that the pacer does not count.
- **X-R03-G17**: the same classes on iOS 26.5 and the nine stills within 2/255.
- **Device campaign**, prepared rows behind `guard-device`: touch latency, finger reach, VoiceOver, hardware keyboards.
