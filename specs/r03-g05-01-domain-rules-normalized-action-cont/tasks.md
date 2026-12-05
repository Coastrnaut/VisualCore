# Tasks: R03-G05-01 — Color Alchemy Spires: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/color-alchemy-spires-core.md](contracts/color-alchemy-spires-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `CellGrid.swift` and `CellGridTests.swift`.
  - Agent B: the Level and Field files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: the Colorfall Canyons adoption (`ColorfallCanyonsLevel.swift`, `ColorfallCanyonsGenerator.swift`), with
    no test edits.
  - The lead: Package.swift, the API baseline, the READMEs, the documents, installation, every run, every pin, every
    tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed `3a3459ae096a` is first
  used by the level compiler of R03-G05-03). Pins stay "RECORD" until two host runs agree.

## Phase 1: Setup

- [X] T-R03G0501-001 Baseline: record the last VisualCore host-full run (`X-R03-G04.visualcore-host`, 2026-12-04) and
  the follow-through check that covered the later VisualCore test change (`X-R03-G04.followthrough-catalog`, commit
  184e7ce0f) with `git log` on `Packages/VisualCore`; no baseline rerun on an unchanged commit. — Verified 2026-12-04: Packages/VisualCore last changed at 184e7ce0f (git log); X-R03-G04.visualcore-host exit 0 on f4b8dc1dd and X-R03-G04.followthrough-catalog exit 0 on 184e7ce0f cover it; no baseline rerun on an unchanged commit
- [X] T-R03G0501-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `ColorAlchemySpiresCore`, the target `ColorAlchemySpiresCore` (path `ColorAlchemySpires/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `ColorAlchemySpiresCoreTests` (path
  `ColorAlchemySpires/CoreTests`), with an "R03-G05-01" comment. Proven by `host-core`. — Verified 2026-12-04: ColorAlchemySpiresCore and ColorAlchemySpiresCoreTests targets build; R03-G05-01.host-core-r2 exit 0 (42 tests in 4 suites)

## Phase 2: Foundational — the shared cell grid and its adoption (blocks every story)

- [X] T-R03G0501-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/CellGridTests.swift`
  (agent A, Swift Testing): on every size 1 … 6 × 1 … 6, `index`, `row(of:)`, `column(of:)`, `contains`,
  `neighbours(of:)` (east, south, west, north), `rowCells` (west to east), `columnCells` (north to south) and `pairs`
  (row-major, east before south; first < second; count rows · (columns − 1) + (rows − 1) · columns) equal a
  brute-force evaluation over all cell pairs at Manhattan distance 1; `init?` refuses 0 rows, 0 columns, negative
  sizes and rows · columns > 65,536; out-of-range rows, columns and cells give nil or empty; `neighbours(of:)` equals
  Colorfall Canyons' rule copied into the test as a literal reference on every cell of 2 … 6 × 2 … 6. — Verified 2026-12-04: CellGridTests (7 tests: brute force on 1…6 × 1…6, Colorfall's rule literal on 2…6 × 2…6, refusals) pass in R03-G05-01.host-math exit 0 (277 VisualCoreMath tests in 31 suites)
- [X] T-R03G0501-004 Write `Packages/VisualCore/Sources/VisualCoreMath/CellGrid.swift` (agent A) following the
  contract ("rows ≥ 1, columns ≥ 1, rows · columns ≤ 65,536; cell = row · columns + column; row 0 north"), every
  declaration with `///` docs giving range, cost and determinism; no import beyond the module's own. Evidence:
  `--name host-math -- swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`. — Verified 2026-12-04: CellGrid.swift installed (no import, overflow-safe init); R03-G05-01.host-math exit 0
- [X] T-R03G0501-005 Adopt the shared grid (agent D): `ColorfallCanyonsLevel.neighbours(of:)` keeps its public
  signature and `///` doc and returns `CellGrid(rows: rows, columns: columns)?.neighbours(of: cell) ?? []`;
  `ColorfallCanyonsGenerator.Draft.neighbours(of:)` does the same (add `import VisualCoreMath` to the generator if
  missing). No test file is edited. Evidence: `--name host-adopter -- swift test --package-path
  Packages/ExperiencesRound02 --filter ColorfallCanyons`; every pin, golden, regression and solver result unchanged. — Verified 2026-12-04: ColorfallCanyonsLevel and Generator neighbours forward to CellGrid (generator gains import VisualCoreMath); no test edited; R03-G05-01.host-adopter exit 0 (268 tests in 23 suites, every pin unchanged)
- [X] T-R03G0501-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `CellGrid` and `CellPair`) and add their rows to
  `Packages/VisualCore/README.md`; if Colorfall Canyons has a package manifest by then, rewrite it
  (`check_package_manifest.py --experience … --write`) in the same commit. — Verified 2026-12-04: R03-G05-01.api exit 0 (5,392 declarations, undocumented 0; diff names only CellGrid and CellPair); README rows added; Colorfall Canyons has no package manifest (docs/apps/colorfall-canyons holds none), so none rewritten

