# Tasks: R03-G03-01 — Prism Symphony: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/prism-symphony-core.md](contracts/prism-symphony-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-01 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Pushes stay held while the
  BLOCKED_OWNER_ACTION of `docs/release/owner-push-blocked-2026-12-03.md` is open; every commit is local until then.
- **Order:** write the tests before the code they prove.
- **Ownership:**
  - Agent A drafts the shared `HueRing.swift` and `HueRingTests.swift` in a scratchpad copy.
  - Agent B drafts the Level and Field files and their tests in a scratchpad copy, against the contract.
  - Agent C drafts the Play and Puzzle files and their tests in a scratchpad copy, against the contract.
  - The lead owns Package.swift, the API baseline, the READMEs, the documents, installation, every run, every pin,
    every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source.

## Phase 1: Setup

- [X] T-R03G0301-001 Baseline: record the last VisualCore host-full run on the current VisualCore sources
  (X-R03-G02.visualcore-host and followthrough-catalog, 2026-12-03) with `git log` on `Packages/VisualCore`; no
  baseline rerun on an unchanged commit. research.md §0. — Verified 2026-12-03: VisualCore sources last changed before X-R03-G02 (git log); X-R03-G02.visualcore-host exit 0 on them; no baseline rerun on an unchanged commit
- [X] T-R03G0301-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `PrismSymphonyCore`, the target `PrismSymphonyCore` (path `PrismSymphony/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `PrismSymphonyCoreTests` (path `PrismSymphony/CoreTests`), with an
  "R03-G03-01" comment. Proven by `host-core`. — Verified 2026-12-03: PrismSymphonyCore and PrismSymphonyCoreTests targets build; R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)

## Phase 2: Foundational — the shared hue and chord kernel (blocks every story)

- [X] T-R03G0301-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/HueRingTests.swift`
  (agent A, Swift Testing, suites `HueStepTests` and `ChordKindTests`):
  - `HueStep(_:)` accepts 0 … 11 and refuses −1 and 12; `HueStep(wrapping:)` maps −13, −1, 12, 25 to 11, 11, 0, 1;
  - all 144 pairs: `adding` equals (a + b) mod 12; `difference(to:)` is in −5 … 6 and `a.adding(d) == b`;
    `distance(to:)` is |difference| (0 … 6) and symmetric;
  - the 12 glyphs are distinct, with shape = rawValue / 3 (0 … 3) and marks = rawValue % 3 + 1; every `name` and
    glyph `text` is non-empty and distinct;
  - the six kinds' intervals are [0,4,7], [0,3,7], [0,3,6], [0,4,8], [0,5,7], [0,5,10]; for every kind and every
    root, `roots(sounding: steps(root:))` contains that root, in any order of the three steps; augmented returns three
    roots; a set with a repeated step or of size ≠ 3 returns []. — Verified 2026-12-03: 8 tests in HueStepTests and ChordKindTests pass (R03-G03-01.host-math exit 0, 241 VisualCoreMath tests)
- [X] T-R03G0301-004 Write `Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift` (agent A) following the contract:
  `HueGlyph`, `HueStep` ("rawValue 0 … 11"), `ChordKind` (six cases, `String` raw values), every declaration with
  `///` docs giving range, cost and determinism; no imports. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter VisualCoreMathTests`. — Verified 2026-12-03: HueRing.swift installed; R03-G03-01.host-math exit 0
- [X] T-R03G0301-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`) and add `HueStep`, `HueGlyph`, `ChordKind` rows to
  `Packages/VisualCore/README.md` (the VisualCoreMath row and a short section). — Verified 2026-12-03: baseline +20 lines (HueGlyph, HueStep, ChordKind only); R03-G03-01.api exit 0; VisualCore README row and section

## Phase 3: User Story 1 — an exact, versioned level (P1) 🎯

