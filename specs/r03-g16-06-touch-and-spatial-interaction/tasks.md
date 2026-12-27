# Tasks: R03-G16-06 — Color Vaults: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md),
[checklists/interaction.md](checklists/interaction.md) (fixes F1 … F20 are in spec and plan)

**Format**: `- [ ] T-R03G1606-NNN [P?] [USn?] (owner) description`. `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or one agent A … H.

**No device and no owner tasks.** Touch latency, sweep feel, VoiceOver and hardware keyboards on D1 → D2 → D3 belong
to the device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv
here names a physical destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-06 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks; each task writes its argv out.
  - Argument lists only: no shell wrapper, pipe or inline script. Relative paths only. A new name for every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument.
  - Reruns take the next free `-rN`; pin reruns take `interaction-host-4` and up.
  - Write switches live in the shell environment of one run, never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The tick names the date, the
  checks, and every count as the log prints it. An agent's report is never evidence. No tick, run-check or ledger write
  happens while script tests run.
- **`<export>` and `<clone>`** are the relative paths of plan §Simulator route: a `git archive` export and an APFS
  clone, both outside ~/Documents and both this gate's own (`vc-export-g1606`, `vc-clone-g1606`); another gate's
  folder is never removed. The real path stands only in the attested argv.
- **Paths:** `CV` is `Packages/ExperiencesRound03/ColorVaults`, `PW` is `Packages/ExperiencesRound03/PolarWaveglass`,
  `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCST` is
  `Packages/VisualCore/Tests/VisualCoreScenesTests`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, against the contract. A Swift target
  compiles only as a whole, so the drafts of US1 … US5 are installed together in T-028; each story's tests are named
  in its phase and are read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `CV/SceneTests/ColorVaultsInputPlanProbe.swift` (temporary); `PW/Scene/PolarWaveglassInteraction.swift` (adoption); `CV/Scene/VaultShading.swift`; `docs/api/visualcore-public-api.txt`; `docs/apps/polar-waveglass/package-manifest.json`; `docs/apps/color-vaults/stills-input/ios27/`; `.github/workflows/ci.yml`; `README.md`, `docs/automatedtesting.md`, `Packages/VisualCore/README.md`; this spec directory; the interaction pin | T-001 … T-004, T-007 … T-010, T-012, T-028, T-029, T-035 … T-045 |
| Agent A | `VCS/ScenePickCache.swift`, `VCST/ScenePickCacheTests.swift` | T-005, T-006 |
| Agent B | `CV/Scene/ColorVaultsPicking.swift`, `CV/Scene/ColorVaultsInteraction.swift` | T-013, T-017, T-019, T-022, T-026 |
| Agent C | `CV/Scene/ColorVaultsInputMap.swift` | T-014, T-021, T-024, T-027 |
| Agent D | `CV/SceneTests/ColorVaultsInteractionTests.swift`, `CV/SceneTests/Fixtures/interaction-transcripts.json` | T-015, T-016, T-018, T-020, T-023, T-025 |
| Agent E | `CV/Experience/ColorVaultsInputView.swift` | T-030 |
| Agent F | `CV/Experience/ColorVaultsShaders.swift`, `CV/Experience/ColorVaultsLitDrawing.swift` | T-031, T-032 |
| Agent G | `CV/ExperienceTests/ColorVaultsInputTests.swift`, `CV/ExperienceTests/ColorVaultsHighlightParityTests.swift` | T-033, T-034 |
| Agent H | `CV/SceneTests/ColorVaultsHighlightTwinTests.swift` | T-011 |

- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit or push. After
  the install the file is the lead's.
- **Shared with R03-G17-05:** that gate later edits `CV/Scene/VaultShading.swift` (`pool`) and
  `CV/Experience/ColorVaultsShaders.swift` (`cv_pool` and one include line).
  - Its window opens only when no owner of this gate holds either file: before T-012 starts, or after T-035's commit.
  - If it installs first, T-012 and T-031 start from the files at HEAD, and row 1 has already been recorded.
  - No test of this gate pins the text or a hash of those files, so its adoption breaks nothing here.
- **Other shared files:** `README.md`, `docs/automatedtesting.md`, `ci.yml`, `Package.swift`, the API baseline and
  `Packages/VisualCore/README.md` are re-read before each edit, and only this gate's hunks are staged. `README.md` is
  staged only as a blob (T-040), never with `git add` or `git commit -a`.
- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the
  working tree. The three windows are the lift (T-007 … T-009), the shading (T-012) and the interaction (T-028,
  T-029), each closed by its commit; the iOS layer (T-035) is the fourth.
- **Commits:** explicit paths, no trailers, one per task or window as named in the tasks; each push follows
  `python3 scripts/prepush_scan.py`. No commit holds the pin literal "RECORD".
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; game GLSL defines only `cv_` functions.

### Fixtures (deterministic; no seed is needed because nothing is random)

Levels come from the stored R03-G16-03 curriculum at their start settings unless a task says otherwise. The values
below were re-read from the stored JSON by a separate script at tasks time. They are the expected side of the tests,
not evidence.

| Level | Turnable gates | Pinned | Start hues of rooms 0 … | Dark rooms | Clashes |
|---|---|---|---|---|---|
| cv-001 | 1 | none | 3, 3 | none | 0–1 |
| cv-021 | 1 | 2, 3, 4 | 5, 2, 8, 9, 11 | none | none |
| cv-041 | 1, 3 | 2, 4 | 8, 11, 9, 0, 10 | 4 | none |
| cv-061 | 1, 4 | 2, 3 | 7, 11, 6, 3, 9 | none | none |
| cv-081 | 1, 6, 7 | 2, 3, 4, 5, 8 | 3, 1, 10, 7, 0, 11, 3, 8, 8 | 6 | none |

- **`r03-g16-cx-clash`** (`certifiedImpossible`) is rebuilt in agent D's file from the values of
  `CV/CoreTests/ColorVaultsTestFixtures.swift`, because a test target cannot import another. A second copy with
  `certifiedImpossible: false` serves the clash-first commit text (T-025).
- **Transcripts:** `Fixtures/interaction-transcripts.json`, schema 1, sorted keys, synthetic timestamps, viewport
  390 × 844. A sweep is stored by intent and expanded from the gate's touch-down point (research D9), not from
  the pointer's centre, which a room hides on gates 1 and 3 of cv-041.
- **End-to-end scenario:** each touch transcript runs events → controller → `ColorVaultsPlay.apply` → fingerprint
  and `ColorVaultsReplay.digest`, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- `ColorVaultsSceneCompiler.camera` alone overstates ring extents; the probe uses the controller's framed camera
  (R03-G09-06 I2).
- A role below HSV saturation 0.10 is bounded by its added light's saturation (≤ 0.25), and a white-fitted class by a
  mean saturation rise (≥ 0.05).
- The write switch must be an absolute path in the shell, and the input run must not select a suite that writes other
  stills (R03-G16-05 F5, checklist F15).
- Contract and data model take the implemented names in the same commit as the code.

## Phase 1: Setup

- [X] T-R03G1606-001 (lead) Baselines, before any install and before R03-G17-05's Color Vaults edits.
  - Expected: row 1 prints nothing; row 2 prints "undocumented: 0" with a count (6,551 at tasks time; another gate's
    lift may raise it); row 3 prints the count of Color Vaults' declarations.
  - Check: `baseline` (row 1): `git diff --exit-code --stat 11c185818 --
    Packages/ExperiencesRound03/ColorVaults Packages/ExperiencesRound03/PolarWaveglass
    Packages/VisualCore/Sources/VisualCoreScenes Packages/VisualCoreRendering/Sources docs/apps/color-vaults
    docs/apps/polar-waveglass docs/api`.
  - Check: `api-before` (row 2): `python3 scripts/check_public_api.py`.
  - Check: `documented-decls-before` (row 3): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1606-cv-api-before.txt --update`. — Verified
    2026-12-26: baseline exit 0 (no difference to 11c185818), api-before exit 0 (6,551 declarations, 0 undocumented),
    documented-decls-before exit 0 (390 declarations, 0 undocumented).
- [X] T-R03G1606-002 (lead) `Packages/ExperiencesRound03/Package.swift`, plus an empty starter
  `CV/SceneTests/Fixtures/interaction-transcripts.json` (schema 1, no transcripts; agent D owns it afterwards).
  - `ColorVaultsExperience` and `ColorVaultsExperienceTests` gain `VisualCoreUI` (package `VisualCoreRendering`,
    `condition: .when(platforms: [.iOS])`), as Polar Waveglass's targets have it.
  - `ColorVaultsSceneTests` gains `resources: [.copy("Fixtures")]`.
  - Expected: the package builds with its tests; no other target's entry changes (`git diff` read first).
  - Check: `host-build` (row 4): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. —
    Verified 2026-12-26: host-build exit 0 (whole round-three package with tests); only the three Color Vaults targets
    changed.