## Phase 3: User Story 1 — an exact, versioned level (P1) 🎯

- [X] T-R03G0501-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresLevelTests.swift` (agent B):
  - 10 fixed levels (sizes 2 × 2 … 6 × 6, heights 1 … 3, with and without rocks, fixed spires and starting stacks,
    1 … 6 kinds, row and column beams) round-trip byte for byte (sorted keys, LF) and decode only canonical bytes;
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 12 refusals, each with its `r3-g05.*` reason code: schema 2; an id that is not a slug; rows 1 and 7;
    columns 7; heights 0 and 4; a cell list of the wrong length; a rock with discs; a fixed spire with none; a stack
    taller than the heights; a disc kind outside the tray; starting stacks over a kind's count; a transfer 0 and 12;
    a count 0 and 10; 7 kinds; a repeated transfer; kinds not ascending; a beam index outside the board; a beam
    height outside; a source 12; two beams on one line at one height; 0 and 13 beams; two fixed spires in conflict;
    a start already solved; budget 0 and 51; hold 6. — Verified 2026-12-04: ColorAlchemySpiresLevelTests pass with the 10 fingerprints pinned after two agreeing runs (host-core-b2, host-core-b3), about 50 refusals with r3-g05.* codes; R03-G05-01.host-core-r2 exit 0
- [X] T-R03G0501-008 [US1] Write `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresLevel.swift`
  (agent B) following the contract and the data model ("rows 2 … 6, columns 2 … 6, heights 1 … 3; transfer 1 … 11,
  count 1 … 9, 1 … 6 kinds, transfers distinct and ascending; 1 … 12 beams, at most one per line per height;
  budget 1 … 50; hold 7"), validating in the order of plan §Fail-closed paths, hues as `HueStep`. Evidence:
  `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests`. — Verified 2026-12-04: ColorAlchemySpiresLevel.swift installed (validation in the plan order, canonical decoding only); R03-G05-01.host-core-r2 exit 0

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G0501-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresFieldTests.swift` (agent B):
  - **Trace:** every beam's hues after each cell equal an independent evaluation with `(h + δ) % 12` on plain
    integers, for every beam of 3 fixed levels and several stackings.
  - **Judgements:** at least 8 fixed boards, each equal to the independent evaluation (conflicts re-found by brute
    force over all cell pairs at Manhattan distance 1): a win; a beam one step short; a stacking-order swap that
    turns the column beam instead of the row beam; a same-height conflict; a diagonal non-conflict; a
    different-height non-conflict; a fixed spire's contribution; a δ-11 wrap. The reported reason is the first wrong
    beam, else the first conflicting pair in `CellGrid.pairs` order at its lowest height.
  - **Tray:** `trayLeft` equals count minus the discs of that kind on plinths; fixed spires never count.
  - **Hashes:** `traceHash` of a fixed board and `judgementDigest` of a small level (≤ 4,096 reachable boards) are
    pinned by the "RECORD" rule; the digest is nil above 4,096 boards. — Verified 2026-12-04: ColorAlchemySpiresFieldTests pass: 11 judgement boards and 70 traces equal the independent evaluation, trace hash and cas-mix digest pinned, digest nil at 16,357 boards; R03-G05-01.host-core-r2 exit 0
