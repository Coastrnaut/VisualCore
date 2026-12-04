# Tasks: R03-G04-01 — Harmonic Archipelago: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/harmonic-archipelago-core.md](contracts/harmonic-archipelago-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-01 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Pushes stay held while the
  BLOCKED_OWNER_ACTION of `docs/release/owner-push-blocked-2026-12-03.md` is open; every commit is local until then.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain (X-R03-G03) runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Project structure):**
  - Agent A: the shared `GridPoint.swift`, `StandingMode.swift`, `PolylineCourse.swift` and their three test files.
  - Agent B: the Level and Field files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: the Helix and Ripple adoptions (`HarmonicHelixField.swift`, `HarmonicHelixLevel.swift`,
    `HarmonicHelixCompiler.swift`, `RippleClockworkLevel.swift`), with no test edits.
  - The lead: Package.swift, the API baseline, the READMEs, the documents, installation, every run, every pin, every
    tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (every test is deterministic by construction; the
  catalogue's golden seed `8d4a4d38325e` is first used by the level compiler of R03-G04-03).

## Phase 1: Setup

- [x] T-R03G0401-001 Baseline: record the last VisualCore host-full run on the current VisualCore sources
  (`X-R03-G03.visualcore-host`, 2026-12-04, at `Packages/VisualCore` revision 5abe0bf89) with `git log` on
  `Packages/VisualCore`; no baseline rerun on an unchanged commit. — Verified 2026-12-04: VisualCore sources last changed at 5abe0bf89 (git log); X-R03-G03.visualcore-host exit 0 on them; no baseline rerun on an unchanged commit
- [x] T-R03G0401-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `HarmonicArchipelagoCore`, the target `HarmonicArchipelagoCore` (path `HarmonicArchipelago/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `HarmonicArchipelagoCoreTests` (path
  `HarmonicArchipelago/CoreTests`), with an "R03-G04-01" comment. Proven by `host-core`. — Verified 2026-12-04: HarmonicArchipelagoCore and HarmonicArchipelagoCoreTests targets build; R03-G04-01.host-core exit 0 (46 tests in 4 suites)

## Phase 2: Foundational — the shared pieces and both adoptions (blocks every story)

- [x] T-R03G0401-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/GridPointTests.swift`,
  `StandingModeTests.swift` and `PolylineCourseTests.swift` (agent A, Swift Testing):
  - **GridPoint:** encodes as `{"x":…,"y":…,"z":…}` with sorted keys, byte-equal to the bytes Helix and Ripple encode
    today for the same point (fixture literals); `vector` is exact; `roundedQuotient` rounds ±0.5 away from zero and
    equals Helix's two helpers on ±(0 … 2⁴⁸) samples at divisors 2³⁰, 3 and 7 (analysis A1).
  - **StandingMode:** `init?` refuses mode 0 and 9, an odd amplitude, amplitude 0 and 32,770, and phase 65,536.
    `terms(tick:drift:)` gives 2 terms of frequency n and amplitude A/2, with phases θ_t and (65,536 − θ_t) mod
    65,536, where θ_t = (θ + n · Ω · t) mod 65,536. Their kernel sum at `kernelTick(sample: k, segments: M)` equals an
    independent evaluation (2 · A/2 · sin · cos in exact rational arithmetic over the kernel's own `sinCos` values),
    within `HarmonicKernel.errorBound`, for M = 8, 16, 32, n = 1 … 8, 16 phases and t = 0, 3, 6.
  - **PolylineCourse:**
    - Sphere entries: the first segment whose verdict is inside, never an uncertain one. `inOrder` is false when two
      stones share an entry segment or when the entries decrease.
    - Capsule contact: the first contact in segment order, then capsule order. It is reported for inside and for
      uncertain. A sphere-capsule (a = b) is covered. A thin capsule between two samples is caught (tunnelling).
    - `firstClose`: the pair order. It is nil at clearance 0. The exempt start and end segments are skipped. An
      uncertain case is reported.
    - Every case agrees with a brute-force distance computed at a 64-step subdivision of each segment, except the
      cases built on purpose to sit inside the uncertainty band, which are named as such. — Verified 2026-12-04: GridPointTests, StandingModeTests and PolylineCourseTests pass (R03-G04-01.host-math exit 0, 256 VisualCoreMath tests in 28 suites)
- [x] T-R03G0401-004 Write `Packages/VisualCore/Sources/VisualCoreMath/GridPoint.swift`, `StandingMode.swift` and
  `PolylineCourse.swift` (agent A) following the contract ("mode 1 … 8, amplitude even 2 … 32,768, phase
  0 … 65,535; segments 8, 16 or 32"), every declaration with `///` docs giving range, cost and determinism; imports
  only within VisualCoreMath. Evidence: `--name host-math -- swift test --package-path Packages/VisualCore --filter
  VisualCoreMathTests`. — Verified 2026-12-04: GridPoint.swift, StandingMode.swift and PolylineCourse.swift installed; R03-G04-01.host-math exit 0
- [x] T-R03G0401-005 Adopt the shared pieces (agent D): delete the `GridPoint` struct from
  `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixLevel.swift` and
  `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkLevel.swift`. Replace `entrySegment` and
  `firstContact` in `HarmonicHelixField.swift` (`spiralTick`) with `PolylineCourse.entries` and `firstContact`, with
  rings as `CourseSphere`s and volumes as `CourseCapsule`s in their stored order. `HelixContact` and `HelixJudgement`
  are unchanged. `HarmonicHelixField.rounded` and `HarmonicHelixCompiler.roundedQuotient` forward to
  `GridPoint.roundedQuotient` (analysis A1). No test file is edited. Evidence:
  - `--name host-adopters` runs the round-three host tests filtered to `HarmonicHelix`, then to `RippleClockwork`;
    every pin, trace hash, digest and curriculum must be unchanged.
  - `--name package-delta` runs `check_package_manifest.py` for both games with `--since` the base revision,
    allowing only the adopted files. — Verified 2026-12-04: R03-G04-01.host-adopters exit 0 (Helix and Ripple suites, every pin unchanged); package-delta and package-delta-ripple exit 0 naming only the adopted files (implement-log I1: two imports)
- [x] T-R03G0401-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `GridPoint` (with `roundedQuotient`), `StandingMode`,
  `CourseSphere`, `CourseCapsule`, `CourseContact`, `CourseClosePair` and `PolylineCourse`) and add their rows to
  `Packages/VisualCore/README.md`; rewrite the Helix and Ripple package manifests (`check_package_manifest.py
  --experience … --write`) in the same commit. — Verified 2026-12-04: R03-G04-01.api exit 0 (5,096 declarations, undocumented 0; only the shared names added); README rows; both package manifests rewritten

## Phase 3: User Story 1 — an exact, versioned level (P1) 🎯

- [x] T-R03G0401-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoLevelTests.swift` (agent B):
  - 10 fixed levels (2 … 8 islands, 1 … 8 bridges, all three segment counts, with and without stones, volumes and
    clearance) round-trip byte for byte (sorted keys, LF) and decode only canonical bytes;
  - their fingerprints equal pinned constants, recorded from the first host run after two runs agree ("RECORD" until
    then);
  - at least 12 refusals, each with its `r3-g04.*` reason code: schema 2; an id that is not a slug; 1 and 9 islands;
    an anchor outside the box; amplitude odd, 0 and 32,770; a mode 0 or 9; an unsorted or repeated mode list; a
    start mode past the list; steps 3 and 32; a start step past the ring; no adjustable island; 0 and 9 bridges; a
    bridge to itself, to a missing island, or repeating a pair (either direction); segments 12; 3 fixed modes; a
    stone order that skips or repeats, on a missing bridge, radius 0; 7 stones on one bridge and 25 in all; 17
    volumes; a volume radius 0; clearance 100,001; drift 513; budget 0 and 51; hold 6. — Verified 2026-12-04: HarmonicArchipelagoLevelTests pass with the 10 fingerprints pinned after two agreeing runs (R03-G04-01.host-core exit 0)
- [x] T-R03G0401-008 [US1] Write `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoLevel.swift`
  (agent B) following the contract and the data model ("islands 2 … 8, at least one adjustable; modes sorted distinct
  1 … 8; steps 1, 4, 8 or 16; amplitude even 2 … 32,768; bridges 1 … 8, segments 8, 16 or 32, fixed 0 … 2; stones
  ≤ 6 per bridge, ≤ 24; volumes ≤ 16; clearance 0 … 100,000; drift 0 … 512; budget 1 … 50; hold 7"). Evidence:
  `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests`. — Verified 2026-12-04: HarmonicArchipelagoLevel.swift installed; R03-G04-01.host-core exit 0

## Phase 4: User Story 3 — exact win predicate (P1)

- [x] T-R03G0401-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoFieldTests.swift` (agent B):
  - **Samples:** samples 0 and M equal the anchors, and every other sample equals an in-test recomputation. The base
    line is rounded half away from zero, the island modes are taken at k and M − k, and the fixed modes at k. The
    recomputation covers every bridge of 3 fixed levels at ticks 0 and 6. A reversed bridge (stored j → i, with its
    fixed modes mirrored) gives the same samples in reverse order. Changing one island's mode changes every bridge
    of that island and no other.
  - **Judgements:** at least 8 fixed settings, each equal to an independent evaluation (samples recomputed;
    contacts by 64-step brute force):
    - a win;
    - a stone missed by one phase step;
    - stones passed out of order;
    - two stones on one segment;
    - a grazing (uncertain) volume contact;
    - a crossing within the clearance;
    - a shared-island exemption;
    - a win at tick 0 that fails at tick 4 by the drift, reported as tick 4.
    The reported reason follows the precedence: missed stone, else touched volume, else crossing.
  - **Hashes:** `traceHash` of a fixed setting and `judgementDigest` of a small level (≤ 4,096 settings) are pinned
    by the "RECORD" rule. The digest is nil for a level of more than 4,096 settings. — Verified 2026-12-04: HarmonicArchipelagoFieldTests pass with the trace hash and digest pinned (R03-G04-01.host-core-r2 exit 0)
- [x] T-R03G0401-010 [US3] Write `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoField.swift`
  (agent B) following clarifications 1–5 and the second pass, using `StandingMode`, `PolylineCourse`, `GridPoint` and
  `HarmonicKernel`. Evidence: `--name host-core-r2`. — Verified 2026-12-04: HarmonicArchipelagoField.swift installed (implement-log I11: joined helper); R03-G04-01.host-core-r2 exit 0

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [x] T-R03G0401-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections. Every rejection leaves the fingerprint
    unchanged and carries its reason and cue. Rejections covered:
    - unknown control;
    - fixed island, for both a mode tune and a phase tune;
    - a tune by 0 and by 2;
    - a set to an index past the list and to −1, and a set to step S and to −1;
    - budget exhausted;
    - level ended: a tune, set and commit after `solved`, and after `failed`;
    - stale tick;
    - nothing to undo, and nothing to redo.
  - **Wrap and commit outcomes:**
    - a mode tune wraps last → 0 and 0 → last, and a phase tune wraps S − 1 → 0;
    - a set to the current value costs 1 move;
    - commit gives `solved`, `blocked(.missedStone)`, `blocked(.touchedVolume)`, `blocked(.crossing)` and
      `failed(.noMovesLeft)`, plus `failed(.impossible)` on a `certifiedImpossible` level.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints. They include undo from `failed`, undo
    from `solved`, an undone restart, and redo cleared by a new tune. — Verified 2026-12-04: HarmonicArchipelagoPlayTests pass: a 64-action script, 16 undo, redo and restart cases (R03-G04-01.host-core-r3 exit 0)
- [x] T-R03G0401-012 [US2] [US4] Write
  `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPlay.swift` (agent C) following the
  contract's action rules and the validation order of FR-R03G0401-008; the state fingerprint excludes `lastTick`. Evidence: `--name host-core-r3`. — Verified 2026-12-04: HarmonicArchipelagoPlay.swift installed; R03-G04-01.host-core-r3 exit 0

## Phase 6: User Story 5 — puzzle contract (P2)

- [x] T-R03G0401-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoPuzzleTests.swift` (agent C):
  - moves in fixed order: adjustable islands in level order, each giving mode −1, mode +1, phase −1, phase +1, but
    only the controls the island has;
  - `apply` wraps;
  - `isSolved` equals the judgement on every state of a small level;
  - `PuzzleValidator.certify` on a small fixed level (a solution of 3 moves) gives `valid` with shortest 3;
  - a level whose stated solution does not solve is not valid. — Verified 2026-12-04: HarmonicArchipelagoPuzzleTests pass (R03-G04-01.host-core-r4 exit 0)
- [x] T-R03G0401-014 [US5] Write `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPuzzle.swift`
  (agent C) with rulesID `r03-g04-harmonic-archipelago`. Evidence: `--name host-core-r4`. — Verified 2026-12-04: HarmonicArchipelagoPuzzle.swift installed; R03-G04-01.host-core-r4 exit 0

## Phase 7: Platforms, CI, regression and close

- [x] T-R03G0401-015 Record the pinned fingerprints, trace hash and judgement digest after two agreeing host runs.
  Then run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    HarmonicArchipelagoCoreTests`;
  - `--name adopters-27` and `--name adopters-26`: the same with `HarmonicHelixCoreTests` and
    `RippleClockworkCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/GridPointTests VisualCoreMathTests/StandingModeTests VisualCoreMathTests/PolylineCourseTests`.
  These cover SC-R03G0401-001, 007 and 008. — Verified 2026-12-04: pins recorded after two agreeing host runs; core-27 and core-26 (46 tests), adopters-27 and adopters-26 (28 Helix and Ripple suites), math-27 and math-26 (15 tests in 3 suites) all exit 0
- [x] T-R03G0401-016 (lead) Confirm that the `round03-host-tests` job (`swift test --package-path
  Packages/ExperiencesRound03`, no filter) covers `HarmonicArchipelagoCoreTests` and that the VisualCore host job runs
  `VisualCoreMathTests`; change no filter. Run the covering command locally: `--name ci-local`. — Verified 2026-12-04: ci.yml round03-host-tests runs swift test --package-path Packages/ExperiencesRound03 unfiltered and the VisualCore host job runs the whole package; no filter changed; R03-G04-01.ci-local exit 0
- [x] T-R03G0401-017 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/HarmonicArchipelago`. The shared pieces' own `///` docs are proven by
  `check_public_api.py` ("undocumented: 0"). — Verified 2026-12-04: R03-G04-01.documented-api exit 0; R03-G04-01.api exit 0 (undocumented 0)
- [x] T-R03G0401-018 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-04: R03-G04-01.baseline-host, reference-1 and reference-2 exit 0
- [x] T-R03G0401-019 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces, the adoptions and
  their commands) and the README (the R03-G04 row, the Helix and Ripple adoption note, the package rows). Then
  `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-04: docs/automatedtesting.md and README updated; R03-G04-01.docs-r2 exit 0 (the first docs run failed on ticks without a Verified note, since fixed)
- [x] T-R03G0401-020 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: R03-G04-01.script-tests exit 0, run on their own
- [x] T-R03G0401-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-04: converge round 1 appended T-R03G0401-022 (done, implement-log I13); converge round 2 appended nothing; catalog check, seal and record follow

No `[device]` or `[owner]` task applies: this kernel is pure logic, so there are no device assertions to schedule
after the round lock and no real-world evidence IDs.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → {005 (D); 006} → {007 → 008 → 009 → 010 (B); 011 → 012, 013 → 014 (C)}
→ 015 → 016 … 021.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first, then D's, and runs the adopters' pins before B's and C's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared pieces with the adoptions and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0401-001, 002, 003 | 007, 008 |
| FR-R03G0401-004 | 003, 004, 006 |
| FR-R03G0401-005 | 003, 004, 005, 006 |
| FR-R03G0401-006, 007 | 009, 010 |
| FR-R03G0401-008, 009 | 011, 012 |
| FR-R03G0401-010 | 013, 014 |
| FR-R03G0401-011 | 009, 011, 015 |
| FR-R03G0401-012 | 002, 016 |
| SC-R03G0401-001 … 008 | 003, 005, 007, 009, 011, 013, 015, 016, 018 |

## Phase 8: Convergence

- [x] T-R03G0401-022 Pin the replay per FR-R03G0401-011 (partial). In
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoPlayTests.swift`,
  `fixedScriptReplaysToTheSameFingerprints` also checks the SHA-256 (`StableHash`) of the script's state fingerprints,
  each followed by LF, against a pinned constant. The constant is "RECORD" until two host runs agree. Evidence:
  `--name host-core-r5` on the host, then `--name core-27-r2` and `--name core-26-r2` on the simulators. — Verified 2026-12-04: script chain 9d4998364feb… pinned after two agreeing host runs; host-core-r5, core-27-r2 and core-26-r2 exit 0 (46 tests in 4 suites each)