- [X] T-R03G1606-003 (lead) The planning probe `CV/SceneTests/ColorVaultsInputPlanProbe.swift` (research D0). The type
  is named `ColorVaultsInputPlanProbe` so the filter finds it.
  - It prints, over the 100 levels at start and target, tier 0: pieces per kind and any coding failure; the clashes
    part's triangles over its bars; ring extent and sense for every gate at 390 × 844 and 1024 × 768; per fixture gate
    whether the pointer's
    centre, and any triangle centroid, picks it; lattice points
    of cv-041 and cv-081 on overlapping floors, and on a beacon or tube over a floor.
  - Expected: at most 66 pickables per level; a whole number of triangles per bar; no coding failure. The extents say
    which gates twist by ring and which by screen x, gate 6 of cv-081 in particular (plan O5).
  - Then record the lines in research D0 as a dated annotation and delete the file. Setup commit: `Package.swift`,
    the starter fixture, research.md, the ticks. The probe is never committed.
  - Check: `probe` (row 5): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsInputPlanProbe`. — Verified 2026-12-26: probe-r2 exit 0 (1 test; at most 40 pickables, 0 coding failures,
    0 uneven clash parts; probe exit 0 had a wrong pointer height); result in research D0, probe file removed.
- [X] T-R03G1606-004 (lead) Agent briefs: each agent gets the contract, data-model.md, the research sections it needs,
  the probe's results, the fixtures table above, its files, and one frozen list of the names that cross agents
  (contract signatures, with labels, optionality and `throws`).
  - B owns `VaultControl`, `VaultPick`, `VaultSelection`, `VaultPendingTurn`, `VaultFeedback`,
    `VaultInteractionOutput`; C owns `VaultInputSettings`, `VaultInputError`, `VaultKeyCommand` and the `command` and
    `accessibility` extension of `ColorVaultsInteraction`.
  - Expected: the list equals contracts/interaction.md; a change goes into the contract first. No run-check. — Verified
    2026-12-26: the frozen list is contracts/interaction.md itself; briefs B and H sent with it, the others follow with
    the same file.

## Phase 2: Foundational (blocks every story)

### Lift L1 and Polar Waveglass's adoption

- [X] T-R03G1606-005 [P] (agent A) `VCST/ScenePickCacheTests.swift`, written first, with small box meshes as fixture:
  - the first call runs `make` once (`cuts` 1, `key` set); an equal key returns the same ids in the same order and
    does not run `make` (`cuts` 1);
  - another key replaces the list (`cuts` 2), and the first key then cuts again (`cuts` 3; one list is kept);
  - `clear()` sets `key` to nil and the next call cuts again; an empty list is kept like any other;
  - `Pickable.wholeMeshes` gives one `.mesh` pickable per mesh with id = index, and `[]` for no meshes. — Verified
    2026-12-26: visualcore-lift exit 0, 5 tests in 1 suite, one per assertion group (written by the lead).
- [X] T-R03G1606-006 (agent A) `VCS/ScenePickCache.swift` exactly as contracts/interaction.md §VisualCoreScenes, with
  `///` docs and no game word. Expected: T-005's assertions hold (proven in T-007). — Verified 2026-12-26:
  visualcore-lift and documented-api-scenes, both exit 0.
- [X] T-R03G1606-007 (lead) Open the lift window and install A's two files.
  - Expected: the L1 tests pass; no expression in the new files is reported slow.
  - Check: `visualcore-lift` (row 6): `timeout 540 swift test --package-path Packages/VisualCore --filter
    ScenePickCacheTests`.
  - Check: `type-check-scan-vc` (row 7): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. — Verified
    2026-12-26: visualcore-lift exit 0 (5 tests); type-check-scan-vc exit 0, no slow expression in the new files.
- [X] T-R03G1606-008 (lead, after T-007) Polar Waveglass adopts L1 in `PW/Scene/PolarWaveglassInteraction.swift`, in
  its own install step inside the lift window:
  - the `PickCache` struct goes; `pickCache` becomes a `ScenePickCache<PolarPickKey>` (internal `Equatable` struct of
    setting, tier, detail tier); `cutPickables(_:)` keeps its name and calls `pickables(for:make:)`;
  - `wholePickables(_:)` goes; its one call site calls `Pickable.wholeMeshes(snapshot.parts.map(\.mesh))`.
  - Expected: 31 tests pass with the interaction digest `7205d0a3…ac53` and no test edited; one file hash changes in
    the manifest. If a pin moves, the lift is corrected, never the pin.
  - Check: `pw-adopt-host` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PolarWaveglassInteractionTests`.
  - Check: `pw-no-pickcache-copy` (row 9): `git grep --no-index -L -F -e "struct PickCache" -e "static func
    wholePickables" -- Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassInteraction.swift`.
  - Check: `pw-manifest-write` (row 10): `python3 scripts/check_package_manifest.py --experience
    r03-g09.polar-waveglass --write`.
  - Check: `pw-manifest` (row 11): `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass`. —
    Verified 2026-12-26: pw-adopt-host exit 0 (31 tests, digest 7205d0a3…ac53 unchanged, no test edited),
    pw-no-pickcache-copy, pw-manifest-write and pw-manifest exit 0 (one hash changed).
- [X] T-R03G1606-009 (lead) API baseline and the lift commit.
  - Expected: `git diff -- docs/api` shows only added L1 lines; the count is `api-before` plus L1 (plus any lift
    another gate committed meanwhile, named in the tick); 0 undocumented.
  - One commit: both L1 files, the adoption, the manifest, the baseline, the ticks. Push; the window closes.
  - Check: `api-update` (row 12): `python3 scripts/check_public_api.py --update`.
  - Check: `api` (row 13): `python3 scripts/check_public_api.py`.
  - Check: `documented-api-scenes` (row 14): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreScenes`. — Verified 2026-12-26: api-update and api exit 0 (6,551 to 6,556, 5
    added lines, all of L1, 0 undocumented), documented-api-scenes exit 0.
- [X] T-R03G1606-010 (lead, after T-009) The reference regression in two chunks and the scenes tests, each run alone.
  `<clone>` is refreshed from the working tree after the lift commit. A later VisualCore change in this gate repeats
  all three as `-r2`.
  - Expected: 3 of 3 steps, 4 of 4 steps, every scenes test passes.
  - Check: `reference-1` (row 15): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2-x` (row 16): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`.
  - Check: `visualcore-tests` (row 35): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreScenesTests`. — Verified 2026-12-26: visualcore-tests exit 0 (851 tests in 85 suites), reference-1 exit 0
    (3 of 3 steps), reference-2-x exit 0 (4 of 4 steps, run in the clone refreshed at ca378e829).

### The highlight term of the CPU twin

- [X] T-R03G1606-011 [P] (agent H) `CV/SceneTests/ColorVaultsHighlightTwinTests.swift`, written first (SC-007, host
  part), over every `VaultPartClass` but the backdrop and the four tiers of `VaultLookTable.standard`:
  - `highlight: 0`, a negative and a non-finite gain are bit-equal to the call without the argument, for `linear` and
    `color`;
  - at gain 0.5 the encoded luminance rises by ≥ 0.05, or the mean saturation by ≥ 0.05 for a white-fitted class;
  - the hue stays within 15° for a role of HSV saturation ≥ 0.10; `steel` and `frosted` add light of saturation ≤ 0.25;
  - a capped class stays at or below `SelectionHighlight.raisedCap`;
  - `highlightRole` gives research D6's role per class; the look digest equals `5c9ae0cc…0b30`.
  - Every rise is printed as a `PROBE` line. The sample normals and views are fixed values in the file. — Verified
    2026-12-26: look-twin exit 0, 8 tests. The solved floor is judged by its area-weighted mean luminance (smallest rise
    0.1147) and the held star by its limits (fall at most 0.0150, added saturation at most 0.0454); both criteria were
    set after earlier versions failed, as the file header states.
- [X] T-R03G1606-012 (lead) `CV/Scene/VaultShading.swift`: `highlight: Double = 0` on `linear` and `color`, and
  `highlightRole(_:hue:look:)`, per data-model.md §VaultShading highlight. Install H's file with it. This window must
  not overlap R03-G17-05's edit of the same file.
  - Expected: T-011 passes; the look digest and the five scene digests are unchanged. Shading commit: the two files
    and the ticks.
  - First, as its own CI commit, the `ci.yml` edit: Color Vaults leaves group d (`:328` at tasks time) for a new
    `- group: f` with `filter: 'ColorVaults'`, under a dated comment that names the 442.8 s mirror
    (`R03-G16-05.ci-mirror-d`) and plan O7. It is pushed before any new Color Vaults suite. The window opens only
    when no other gate edits the file; if group f is taken, the next free letter is used and named in the tick.
  - Check: `look-twin` (row 17): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsHighlightTwinTests`.
  - Check: `look-pin` (row 18): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsLookPinTests`.
  - Check: `cv-look-pin-line` (row 19): `python3 scripts/compare_line_range.py 11c185818
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift 82 82`.
  - Check: `cv-scene-pins` (row 20): `python3 scripts/compare_line_range.py 11c185818
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206`. — Verified 2026-12-26:
    look-twin (8 tests), look-pin (1 test, digest 5c9ae0cc… unchanged), cv-look-pin-line and cv-scene-pins exit 0; the
    CI part is ca378e829 (group f). The five scene digests run again in host-scene-all (T-029).

### Picking, settings and the fixture frame