- [X] T-R03G0301-006 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyLevelTests.swift` (agent B, Swift Testing):
  - 10 fixed levels round-trip byte for byte (sorted keys, LF) and decode only canonical bytes;
  - their fingerprints equal pinned constants, recorded from the first host run after two runs agree ("RECORD" until
    then);
  - at least 12 refusals, each with its reason code: schema 2; an id that is not a slug; 0 and 25 prisms; a transfer
    of 0 and of 12; an unsorted or repeated allowed list; a start past the list; no adjustable prism; 2 and 4 voices;
    a source of 12; an empty path and a path of 13; a path naming a missing prism or one prism twice; 0 and 7
    junctions; a junction position past its path's end; positions that decrease from one junction to the next; two
    junctions alike; a last junction not at the path ends; a neighbour pair within one voice, repeated in either order
    or already implied by a shared prism; 33 neighbour pairs; budget 0 and 51; hold 6;
  - `impliedPairs` lists, for each prism in order, the outgoing positions of the voices through it as (A, B), (A, C),
    (B, C). — Verified 2026-12-03: PrismSymphonyLevelTests: 10 round trips, 10 pinned fingerprints, 50+ refusals; R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)
- [X] T-R03G0301-007 [US1] Write `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyLevel.swift` (agent B)
  following the contract and the data model ("allowed sorted distinct 1 … 11; 1 entry fixed, 2 … 11 adjustable; 1 …
  24 prisms, at least one adjustable; exactly 3 voices; source 0 … 11; path 1 … 12, no prism twice; 1 … 6 junctions;
  0 … 32 neighbour pairs; budget 1 … 50; hold 5"). Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests`. — Verified 2026-12-03: R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G0301-008 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyFieldTests.swift` (agent B):
  - **Hues:** equal an in-test recomputation by explicit integer sums mod 12 for every position of 3 fixed levels;
    `transfers` equals `allowed[index]` per prism;
  - **Judgements:** at least 8 fixed settings, each equal to an independent brute force (hues by explicit sums;
    chords by sorting the three hues against all 12 roots of the kind): a win; a chord missed by one prism step; a
    listed neighbour conflict; the right kind at the wrong fixed root; a transposed win at an any-root junction;
    augmented symmetry; a repeated hue at a junction; a conflict implied by a shared prism. The reported reason
    follows the precedence (first unsounded junction, else first conflict in listed-then-implied order);
  - **Digest:** `judgementDigest` of a small level (≤ 4,096 settings) is pinned with the "RECORD" rule and is nil for
    a level of more than 4,096 settings. — Verified 2026-12-03: PrismSymphonyFieldTests: 768 hue checks, 14 judgements vs brute force, digest pinned, nil above 4,096; R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)
- [X] T-R03G0301-009 [US3] Write `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyField.swift` (agent B)
  following clarifications 1–3 and the second pass, using `HueStep` and `ChordKind`. Evidence: `--name host-core-r2`. — Verified 2026-12-03: R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0301-010 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections; every rejection leaves the fingerprint
    unchanged and carries its reason and cue. Rejections covered: unknown control; fixed prism; turn by 0 and by 2;
    set to an index past the list and to −1; budget exhausted; level ended (turn, set and commit after `solved` and
    after `failed`); stale tick; nothing to undo; nothing to redo;
  - **Wrap and commit outcomes:** a turn wraps from the last index to 0 and from 0 to the last; a set to the current
    index costs 1 move; commit gives `solved`, `blocked(.unsoundedChord)`, `blocked(.conflict)`,
    `failed(.noMovesLeft)`, and `failed(.impossible)` on a `certifiedImpossible` level;
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo from `failed`, undo from
    `solved`, an undone restart, and redo cleared by a new turn. — Verified 2026-12-03: PrismSymphonyPlayTests: 58-action script, 23 rejections (all 9 reasons) with unchanged fingerprints, 15 undo/redo/restart cases; R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)
- [X] T-R03G0301-011 [US2] [US4] Write `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPlay.swift`
  (agent C) following the contract's action rules; the state fingerprint excludes `lastTick`. Evidence:
  `--name host-core-r3`. — Verified 2026-12-03: R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G0301-012 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyPuzzleTests.swift` (agent C):
  - moves in fixed order (adjustable prisms in level order; −1 then +1 each); `apply` wraps; `isSolved` equals the
    judgement on every state of a small level;
  - `PuzzleValidator.certify` on a small fixed level (a solution of 3 moves) gives `valid` with shortest 3;
  - a level whose stated solution does not solve is not valid. — Verified 2026-12-03: PrismSymphonyPuzzleTests: certify valid with shortest 3, unsolving witness refused; R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)