- [X] T-R03G0501-010 [US3] Write `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresField.swift`
  (agent B) following clarifications 1–5, using `CellGrid`, `HueStep` and `StableHash`. Evidence:
  `--name host-core-r2`. — Verified 2026-12-04: ColorAlchemySpiresField.swift installed (HueStep.adding only, CellGrid pairs and lines, SpireMove list shared with the puzzle, implement-log I1); R03-G05-01.host-core-r2 exit 0

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0501-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections. Every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Invalid action. Rejections covered: unknown control
    (a cell outside the board, −1 and the cell count), a rock, a fixed spire (place and lift), an
    unknown kind, `trayEmpty`, `stackFull`, `stackEmpty`, `budgetExhausted`, `levelEnded` (place, lift and commit
    after `solved` and after `failed`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's
    state fingerprints, each followed by LF, is pinned ("RECORD" until two host runs agree; FR-R03G0501-011 replay).
  - **Acceptance scenarios** US2 AS1–AS4 and US3 AS1–AS2 exactly as written.
  - **Commit outcomes:** `solved`, `blocked(.wrongHue)`, `blocked(.conflict)`, `failed(.noMovesLeft)` and
    `failed(.impossible)` on a `certifiedImpossible` level; place and lift cost 1 move, the others none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints (tray and moves included), including
    undo from `failed`, undo from `solved`, an undone restart, and redo cleared by a new place. — Verified 2026-12-04: ColorAlchemySpiresPlayTests pass: a 63-action script (37 rejections, all 12 reasons and cues), the replay chain pinned, US2 AS1-AS4 and US3 AS1-AS2, 12 undo, redo and restart cases; R03-G05-01.host-core-r2 exit 0
- [X] T-R03G0501-012 [US2] [US4] Write
  `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPlay.swift` (agent C) following the
  contract's action rules and the validation order of FR-R03G0501-008; the state fingerprint excludes `lastTick`.
  Evidence: `--name host-core-r3`. — Verified 2026-12-04: ColorAlchemySpiresPlay.swift installed (FR-R03G0501-008 order, fingerprint without lastTick); R03-G05-01.host-core-r2 exit 0

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G0501-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresPuzzleTests.swift` (agent C):
  - moves in fixed order: plinths in row-major order, each giving place of every kind in kind order, then lift;
  - `apply` returns nil for no disc of that kind left, a full stack and a lift from an empty stack;
  - `isSolved` equals the judgement on every reachable state of a small level;
  - `PuzzleValidator.certify` on a small fixed level (a solution of 3 moves) gives `valid` with shortest 3;
  - a level whose stated solution does not solve is not valid. — Verified 2026-12-04: ColorAlchemySpiresPuzzleTests pass: move order, nil refusals, isSolved equal to the judgement on all 9 boards, certify valid with shortest 3, a non-solving witness refused; R03-G05-01.host-core-r2 exit 0
- [X] T-R03G0501-014 [US5] Write `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPuzzle.swift`
  (agent C) with rulesID `r03-g05-color-alchemy-spires`. Evidence: `--name host-core-r4`. — Verified 2026-12-04: ColorAlchemySpiresPuzzle.swift installed with rulesID r03-g05-color-alchemy-spires; R03-G05-01.host-core-r2 exit 0

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G0501-015 Record the pinned fingerprints, trace hash, judgement digest and replay chain after two agreeing
  host runs. Then run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    ColorAlchemySpiresCoreTests`;
  - `--name adopter-27` and `--name adopter-26`: `--package Packages/ExperiencesRound02 --scheme
    ExperiencesRound02-Package --only-testing ColorfallCanyonsCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/CellGridTests`.
  These cover SC-R03G0501-001, 007 and 008. — Verified 2026-12-04: pins recorded after two agreeing host runs (implement-log I3); core-27 and core-26 (42 tests in 4 suites), adopter-27 and adopter-26 (268 Colorfall tests in 23 suites), math-27 and math-26 (7 CellGrid tests) all exit 0
- [X] T-R03G0501-016 (lead) Confirm that the `round03-host-tests` job (unfiltered) covers
  `ColorAlchemySpiresCoreTests`, that the round-two host job's filter names `ColorfallCanyons`, and that the
  VisualCore host job runs `VisualCoreMathTests`; change no filter. Run the covering command locally:
  `--name ci-local`. — Verified 2026-12-04: ci.yml line 307 runs swift test --package-path Packages/ExperiencesRound03 unfiltered, line 114's round-two filter names ColorfallCanyons, line 97 runs the whole VisualCore package; no filter changed; R03-G05-01.ci-local exit 0
- [X] T-R03G0501-017 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/ColorAlchemySpires`. The shared grid's own `///` docs are proven by
  `check_public_api.py` ("undocumented: 0"). — Verified 2026-12-04: R03-G05-01.documented-api exit 0; R03-G05-01.api exit 0 (undocumented 0)
- [X] T-R03G0501-018 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-04: R03-G05-01.baseline-host, reference-1 and reference-2 exit 0
- [X] T-R03G0501-019 Docs: update `docs/automatedtesting.md` (the new target, the shared grid, the adoption and their
  commands) and the README (the R03-G05 row, the Colorfall adoption note, the package rows). Then
  `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-04: docs/automatedtesting.md (cell grid, adoption, fifth core target) and README (R03-G05 row, CellGrid rows) updated; R03-G05-01.docs exit 0
- [X] T-R03G0501-020 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: R03-G05-01.script-tests exit 0, run on their own
- [X] T-R03G0501-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last, seal and record. — Verified 2026-12-04: converge round 1 appended nothing (implement-log); R03-G05-01.catalog exit 0 (build_catalog.py --check last); seal and record follow

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → {005 (D); 006} → {007 → 008 → 009 → 010 (B); 011 → 012, 013 → 014 (C)}
→ 015 → 016 … 021.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first, then D's, and runs the adopter's pins before B's and C's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared grid with the adoption and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0501-001, 002, 003 | 007, 008 |
| FR-R03G0501-004 | 008, 010 (HueStep only) |
| FR-R03G0501-005 | 003, 004, 005, 006 |
| FR-R03G0501-006, 007 | 009, 010 |
| FR-R03G0501-008, 009 | 011, 012 |
| FR-R03G0501-010 | 013, 014 |
| FR-R03G0501-011 | 009, 011, 015 |
| FR-R03G0501-012 | 002, 016 |
| SC-R03G0501-001 … 008 | 003, 005, 007, 009, 011, 013, 015, 016, 018 |