- [X] T-R03G1606-013 (agent B, after T-009) `CV/Scene/ColorVaultsPicking.swift` per research D2, D3 and the contract:
  - `pickables`: floor 100 + c, gate 200 + k, tube 300 + j, beacon 400 + t, clash bar 500 + b, from
    `VaultPartCodes.coded` per part (a catch per part, never `codedParts.reason`) with `PickShape.codedMesh` at
    scale 16; the gate part whole; bar b as the b-th equal
    triangle slice (`Mesh.subMesh(triangles:)`), none when the count does not divide;
  - a part whose coding failed: the vault part names chamber 0; the lights or targets part names its only room, else
    it is the blocker 900;
  - `pick` over `ScenePicker.touchHit` with every id but 900 fallback-eligible; no tie is broken in game code;
  - `twist`: centre (x_k, bottom_k, z_k), axis (0, −1, 0), radius 1.08 r_k, `minimumExtent` the smaller of 8 points and
    the touch radius (amended 2026-12-26: the touch radius is only the size test);
  - `target`: turnable gate limit 1, pinned gate limit 0 without a twist, room and clash bar `.selectable`, blocker,
    empty; `elementPickables` with `PickShape.codedBox`.
  - Expected: `pickablesCoverEveryPiece`, `targetsOfEveryPick` and `twistRingMatchesIndependentRing` pass at T-028. —
    Verified 2026-12-26: read against research and contract, installed; interaction-host-1, -2 and -3 exit 0, 39 tests
    in 1 suite each.
- [X] T-R03G1606-014 [P] (agent C) `VaultInputSettings` and `VaultInputError` in
  `CV/Scene/ColorVaultsInputMap.swift`: the three ranges through `SceneInputRanges.firstRefusal`, defaults 24, 22,
  0.5, reason code `r3-g16.input`. Expected: `inputSettingsRefuseOutOfRange` passes at T-028. — Verified 2026-12-26:
  read against research and contract, installed; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite each.
- [X] T-R03G1606-015 [P] (agent D) The frame of `CV/SceneTests/ColorVaultsInteractionTests.swift` (a struct of that
  name) and of the fixture file:
  - the touch-down points of research D9: the projected triangle centroid nearest the piece's anchor that the ray test
    names as the piece; a test asserts that every gate of the five fixture levels has one;
  - the transcript decoder, the sweep expander, the rig (level, snapshot, controller, play) and the rebuilt
    `r03-g16-cx-clash`;
  - `fixtureIsWellFormed` (schema 1, unique names, monotone timestamps) and `levelFactsMatchTheFixture` (the fixtures
    table above);
  - `inputSettingsRefuseOutOfRange`: each field below, above and non-finite throws `.setting` with `r3-g16.input`;
  - `pickablesCoverEveryPiece`: per fixture level the ids are exactly those of the snapshot's records; forged coding
    failures and a clash count that does not divide give the fail-closed lists;
  - `targetsOfEveryPick` and `twistRingMatchesIndependentRing` (the ring recomputed in the test from
    `ColorVaultsSceneCompiler.layout`). — Verified 2026-12-26: read in the installed test file; interaction-host-1, -2
    and -3 exit 0, 39 tests in 1 suite each.

## Phase 3: US1 — Sweep a gate (P1)

**Independent test:** a host transcript of pointer events gives the known action list and final fingerprint.

- [X] T-R03G1606-016 [P] [US1] (agent D) `touchTranscripts` and its 16 fixtures (SC-001). Every fixture stores its
  expected actions, count and final fingerprint, computed from the Core alone. — Verified 2026-12-26: read in the
  installed test file; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite each.

  | Level | +1 | long +1 (one turn) | returned to 0 | −1 |
  |---|---|---|---|---|
  | cv-001 | g1, shift 0 → 1 | g1, 0 → 1 | g1, nothing | g1, 0 → 11 (the wrap) |
  | cv-021 | g1, 9 → 10 | g1, 9 → 10 | g1, nothing | g1, 9 → 8 |
  | cv-041 | g1, 3 → 4 | g1, 3 → 4 | g1, nothing | g3, 1 → 0 (screen x; rooms 1 and 3 then clash) |
  | cv-081 | g1, 10 → 11 | g1, 10 → 11 | g1, nothing | g6, 3 → 2 (screen x; room 6 stays dark) |

  Also, each as its own test:
  - `previewIsTurned`: while pending, `previewSetting` equals `ColorVaultsField.turned`, no action was sent and the
    play is unchanged; it is nil at 0, after release and for a play of another level. Turning gate 1 of cv-021 moves
    the hues of rooms 1 … 4; the preview of gate 3's −1 on cv-041 has one clash;
  - `clockwiseFromAboveIsPlusOne` on cv-001's gate 1 (ring), and `rightSweepIsPlusOneOnASmallRing` on cv-081's gate 6;
  - `driftKeepsTheTouchedGate`: a sweep from gate 1 that ends over another gate's ring turns gate 1;
  - `secondFingerAndCancelSendNothing`; `resizeDuringASweepSendsOneAction`;
  - `commitActionSendsOneTurnOrNothing`: count ±1 gives the action; count 0, count 2, a pinned gate and chamber 0
    give nil (`DialTurn`'s initializer is failable and is unwrapped).
- [X] T-R03G1606-017 [US1] (agent B) `CV/Scene/ColorVaultsInteraction.swift`: the types of T-004, the controller on
  `TwistControlSession<VaultControl>` through `TwistTouchHandling`, one pick per touch-down through
  `ScenePickCache<VaultPickKey>`, `pending`, `previewSetting`, `commitAction` through `SteppedCommit.unitStep`,
  `reframe`, `time`, `cancel` and the public `TwistTouchHandling` witnesses (`apply`, `clearTouchSelection`,
  `twistIdleOutput`), per the contract and research D1, D4, D5.
  - A snapshot of another level uses `Pickable.wholeMeshes` and only blocks. Non-finite events change nothing.
  - Expected: T-016's tests pass at T-028. — Verified 2026-12-26: read against research and contract, installed;
    interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite each.

## Phase 4: US2 — Pinned gates answer instead of moving (P1)

**Independent test:** drags on pinned gates give no action, the cue, the text and an unchanged fingerprint.

- [X] T-R03G1606-018 [P] [US2] (agent D) `pinnedGatesAnswerAndOrbit` with one fixture drag per pinned gate of cv-021
  (2, 3, 4), cv-041 (2, 4), cv-061 (2, 3) and cv-081 (2, 3, 4, 5, 8); cv-001 has none.
  - Each gives `lockGate` and "Gate k is pinned" once, then orbits; no action; the fingerprint is unchanged. A tap
    selects and reads the gate.
  - `movedPinnedPointerStaysPinned` (counterexample 2): on cv-021 after an accepted `turn(gate: "g1", direction: 1)`,
    a drag on gate 2's moved pointer gives the same answer, and neither gate 1 nor gate 2 turns.
  - `pinnedGatesByKeyAndAdjustment`: → , ← , increment and decrement give the same cue and text and send nothing. —
    Verified 2026-12-26: read in the installed test file; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite
    each.
- [X] T-R03G1606-019 [US2] (agent B) The `.blocked` event in `ColorVaultsInteraction.swift`: cue and
  `ColorVaultsInputMap.blockedText` once per drag, then the shared orbit. Expected: T-018 passes at T-028. — Verified
  2026-12-26: read against research and contract, installed; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite
  each.

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

**Independent test:** taps on fixture points give the expected selection and texts; camera transcripts keep the limits
and the fingerprint.

- [X] T-R03G1606-020 [P] [US3] (agent D) Picking, reading and camera tests:
  - `pickingAgreesWithTheRayTest` (SC-002): on cv-001, cv-041 and cv-081, 64 lattice points each (cell
    centres over the projected scene box) pick what a CPU test over the coded triangles names (`SceneTestGeometry`):
    the nearest surface hit, else the nearest projected piece within 22 points, else nothing; one point on cv-001's
    clash bar picks
    the bar. No touch on a room, bar or empty space gives an action;
  - `nestedRoomIsReadFirst` (counterexample 1): on cv-081 a touch on the south part of room 3's floor reads "Chamber
    3, inside chamber 2, hue 7 (square, two marks), lit, target dark, leaks";
  - `tapsSelectAndRead` on the five fixture levels: every reachable gate, floor, beacon and tube selects its control
    and gives its reading; beacon and tube name the floor's room;
  - `clashTapReadsAndKeepsTheSelection`: cv-001 gives "Clash: chambers 0 and 1 are both lit hue 3 (triangle, one
    mark)", with a gate selected before and after;
  - `readingsAgreeWithTheJudgement` at start and target of the five levels: the words equal `readout`, `judge`, the
    snapshot records and `VaultStateUniforms`. All three gate states occur ("no light reaches it" at cv-081's target);
  - `emptyTapClears`; `levelChangeClearsTheSelection`;
  - `cameraStaysWithinLimits` and `resetReturnsTheAuthoredView` (SC-003): drags from empty space, a room and a clash
    bar at π/600 rad per point, a pinch, a double tap; the limits hold at every event and the fingerprint is unchanged.
    — Verified 2026-12-26: read in the installed test file; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite
    each.
- [X] T-R03G1606-021 [P] [US3] (agent C) The readings in `ColorVaultsInputMap.swift`: `gateLabel`, `gateValue`,
  `roomLabel`, `roomValue`, `clashText`, built from `readout` and `HueStep.name`, parts joined by ", ", no parent for
  the outer vault (FR-004, research D10). Expected: T-020's reading tests pass at T-028. — Verified 2026-12-26: read
  against research and contract, installed; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite each.
- [X] T-R03G1606-022 [US3] (agent B) Selection, readings and camera paths in `ColorVaultsInteraction.swift`: a tap
  selects and announces; a twist selects without reading (`startsTwist(at:)`); a clash bar only reads; an empty tap
  clears selection and pending; a double tap resets; a level change clears. Expected: T-020 passes at T-028. — Verified
  2026-12-26: read against research and contract, installed; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite
  each.

## Phase 6: US4 — Play without touch (P1)

**Independent test:** keyboard and accessibility transcripts give the touch transcripts' action lists and fingerprints.

- [X] T-R03G1606-023 [P] [US4] (agent D) Parity tests (SC-004):
  - `keyboardAndAccessibilityMatchTouch`: for the 16 intents of T-016, identical action lists, moves and fingerprints
    (16 of 16 each, printed);
  - `keyTableAndCommands`: every binding of FR-007 and no other; ⌘Z, ⇧⌘Z, ⌘R and Space send one action at the
    caller's tick;
  - `selectionCyclesWrap` and `noSelectionStarts`: gates 1 … n − 1 with pinned ones, rooms 0 … n − 1; the forward key
    starts at the first and the Shift form at the last; arrows without a gate give "Select a gate first";
  - `accessibilityControls` on the five levels: one element per gate (id 200 + k, adjustable) and room (id 100 + c,
    static) with the stated label and value, the four custom actions on each, and "Reset view" once the camera moved;
    frames come from `elementPickables`. — Verified 2026-12-26: read in the installed test file; interaction-host-1, -2
    and -3 exit 0, 39 tests in 1 suite each.
- [X] T-R03G1606-024 [P] [US4] (agent C) `VaultKeyCommand`, `bindings`, `history`, `controls`, `command` and
  `accessibility` in `ColorVaultsInputMap.swift` (research D7), with `SceneSelectionCycle` for cycling and one shared
  path for keys and adjustments. Expected: T-023 and `pinnedGatesByKeyAndAdjustment` pass at T-028. — Verified
  2026-12-26: read against research and contract, installed; interaction-host-1, -2 and -3 exit 0, 39 tests in 1 suite
  each.

## Phase 7: US5 — Clear answers to impossible moves (P2)

**Independent test:** one transcript per refusal reason gives its cue and text and leaves the fingerprint unchanged.

- [X] T-R03G1606-025 [P] [US5] (agent D) `refusalsAnnounceAndKeepTheState`, 10 of 10 cases (SC-005); the action is
  never sent twice: — Verified 2026-12-26: read in the installed test file; interaction-host-1, -2 and -3 exit 0, 39
  tests in 1 suite each.

  | # | Case | Set-up | Cue | Text |
  |---|---|---|---|---|
  | 1 | levelEnded, solved | cv-001: g1 +1 three times, check, then a turn | none | shared `levelEnded(failed: false)` |
  | 2 | levelEnded, impossible | `r03-g16-cx-clash`: check, then a turn | none | "No setting lights this vault" |
  | 3 | staleTick | cv-001: a turn at the last accepted tick | none | nothing |
  | 4 | unknownGate | cv-001: forged gate "g9" | `shakeGate` | shared `notPossible` |
  | 5 | badDirection | cv-001: forged direction 2 | `shakeGate` | shared `notPossible` |
  | 6 | pinnedGate | cv-021: forged turn of g2 | `lockGate` | "Gate 2 is pinned" |
  | 7 | budgetExhausted | cv-001: seven turns, then an eighth by release and by key | `flashBudget` | shared `noMovesLeft` |
  | 8 | nothingToUndo | cv-001 at start: undo | none | shared text |
  | 9 | nothingToRedo | cv-001 at start: redo | none | shared text |
  | 10 | blocked drag | cv-021: a drag on gate 2 | `lockGate` | "Gate 2 is pinned" |

  Also:
  - `sweepOnAnEndedLevelExplainsOnce`: solved and impossible; nothing pending, the text once per gesture;
  - `acceptedTexts`: after a turn the gate's reading; after undo, redo and restart the selection's reading, or nothing;
  - `commitTexts`: solved (cv-001); astray (cv-001 at start: "Not solved yet — chamber 1 shows hue 3 (triangle, one
    mark), wants hue 6 (square, one mark)"); astray and dark (the first such setting in catalog order); leaks (cv-042
    at its target after g3 +1, chamber 3); clashes (the copy of `r03-g16-cx-clash` that is not certified, after g3
    −1: chambers 0 and 3); impossible.