- [X] T-R03G0301-013 [US5] Write `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPuzzle.swift` (agent C)
  following research D8. Evidence: `--name host-core-r4`. — Verified 2026-12-03: R03-G03-01.host-core-r2 exit 0 (40 tests in 4 suites)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G0301-014 Record the pinned fingerprints and the judgement digest after two agreeing host runs, then run
  `--name core-27` and `--name core-26` with `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  PrismSymphonyCoreTests`, and `--name math-27`, `--name math-26` with `--package Packages/VisualCore --scheme
  VisualCore-Package --only-testing VisualCoreMathTests` (SC-R03G0301-001, 007). — Verified 2026-12-03: 10 fingerprints and the judgement digest pinned after two agreeing host runs; core-27 and core-26 40 tests pass with the pins; math-27 and math-26 pass (HueStepTests, ChordKindTests)
- [X] T-R03G0301-015 (lead) Confirm that the `round03-host-tests` job (`swift test --package-path
  Packages/ExperiencesRound03`, no filter, analysis 2026-12-03) covers `PrismSymphonyCoreTests` and that the VisualCore
  host job runs `VisualCoreMathTests`; change no filter. Run the covering command locally: `--name ci-local`. — Verified 2026-12-03: round03-host-tests runs the whole package unfiltered; R03-G03-01.ci-local exit 0 (PrismSymphonyCoreTests 40 among 553 tests); the VisualCore job runs the whole package (baseline-host)
- [X] T-R03G0301-016 (lead) Documented-API check for the game sources: `--name documented-api -- python3
  scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PrismSymphony` (the tool takes one consumer
  directory; the kernel's own `///` docs are proven by `check_public_api.py`, "undocumented: 0"). — Verified 2026-12-03: R03-G03-01.documented-api exit 0; R03-G03-01.api reports 0 undocumented
- [X] T-R03G0301-017 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-03: R03-G03-01.baseline-host exit 0 (swift test Packages/VisualCore); reference-1 and reference-2 exit 0 (7 of 7)
- [X] T-R03G0301-018 Docs: update `docs/automatedtesting.md` (the new target, the shared kernel and their commands)
  and the README (the R03-G03 row and the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-03: docs/automatedtesting.md entry and date; README path map (R03-G03 row at record); R03-G03-01.docs exit 0
- [X] T-R03G0301-019 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: R03-G03-01.script-tests exit 0 (run alone)
- [X] T-R03G0301-020 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: converge round 1 appended nothing (all FR/SC covered by passing checks)

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 → 005 (A) → {006 → 007 → 008 → 009 (B); 010 → 011, 012 → 013 (C)} → 014 → 015 … 020.
Agents B and C code against the contract of A while A runs, so all three draft in parallel; the lead installs A's
files first. No agent builds or commits. The MVP is the shared kernel with User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0301-001, 002, 003 | 006, 007 |
| FR-R03G0301-004 | 003, 004, 005, 016 |
| FR-R03G0301-005 … 007 | 008, 009 |
| FR-R03G0301-008, 009 | 010, 011 |
| FR-R03G0301-010 | 012, 013 |
| FR-R03G0301-011 | 008, 010, 014 |
| FR-R03G0301-012 | 002, 015 |
| SC-R03G0301-001 … 008 | 003, 006, 008, 010, 012, 014, 015, 017 |