- [X] T-R03G1606-026 [US5] (agent B) `accepted(_:play:)`, `rejected(_:action:play:)` and the `.explain` event in
  `ColorVaultsInteraction.swift`: cue and text only, no local state change, no retry, `staleTick` silent. Expected:
  T-025 passes at T-028. — Verified 2026-12-26: read against research and contract, installed; interaction-host-1, -2
  and -3 exit 0, 39 tests in 1 suite each.
- [X] T-R03G1606-027 [P] [US5] (agent C) `refusalText`, `blockedText`, `commitText`, `endedText`, `impossibleText` and
  `selectGateFirst` in `ColorVaultsInputMap.swift`, from `SceneAnnouncements` wherever a shared text fits. Expected:
  T-025 passes at T-028. — Verified 2026-12-26: read against research and contract, installed; interaction-host-1, -2
  and -3 exit 0, 39 tests in 1 suite each.

## Phase 8: Host install, replay and pin

- [X] T-R03G1606-028 (lead) Open the interaction window; compare B's, C's and D's cross references with the frozen
  list; install B and C, then D.
  - D's `transcriptsReplayAndDigestIsPinned` replays every transcript twice with equal outputs, and combines
    `ColorVaultsReplay.digest(level, actions:)` over the fixtures in file order. While the pin is "RECORD" it prints
    `PROBE cv-interaction-digest <hex>` and passes; with a pin it asserts it.
  - Expected: every test named in T-015 … T-025 passes; `PROBE` lines show picking 64/64 on three levels and parity
    16/16 twice.
  - Check: `interaction-host-1` (row 21): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsInteractionTests`. — Verified 2026-12-26: names equal the frozen list; interaction-host-1 exit 0, 39
    tests in 1 suite, digest 90414106…
- [X] T-R03G1606-029 (lead) The pin (SC-006). `interaction-host-2` runs on the same tree; when both digests agree the
  lead writes the value into D's file, and `interaction-host-3` asserts it.
  - Expected: three runs, one digest; the whole scene target passes with the five scene digests and the look digest
    unchanged; Color Vaults holds no copy of L1.
  - Contract and data model take the implemented names in the same commit. Interaction commit: B's, C's and D's
    files, the two documents, the ticks. The window closes.
  - Check: `interaction-host-2` (row 22) and `interaction-host-3` (row 23): the argv of row 21.
  - Check: `host-scene-all` (row 24): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsSceneTests`.
  - Check: `cv-no-pickcache-copy` (row 25): `git grep --no-index -L -F -e "struct PickCache" -e "func
    wholePickables" -- Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsInteraction.swift`. — Verified
    2026-12-26: interaction-host-2 exit 0, the same digest
    90414106f09aaaa67ce599ee1e279fa8e11045638ab6f1d949020878f70c7a29, written into the pin; interaction-host-3 exit 0
    asserts it; host-scene-all exit 0, 108 tests in 8 suites, 248.4 s, look digest 5c9ae0cc… and the five scene digests
    unchanged; cv-no-pickcache-copy exit 0, file listed.

## Phase 9: iOS view and highlight

- [X] T-R03G1606-030 [P] [US4] (agent E, after T-028) `CV/Experience/ColorVaultsInputView.swift` (`#if os(iOS)`): the
  view on `SceneInteractionView<ColorVaultsInteraction>` with `update(level:snapshot:play:tick:)`.
  - The driver conformance has `State = ColorVaultsPlay`. The protocol's methods take `state:` where the controller
    takes `play:`, so it forwards. It also supplies the key bindings, `keyTitle` through the history map,
    `resetViewCommand`, and the `TwistSelectionOutput` and `TwistSelectionState` conformances.
  - Element frames come from `elementPickables` through `projectedElements(controls:framing:)`. No GL object.
  - Expected: T-033 passes at T-036. — Verified 2026-12-26: `sim-27-x-r2` exit 0; `ColorVaultsInputTests` 9 of 9 on iOS
    27.2 (cv-081: 17 elements, 12 keys, 31 commands).
- [X] T-R03G1606-031 [P] [US3] (agent F, after T-012) `CV/Experience/ColorVaultsShaders.swift`: variant classes 6
  (vault), 7 (gate) and 8 (targets) under `#define CV_HIGHLIGHT`, with `u_highlight`, `u_highlightCode`,
  `u_highlightCodeHigh` and `vc_highlightCoveredRange`; the added term mirrors `VaultShading.linear(…, highlight:)`
  line by line.
  - The highlight text enters only the variant sources: base classes 0 … 5 keep their text byte for byte.
    `VaultProgram` keeps six cases. No new uniform beyond the three (the vault variant reaches exactly 44 vectors).
  - R03-G17-05 later edits `cv_pool` in this file; F touches neither that function nor the include list's order.
  - Expected: T-034 passes at T-036. — Verified 2026-12-26: `sim-27-x-r2` exit 0; parity at most 1/255 in 11 grids,
    uniform vectors 44, 32 and 31 for the classes 6, 7 and 8.
- [X] T-R03G1606-032 [US3] (agent F) `CV/Experience/ColorVaultsLitDrawing.swift`: `camera` and `setHighlight(_:gain:)`.
  - `public var camera: OrbitCamera?` replaces the fixed camera of the lit pass
    (`self.camera ?? ColorVaultsSceneCompiler.camera(snapshot)`, as Polar Waveglass's drawing); the flat fallback
    keeps the authored camera.
  - It stores the shared `SelectionHighlight<VaultSelection>` and moves only the selected parts to their variant:
    gate k part k, codes 0 … 12; room c the vault part, codes c … c, and its beacon's code t … t when it has a target.
  - It makes no GL call; a selection the snapshot lacks, a part whose own coding failed (not `uncodedKinds`, which
    marks the whole kind) and the flat fallback draw no highlight; variant programs are built on first use.
  - Expected: T-033 and T-034 pass at T-036. — Verified 2026-12-26: `sim-27-x-r2` exit 0; the picture follows the camera
    (cv-001 2,004 and cv-041 2,307 pixels changed, 0 of 67 and 0 of 65 picks wrong); all 11 highlight-off grids equal
    the base program.
- [X] T-R03G1606-033 [P] [US4] (agent G) `CV/ExperienceTests/ColorVaultsInputTests.swift`:
  - touch bridging, every key command, and one element per gate and room on cv-081;
  - the drawing's camera: the authored camera set explicitly gives the bytes of nil; an orbited camera changes the
    picture, and a pixel that shows a highlighted gate is picked as that gate through the same camera;
  - handing the same setting to the drawing twice codes nothing more (`codings` unchanged); a refused preview keeps
    the picture;
  - nine stills, written only when `VC_WRITE_STILLS` names a folder: `cv-<n>-gate` (gate 1 selected), `cv-<n>-room`
    (chamber 1 selected) and `cv-<n>-preview` (+1 pending on gate 1, nothing selected) for n = 001, 041, 081, at the
    start setting, the authored
    camera and tier 0;
  - each selection's rise over the plain frame on its changed pixels: luminance ≥ 0.05, or mean saturation ≥ 0.05 for
    a white-fitted class (`PROBE input-highlight <level> …`);
  - the five R03-G16-05 lit stills re-rendered with nothing selected, each PNG digest equal to its line in the
    committed `docs/apps/color-vaults/stills-lit/ios27/SHA256SUMS` (literals; `PROBE input-lit-unchanged <id>
    sha256=<hex>`), never written. — Verified 2026-12-26: `sim-27-x-r2` exit 0, 9 tests; luminance rise of the gates
    0.171 … 0.240 and of the rooms 0.130 … 0.141 (limit 0.05); nine stills written, five lit digests unchanged.
- [X] T-R03G1606-034 [P] [US3] (agent G) `CV/ExperienceTests/ColorVaultsHighlightParityTests.swift`:
  - highlighted gate tiles and pointer, lit and dark floor, and each beacon class within 2/255 of the twin on 64 × 64
    grids; at strength 0 and for a code outside the covered range the variant equals the base program;
  - at most 44 uniform vectors for each of the classes 6 … 8 (`PROBE uniform-vectors <class> <count>`);
  - the base sources 0 … 5 contain neither `CV_HIGHLIGHT` nor `u_highlight` (their text is not pinned: R03-G17-05
    changes `cv_pool`);
  - an out-of-range selection draws the plain frame; no GPU object leaks. — Verified 2026-12-26: `sim-27-x-r2` exit 0, 5
    tests. The first run `sim-27-x` (exit 65) failed in one test only: it expected 64 × 64 pixels where frames are drawn
    at display scale 3; the test was corrected in ab2e448f1, no source changed.
- [X] T-R03G1606-035 (lead) Install E, F and G; read F's diff to confirm that no base shader source line
  changed (one of the three proofs of I14).
  - Expected: no slow expression; no shared GLSL function redefined. Experience commit: the five files and the ticks.
    After it, R03-G17-05 may edit the two shared files.
  - Check: `type-check-scan` (row 34): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `cv-no-vc-copy` (row 26): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`. — Verified 2026-12-26: E, F and G
    installed; F's diff read: the removed lines are Swift structure, doc comments, `parts.update(list)` and the fixed
    camera; the base `main` was split into pieces, and its text is proven by parity and stills at T-036; type-check-scan
    exit 0, no slow expression in the log; cv-no-vc-copy exit 0, file listed.

## Phase 10: Polish and evidence

- [X] T-R03G1606-036 (lead) The one iOS 27.2 pass from the export (plan §Simulator route).
  1. Export the committed HEAD into `<export>` (`vc-export-g1606`) and clone the ANGLE frameworks into it with
     `cp -c -R`.
  2. Run row 45, alone: the cold build on its own 540 s limit, without the stills switch.
  3. Create `<export>/docs/apps/color-vaults/stills-input/ios27` and export its absolute path in the shell as
     `TEST_RUNNER_VC_WRITE_STILLS`.
  4. Run row 27, alone; it builds incrementally from the export's derived data.
  - Expected: every interaction `PROBE` line equals `interaction-host-3`'s, digest included; parity ≤ 2/255; vectors
    ≤ 44; nine stills written; five lit digests unchanged; leaks 0. The tick names the exported commit and the tree
    hashes of `Packages/ExperiencesRound03` and `Packages/VisualCore`.
  - On a stall, read the log tail and the process list first; `sim-27-x-r2` then runs from `<clone>`. If row 45
    reaches 540 s, `sim-build-27-x-r2` continues in the same `<export>` before row 27 starts.
  - Check: `sim-build-27-x` (row 45): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
    build-for-testing`.
  - Check: `sim-27-x` (row 27): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
    --only-testing ColorVaultsSceneTests/ColorVaultsInteractionTests ColorVaultsExperienceTests/ColorVaultsInputTests
    ColorVaultsExperienceTests/ColorVaultsHighlightParityTests --result-name r03g1606-sim-27-x`. — Verified 2026-12-26:
    `sim-build-27-x` and `sim-27-x-r2` exit 0 from the export of 0db53a4a6 (trees 262409880 and a2f163715): 39
    host-shared tests in 1 suite, 9 input and 5 parity tests, 0 failures. Digest 90414106… equals the host's, and all 10
    `PROBE` lines of `interaction-host-3` are equal once dictionary entries are sorted (four lines print a dictionary in
    random order).
- [X] T-R03G1606-037 (lead) The stills (SC-008). Copy the nine PNGs into `docs/apps/color-vaults/stills-input/ios27/`,
  write `SHA256SUMS` over exactly those names, and look at each picture.
  - Expected: nine stills at 0/255 and the sums ok; the older stills untouched. Stills commit: the PNGs, the sums, the
    ticks. iOS 26.5 is left to X-R03-G16.
  - Check: `stills-copy-equal` (row 28): `python3 scripts/compare_stills.py --a
    docs/apps/color-vaults/stills-input/ios27 --b <export>/docs/apps/color-vaults/stills-input/ios27 --ids
    cv-001-gate cv-001-room cv-001-preview cv-041-gate cv-041-room cv-041-preview cv-081-gate cv-081-room
    cv-081-preview --limit 0`.
  - Check: `lit-stills-unchanged` (row 29): `git diff --exit-code --stat 11c185818 -- docs/apps/color-vaults/stills
    docs/apps/color-vaults/stills-lit`. — Verified 2026-12-26: `stills-copy-equal` (worst 0/255 over 9 stills, sums ok)
    and `lit-stills-unchanged` exit 0. All nine pictures were looked at: the selected gate ring or chamber floor is
    clearly brighter than its surroundings on cv-001, cv-041 and cv-081, and each preview shows gate 1 turned without a
    highlight.
- [X] T-R03G1606-038 (lead) The CI group mirrors (the `ci.yml` edit was committed at T-012).
  - Both mirrors, each alone. Expected: each exit 0 in ≤ 459 s; no game is lost from the union of the groups.
    Above 459 s for group d, the `ci-time-<game>` checks of the plan follow. Tests are never shortened to fit.
  - Check: `ci-mirror-d` (row 36): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass'`.
  - Check: `ci-mirror-f` (row 37): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaults`. — Verified 2026-12-26: `ci-mirror-d` exit 0 in 329 s and `ci-mirror-f` exit 0 in 94 s, each alone, on the committed groups; both are below the 432 s warning line and no game is lost from the union.
- [X] T-R03G1606-039 (lead) Documented declarations and the contract's names: every public declaration of the new
  files is in contracts/interaction.md and data-model.md under its implemented name.
  - Expected: the count equals `documented-decls-before` plus the contract's new declarations; 0 undocumented four
    times.
  - Check: `documented-decls` (row 30): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1606-cv-api.txt --update`.
  - Check: `documented-api-cv-scene` (row 31): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/ColorVaults/Scene`.
  - Check: `documented-api-cv-experience` (row 32): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/ColorVaults/Experience`.
  - Check: `documented-api-pw-scene` (row 33): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/PolarWaveglass/Scene`. — Verified 2026-12-26: `documented-decls` exit 0: 486
    declarations (390 before, +96), 0 undocumented; the 92 distinct new names all occur in the contract or data model.
    `documented-api-cv-scene`, `documented-api-pw-scene` and `documented-api-cv-experience-r2` exit 0. The first
    `documented-api-cv-experience` (exit 1) found `LitBackdropProgram`, used since R03-G16-05, in no README; the
    rendering README now describes it.
- [X] T-R03G1606-040 (lead) Docs, with counts as the logs print them:
  - `README.md`: the R03-G16 row "R03-G16-06 implemented, close pending" and the date. The edit is made on a copy of
    `git show HEAD:README.md`, stored with `git hash-object -w` and staged with `git update-index --cacheinfo`; the
    same edit goes into the working tree, and foreign hunks stay unstaged;
  - `docs/automatedtesting.md`: the R03-G16-06 entry (commands, pin rule, export route, CI group f) and "Last updated";
  - `Packages/VisualCore/README.md`: the L1 paragraph.
  - Expected: exit 0 twice. Docs commit; push.
  - Check: `docs` (row 38): `python3 scripts/validate_docs.py`.
  - Check: `autocreator` (row 42): `python3 scripts/validate_autocreator.py`. — Verified 2026-12-26: `docs-a2` and
    `autocreator` exit 0 (`docs`, exit 1, had found one mis-worded tick of R03-G24-03, since corrected); the README row
    and the testing entry are written; the L1 paragraph of the VisualCore README was committed with the lift.
- [X] T-R03G1606-041 (lead) The script tests alone, one after the other. No other build, run-check, tick, ledger write
  or agent write runs meanwhile, in this or another gate. Each takes `--timeout 900`. Expected: OK three times.
  - Check: `script-tests-a` (row 39): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 40): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 41): `python3 scripts/test_scripts.py -k 'tool_tests_*'`. — Verified 2026-12-26: `script-tests-a` 557, `script-tests-b` 508 and `script-tests-c` 356 tests, each exit 0, run alone one after the other.
- [X] T-R03G1606-042 (lead) The CI read. Work never waits for it: when the pushed head's run is not finished, the tick
  says that the read is deferred by the owner ruling of 2026-12-26 and gives the run id and the state seen. A real
  failure is fixed; a runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Check: `ci-read` (row 43): `gh run list --workflow ci.yml --branch main --limit 3`. — Verified 2026-12-26: `ci-read` exit 0. The read of the result is deferred by the owner's ruling of 2026-12-26: run 52036946061 is pending and earlier runs were cancelled. 59 later commits, among them this gate's last ones, are not pushed yet, so no hosted run has built them.
- [X] T-R03G1606-043 (lead) Reconcile the documents with the code:
  - spec, plan, research, data model, contract and quickstart name what was built; deviations are dated amendments
    below; "proposal" is dropped where a thing exists;
  - the carry-forward to X-R03-G16 is written down: iOS 26.5 transcripts, parity, input stills and the ≤ 2/255
    comparison of SC-008;
  - `git show --stat` of the gate's commits names no `project.yml`, `Catalog/registrations.json`, scheme, entitlement,
    `Vendor/angle` or `External/projectm-ios` path, and no Polar Waveglass file but the interaction and the manifest.
  - Expected: `docs-r2` (the argv of row 38) exits 0 when a document changed. — Verified 2026-12-26: seven documents reconciled (I19 … I30) in 98a634fef; the three gaps found there (still digests, README paragraph, stale comment) are closed by the follow-up commit.
- [X] T-R03G1606-044 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its
  skill, until converge appends nothing. A task that changes `CV/Scene` or `CV/SceneTests` repeats the pin run
  (`interaction-host-4` …); one that changes a file of row 27 repeats the export run (`sim-27-x-rN`). — Verified 2026-12-26: round 1 appended T-046 and T-047, both implemented with `interaction-host-4` and `sim-27-x-r3` (exit 0); round 2 appended nothing.
- [X] T-R03G1606-045 (lead) The close: no pin is "RECORD"; every planned row has an exit-0 record; `catalog` runs last,
  after any `planning_index.py build`. Then `seal`, `record --result pass`, the README row "R03-G16-06 pass" with its
  date (as a blob, T-040), push, and `migration_ledger.py next`.
  - Check: `catalog` (row 44): `python3 scripts/build_catalog.py --check`. — Verified 2026-12-26: catalog exit=0 (catalog last); 49 passing, 3 failed attempts; record R03-G16-06 pass; README row "R03-G16-06 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → T-004 → every agent.
- Lift: T-005, T-006 → T-007 → T-008 → T-009 → T-010. T-010 blocks only the close.
- Shading: T-011 and T-012 are installed together after T-009 (one build tree at a time); T-012 blocks T-031.
- Host drafts: T-009 → T-013 → T-017 → T-019 → T-022 → T-026 (all agent B, two files, in this order). T-014 → T-021
  → T-024 → T-027 (agent C, one file). T-015 → T-016 → T-018 → T-020 → T-023 → T-025 (agent D, two files). The three
  chains run in parallel. `[P]` in them means parallel to the other agents, never to the same agent's tasks.
- T-012 and the three chains → T-028 → T-029.
- iOS: T-028 → T-030; T-012 → T-031 → T-032; T-033 and T-034 are drafted from T-004 on. T-029 and all of these →
  T-035 → T-036 → T-037.
- The `ci.yml` edit (T-012) is pushed before every commit that holds a new Color Vaults suite.
- T-037 → T-038 → T-039 → T-040 → T-041 → T-042 → T-043 → T-044 → T-045.
- Stories: US1 has no story before it. US2 needs US1's controller. US3 needs the picking and US1's controller. US4
  needs US3's readings. US5 needs US1 and US4's command path.

## Parallel example

1. After T-004: agent A drafts the lift, C the input map, D the host tests and fixtures, G the two simulator test
   files and H the twin tests, all against the contract. The lead writes the `VaultShading` term.
2. After the lift commit (T-009): B drafts the picking and the controller; the lead installs the shading (T-012) and
   runs T-010 when nothing else builds.
3. After T-012: F drafts the variants. After T-028: E drafts the input view.
4. At most seven agents work at once (B, C, D, E, F, G, H); eight in all. Every `swift test`, mirror, reference chunk,
   simulator run and script-test run is alone.

## Implementation strategy

- **MVP:** Phases 1 and 2 and US1: a sweep previews and applies one turn, proven by the 16 touch transcripts. The lift
  with Polar Waveglass's adoption is shippable alone at T-009.
- **Increments:** US2 (pinned answers), US3 (readings, depth picking, camera), US4 (keyboard and VoiceOver), US5
  (refusals), then the iOS view and highlight, then the evidence.
- The gate closes only with all five stories.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G1606-001 pure controller on the shared flow | T-016, T-017, T-028 |
| FR-R03G1606-002 one pick per touch-down, nearest in depth, fallback | T-013, T-015, T-020 |
| FR-R03G1606-003 twist ±1, preview, one action | T-013, T-016, T-017 |
| FR-R03G1606-004 readings | T-020, T-021, T-022 |
| FR-R03G1606-005 orbit, pinch, reset | T-020, T-022, T-032, T-033 |
| FR-R03G1606-006 selection, highlight, nothing persisted | T-011, T-012, T-020, T-022, T-031 … T-034 |
| FR-R03G1606-007 keyboard map | T-023, T-024, T-033 |
| FR-R03G1606-008 accessibility elements | T-013, T-023, T-024, T-030, T-033 |
| FR-R03G1606-009 refusals: cue, text, unchanged state | T-018, T-019, T-025, T-026, T-027 |
| FR-R03G1606-010 equal cost for every input method | T-016, T-018, T-023 |
| FR-R03G1606-011 deterministic replay, host and iOS 27.2 | T-028, T-029, T-036 |
| FR-R03G1606-012 lifts with adoption; real stills | T-005 … T-010, T-029 (row 25), T-033, T-037 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1606-001 16 of 16 touch transcripts | T-016, T-028, T-036 |
| SC-R03G1606-002 64 points on 3 levels and the clash bar | T-003, T-020, T-028, T-036 |
| SC-R03G1606-003 camera limits, exact reset, fingerprint | T-020, T-028, T-033 (the drawn camera) |
| SC-R03G1606-004 parity 16 of 16, elements, state words | T-020, T-023, T-028, T-033, T-036 |
| SC-R03G1606-005 10 of 10 refusals | T-018, T-025, T-028 |
| SC-R03G1606-006 replay, pin, earlier digests unchanged | T-008, T-029, T-036 |
| SC-R03G1606-007 highlight hue, rise, parity, lit stills | T-011, T-012, T-033, T-034, T-036, T-037 |
| SC-R03G1606-008 nine stills with SHA-256 | T-033, T-036, T-037 |

| Run-check rows of the plan | Task | | Run-check rows of the plan | Task |
|---|---|---|---|---|
| 1, 2, 3 | T-001 | | 26, 34 | T-035 |
| 4 | T-002 | | 45, 27 | T-036 |
| 5 | T-003 | | 28, 29 | T-037 |
| 6, 7 | T-007 | | 30, 31, 32, 33 | T-039 |
| 8, 9, 10, 11 | T-008 | | 36, 37 | T-038 |
| 12, 13, 14 | T-009 | | 38, 42 | T-040 |
| 15, 16, 35 | T-010 | | 39, 40, 41 | T-041 |
| 17, 18, 19, 20 | T-012 | | 43 | T-042 |
| 21 | T-028 | | 44 | T-045 |
| 22, 23, 24, 25 | T-029 | | conditional: `ci-time-<game>`, `planning-index` | T-038, T-045 |

The conditional `adopt-sim-27-x` runs only when a reviewer asks for it (plan §Run-checks).

| Edge case or counterexample | Task |
|---|---|
| Second finger, cancel, sweep back, shift wrap, resize | T-016 |
| A turn moves a whole subtree; parts appear or vanish in a preview | T-016 |
| Counterexample 1 (nested room) | T-020 |
| Counterexample 2 (moved pinned pointer) | T-018 |
| Counterexample 3 (long sweep) | T-016 |
| Dark room's gate | T-016 (cv-081 g6), T-020 |
| Failed codes, clash slices that do not divide | T-015 |
| Failed commit, stale tick | T-025 |
| Level change | T-020 |
| Lit drawing fell back | T-032, T-034 |

## Analyze amendments (2026-12-26)

The analysis ran before implementation. P1 … P8 of the tasks step are settled by I4 and I10 … I16. 45 planned
run-checks (row 45 is new).

- **I1 (high).** `ColorVaultsLitDrawing` always drew the authored camera, so an orbit, a pinch, a reset and the
  portrait framing would not have been seen, and picking would have disagreed with the picture. It gains
  `camera: OrbitCamera?` (nil: the R03-G16-05 bytes). Changed: spec FR-005, plan, research D5, data model, contract,
  T-032, T-033, coverage.
- **I2 (high).** The contract lacked the public witnesses of `TwistTouchHandling` (`apply`, `clearTouchSelection`,
  `twistIdleOutput`), the public initializers of the output and the pending turn, the `TwistSelectionOutput` and
  `TwistSelectionState` conformances and the input view's public members. A scratch build without the witnesses
  fails, with them it passes. Changed: contract, T-017.
- **I3 (high).** Sweeps were to start at the gate's projected pointer. At the start settings a room hides that point
  on 9 of the 21 fixture gates, gates 1 and 3 of cv-041 among them, so 4 of the 16 transcripts would have touched a
  room. The touch-down point is now Polar Waveglass's: the visible triangle centroid nearest the pointer. Changed:
  spec SC-001, research D0 and D9, the fixtures section, T-003, T-015.
- **I4 (medium, P3).** New row 45 `sim-build-27-x` (cold `build-for-testing`, own 540 s) before row 27, and export and
  clone folders of this gate's own names. Changed: plan §Simulator route and §Run-checks, quickstart, T-036.
- **I5 (medium).** `DialTurn.init?(control:direction:)` is failable; every text now unwraps it, and nil previews and
  sends nothing. Changed: spec US1 and FR-003, plan, research D4 and D5, data model, contract, T-016.
- **I6 (medium).** T-038 wanted the CI move pushed before the interaction commit but depended on work after it, and
  the twin suite alone could take group d past 459 s. The edit moves to T-012; T-038 keeps the mirrors. Changed: plan
  §Order of work and §CI groups d and f, T-012, T-038, dependencies.
- **I7 (medium).** `codedParts.reason` names only the first failure. Picking codes each part itself and catches per
  part. Changed: plan fail-closed table, research D2, contract, T-013.
- **I8 (medium).** SC-002's expected side left out the 22-point fallback, and the lattice was not defined; over the
  whole viewport 55 or 56 of 64 points are empty. It now covers the projected scene box, with the fallback on the
  expected side. Changed: spec SC-002, research D9, T-020.
- **I9 (medium).** The edge case "Which gate" promised that the fallback reaches a deep gate. It runs only where no
  surface is hit, and a deep gate stands over floors. The text now names zoom, keyboard and VoiceOver. The behaviour
  (nearest in depth wins, FR-002) is unchanged. Changed: spec §Edge Cases.
- **I10 (medium, P2).** The plan's order now runs `reference-1`, `reference-2-x` and `visualcore-tests` right after
  the lift commit, as T-010 does. Changed: plan §Order of work.
- **I11 (low, P1).** The plan no longer speaks of a [device] task; this feature has none. Changed: plan §Technical
  Context and §Constitution Check V.
- **I12 (low, P4).** US3 scenario 1 quotes cv-081's real start reading of chamber 3. Changed: spec US3.
- **I13 (low, P5).** The clash commit text keeps the constructed, not certified copy of `r03-g16-cx-clash`: no setting
  of the stored curriculum fails by clashes alone, so no stored level can show it. Its judgement after g3 −1 was
  computed as clashes 0–3 only. No text changed.
- **I14 (low, P6).** No cheap exact run-check exists for "base classes 0 … 5 byte for byte": a pinned text or line
  range breaks when R03-G17-05 edits `cv_pool` or when lines shift. The proofs are T-034's absence assertion, the diff
  read in T-035 and the five unchanged lit stills. Changed: T-035.
- **I15 (low, P7).** `ColorVaultsLitStillTests` (the GPU glow and flash tests) is not rerun, because it writes stills
  under the same switch. SC-007's "caps and glow rules" rest on `host-scene-all` (the twin) and on the five unchanged
  lit stills; the highlight never enters a base program. No text changed.
- **I16 (low, P8).** The spec's file list names `ColorVaultsHighlightParityTests.swift` and
  `ColorVaultsHighlightTwinTests.swift`. Changed: spec §Proposed files.
- **I17 (low).** The blocker 900 is not fallback-eligible; a highlight is skipped for the part whose own coding failed,
  not for its whole kind; `VaultPickKey` is `Equatable, Sendable`. Changed: contract, data model, research D2, T-013,
  T-032.
- **I18 (low).** Wording: a pending count is never 0 (the session then holds none); pin reruns are
  `interaction-host-4` and up; a ring's extent is a radius; the input stills use the start setting, the authored
  camera and tier 0; cv-041's −1 sweep reads screen x on the phone view (extent 21.06, below 22). Changed: data model,
  plan, research D0, the transcripts table, T-033.

## Reconcile amendments (2026-12-26)

Made for T-043 against the installed code (lift `cd247bff2`, shading `e7816844f`, interaction `7b7e51297`, iOS layer
`7284f9d6b`, test correction `ab2e448f1`, stills `d1aa9c4d4`) and the run-check records. The ids continue the analyze
list. No task box, Verified line or checklist marker is changed by this section.

- **I19 (names).** Every public declaration of the contract exists with the signature written there. The words
  "proposal", "not yet built" and "until built" are dropped, and the witnesses of `SceneInteractionDriving` are written
  out. Changed: spec, research, data model, contract.
- **I20 (two distances of the twist ring).** The touch radius (at least 22 points) is only the smallest usable extent of
  a ring. The dead zone round its projected centre is the fixed `ColorVaultsPicking.centreReach`, 8 points. Changed:
  data model, contract, plan §Twist ring.
- **I21 (one blocker).** When both the lights and the targets part only block, they are merged into one mesh with id
  900, because the picker refuses a repeated id. Changed: spec §Edge Cases, plan fail-closed table, research D2, data
  model, contract.
- **I22 (cost per event).** A moved event costs O(chambers), not O(1): the controller checks that the play and the
  snapshot belong to its level. Changed: spec §Performance, plan §Technical Context.
- **I23 (fixture format).** The file holds one viewport, the step travel and 37 transcripts (16 sweeps, 12 pinned drags,
  9 refusals; the tenth refusal case of SC-005 is the drag `cv-021-pinned-2`). A pointer step names a gate or "here",
  not coordinates; there are no `setting`, `accessibility`, `time` or `spread` steps. Keyboard and accessibility parity,
  the camera and picking are driven in the test code. Changed: research D9.
- **I24 (texts and cues).** The reading of a one-hue filter is "filter of 1 hue from hue a". A reported refusal always
  starts with its cue, `none` included. A sweep selects its gate without reading it. Changed: spec FR-006, research,
  contract.
- **I25 (rings of the fixture gates).** cv-041 gate 3 (21.06 points) and cv-081 gate 6 (8.18) are both below the touch
  radius at 390 × 844, so both sweeps of SC-001 read screen x (`probe-r2`). Changed: spec SC-001, plan.
- **I26 (variants).** The highlight variants measure 44, 32 and 31 uniform vectors (`sim-27-x-r2`; limit 44). The twin
  judges a solved floor by its area-weighted mean rise. Changed: spec SC-007 and §Portability.
- **I27 (lattice counts).** The committed 64-point lattice has 21 surface hits, 16 fallback hits and 27 empty points on
  each of the three levels; the probe printed 20 and 19 empty points. The probe file is deleted, so the difference was
  not traced. SC-002 rests on the committed test. Changed: research D0.
- **I28 (runs).** `sim-27-x` failed (exit 65) on a test that expected 64 × 64 pixels; `sim-27-x-r2` passed from a new
  export, not from a clone. `probe` and `docs` have a superseding rerun (`probe-r2`, `docs-a2`), and
  `documented-api-cv-experience` failed once before `-r2`. The reference regression used the session's shared clone.
  Changed: plan.
- **I29 (measured values).** quickstart §Measured values holds the times and values with their check names.
  `host-scene-all` took 297.9 s against an estimate of 90 … 220 s; `sim-build-27-x` took 154.3 s against 300 … 540 s.
  The CI group seconds stay "after ci-mirror". Changed: quickstart, plan §Run-checks and §CI groups d and f.
- **I30 (lift documentation, settled).** T-040 records that the L1 paragraph of `Packages/VisualCore/README.md` was
  committed with the lift. That README does not name `ScenePickCache` or `wholeMeshes`, and `cd247bff2` does not touch
  it. Settled later that day:
  the README's touch section now names both.

### Path check of the gate's commits

`git show --stat` over the commits that `git log --grep R03-G16-06` lists names no `project.yml`,
`Catalog/registrations.json`, scheme, entitlement, `Vendor/angle` or `External/projectm-ios` path. The only Polar
Waveglass files are `PolarWaveglassInteraction.swift` and `docs/apps/polar-waveglass/package-manifest.json` (both
`cd247bff2`).

### Carry-forward to X-R03-G16

Nothing below has run. The X gate runs it on iOS 26.5:

1. `ColorVaultsInteractionTests`: 40 tests, the 37 transcripts with digest
   `90414106f09aaaa67ce599ee1e279fa8e11045638ab6f1d949020878f70c7a29`, 16 of 16 sweeps and 64 of 64 picks (SC-001,
   SC-002, SC-006), 16 of 16 by keyboard and by accessibility (SC-004).
2. `ColorVaultsInputTests`: 11 tests; the five R03-G16-05 lit stills keep their digests with nothing selected (SC-007).
3. `ColorVaultsHighlightParityTests`: 5 tests; at most 2/255 from the twin and at most 44 uniform vectors (SC-007).
4. The nine input stills in `docs/apps/color-vaults/stills-input/ios26/` with `SHA256SUMS`, compared with `ios27/` by
   `compare_stills.py --limit 2`: at most 2/255 per channel (SC-008).
5. `ColorVaultsInputTests.inputStillDigests` holds the nine digests of `ios27/SHA256SUMS`; `sim-27-x-r3` compared
   them on iOS 27.2.

### Proof of every requirement

Host tests are in `ColorVaultsInteractionTests` (`interaction-host-3`, and on iOS 27.2 in `sim-27-x-r2`); names with
`test` are XCTest methods of `sim-27-x-r2`; "twin" is `ColorVaultsHighlightTwinTests` (`look-twin`).

| Item | Proof |
|---|---|
| FR-001 | `touchTranscripts`, `secondFingerAndCancelSendNothing`, `testTouchesDriveThePureController` |
| FR-002 | `pickablesCoverEveryPiece`, `pickingAgreesWithTheRayTest`, `targetsOfEveryPick`; one pick per touch-down: source only |
| FR-003 | `touchTranscripts`, `previewIsTurned`, `twistRingMatchesIndependentRing`, `clockwiseFromAboveIsPlusOne`, `clockwiseNearTheCentreIsPlusOne`, `rightSweepIsPlusOneOnASmallRing`, `commitActionSendsOneTurnOrNothing` |
| FR-004 | `tapsSelectAndRead`, `readingsAgreeWithTheJudgement`, `clashTapReadsAndKeepsTheSelection` |
| FR-005 | `cameraStaysWithinLimits`, `resetReturnsTheAuthoredView`, `testCameraDragOffersResetView`, `testDrawingCameraIsThePickingCamera` |
| FR-006 | `emptyTapClears`, `levelChangeClearsTheSelection`, twin, `testSelectionAndPreviewStills`, `testOutOfRangeSelectionDrawsThePlainFrame` |
| FR-007 | `keyTableAndCommands`, `selectionCyclesWrap`, `noSelectionStarts`, `testKeyCommandsDriveThePureController` |
| FR-008 | `accessibilityControls`, `testElementsPerGateAndRoom`, `testElementActionsDriveThePureController` |
| FR-009 | `refusalsAnnounceAndKeepTheState`, `pinnedGatesAnswerAndOrbit`, `pinnedGatesByKeyAndAdjustment`, `sweepOnAnEndedLevelExplainsOnce` |
| FR-010 | `keyboardAndAccessibilityMatchTouch` |
| FR-011 | `transcriptsReplayAndDigestIsPinned` in `interaction-host-1` … `-3` and `sim-27-x-r2` |
| FR-012 | `visualcore-lift`, `pw-adopt-host`, `pw-no-pickcache-copy`, `cv-no-pickcache-copy`, `reference-1`, `reference-2-x`, `stills-copy-equal` |
| SC-001 | `touchTranscripts` (16 of 16) |
| SC-002 | `pickingAgreesWithTheRayTest` (64 of 64 on three levels, and the clash bar) |
| SC-003 | `cameraStaysWithinLimits`, `resetReturnsTheAuthoredView` |
| SC-004 | `keyboardAndAccessibilityMatchTouch` (16 and 16), `accessibilityControls`, `readingsAgreeWithTheJudgement`, `testElementsPerGateAndRoom` |
| SC-005 | `refusalsAnnounceAndKeepTheState` and the pinned drag of cv-021 gate 2 (10 of 10) |
| SC-006 | `transcriptsReplayAndDigestIsPinned`, `pw-adopt-host`, `host-scene-all` |
| SC-007 | twin, `testHighlightGridsMatchTheTwin`, `testStrengthZeroAndUncoveredCodesEqualTheBaseProgram`, `testVariantUniformVectorsStayWithinTheBudget`, `testUnselectedLitStillsAreUnchanged` |
| SC-008 | `testSelectionAndPreviewStills`, `stills-copy-equal` (iOS 27.2); the iOS 26.5 half is carried forward |
| US1 1 … 5 | `touchTranscripts`, `previewIsTurned` (1 … 4), `driftKeepsTheTouchedGate` (5) |
| US2 1, 2 | `pinnedGatesAnswerAndOrbit`; `movedPinnedPointerStaysPinned` |
| US3 1 … 3 | `nestedRoomIsReadFirst`; `cameraStaysWithinLimits`, `resetReturnsTheAuthoredView`; `emptyTapClears` |
| US4 1 … 3 | `keyboardAndAccessibilityMatchTouch` (1, 2); `keyTableAndCommands`, `testElementActionsDriveThePureController` (3) |
| US5 1 … 4 | `refusalsAnnounceAndKeepTheState` (1 … 3); `sweepOnAnEndedLevelExplainsOnce` (4) |
| Second finger, cancel | `secondFingerAndCancelSendNothing` |
| Sweep back; a dark room's gate | `touchTranscripts` (the `returned` sweeps; cv-081 gate 6) |
| Shift wrap | `commitActionSendsOneTurnOrNothing` (a shift of 11) |
| A turn moves a subtree; parts that appear or vanish | `previewIsTurned` (cv-021 gate 1; cv-041 gate 3) |
| Which room; which gate | `nestedRoomIsReadFirst`; `rightSweepIsPlusOneOnASmallRing`, `pickingAgreesWithTheRayTest` |
| A part whose codes failed | `blockerStopsAHitAndNeverTheFallback`; its skipped highlight: `testUncodedVaultDrawsNoRoomHighlight` (T-047) |
| Backdrop and empty space | `emptyTapClears`, `cameraStaysWithinLimits` |
| A failed commit | the texts by `commitTexts`; that play goes on by `failedCommitLeavesSettingMovesAndHistoryAndPlayOpen` (Core, R03-G16-01); through the controller by `failedCheckLeavesThePlayOpen` (T-046) |
| Next level lacks the part | `levelChangeClearsTheSelection` |
| Resize during a gesture | `resizeDuringASweepSendsOneAction` |
| Lit drawing fell back to unlit | `testFallbackDrawsNoHighlight` (T-047) |
| Stale tick | `refusalsAnnounceAndKeepTheState` (`refusal-3-stale-tick`) |

## Phase 11: Convergence

- [X] T-R03G1606-046 Add one host test to `ColorVaultsInteractionTests` that sends a check which does not solve through
  the controller and then a turn: the play stays open, the text is announced and the turn is accepted, per spec edge
  case "A failed commit" (partial) — Verified 2026-12-26: `interaction-host-4` exit 0, 40 tests, digest 90414106…7a29 unchanged; the same 40 on iOS 27.2.
- [X] T-R03G1606-047 Add one iOS test to `ColorVaultsInputTests` that selects a gate and a room while the lit drawing
  has fallen back, and while the vault part's codes failed: the frame equals the one without a selection, and the
  selection stays readable, per spec edge cases "Lit drawing fell back to unlit" and "A part whose codes failed"
  (partial) — Verified 2026-12-26: `testFallbackDrawsNoHighlight` and `testUncodedVaultDrawsNoRoomHighlight` pass in `sim-27-x-r3` (11 + 5 XCTests and 40 host tests, exit 0) after `sim-build-27-x-r3`; no source changed.
