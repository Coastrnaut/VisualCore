# Tasks: R03-G01-01 — Harmonic Helix: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/harmonic-helix-core.md](contracts/harmonic-helix-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-01 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push at least once per gate, or every 30 minutes.
- **Order:** write the tests before the code they prove.
- **Ownership:**
  - Agent A drafts the Level and Field files and their tests.
  - Agent B drafts the Play and Puzzle files and their tests.
  - The lead owns Package.swift, CI, the documents, every run and every commit.
- **Fixtures:** fixed levels written in code, with no randomness except fixed seeds.

## Phase 1: Setup

- [X] T-R03G0101-001 Baseline: `--name baseline-host -- swift test --package-path Packages/VisualCore`. Re-verify — Verified 2026-12-03: VisualCore unchanged since R03-F08.host-full (exit 0, no VisualCore commits since); research §0 re-read
  research.md §0.
- [X] T-R03G0101-002 (lead) Create `Packages/ExperiencesRound03/Package.swift`: — Verified 2026-12-03: Packages/ExperiencesRound03/Package.swift (HarmonicHelixCore, tests); R03-G01-01.host-core exit=0
  - `swift-tools-version` 6.0, platforms iOS 26 and macOS 15.
  - A dependency on `../VisualCore`.
  - The library `HarmonicHelixCore` (path `HarmonicHelix/Core`), depending on VisualCoreMath and VisualCoreSimulation.
  - The test target `HarmonicHelixCoreTests` (path `HarmonicHelix/CoreTests`).
  - Header comments in the style of `ExperiencesRound02`.

  Proven by `host-core`.

## Phase 2: User Story 1 — an exact, versioned level (P1) 🎯

- [X] T-R03G0101-003 [P] [US1] Write tests first in — Verified 2026-12-03: HarmonicHelixLevelTests: 10 fixtures round-trip, 41 refusals with reason codes, fingerprints pinned; host-core exit=0
  `Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixLevelTests.swift` (agent A, Swift Testing):
  - 10 fixed levels round-trip byte for byte (sorted keys, LF).
  - Their fingerprints equal pinned constants, recorded from the first host run after two runs agree. Use the
    placeholder "RECORD" until then.
  - At least 12 refusals, each with its reason code:
    - schema 2;
    - an empty id or an id that is not a slug;
    - 0 spirals and 4 spirals;
    - rise 0 and rise 1,954;
    - samples 1 and samples 513;
    - 9 harmonics;
    - an amplitude out of range;
    - a dial pointing to a missing harmonic;
    - steps 3 and steps 2,048;
    - a start equal to steps;
    - a ring order gap;
    - a duplicate ring order;
    - ring radius 0;
    - volume radius 262,145;
    - budget 0 and budget 51;
    - spin 1,025.
- [X] T-R03G0101-004 [US1] Write `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixLevel.swift` (agent A), — Verified 2026-12-03: HarmonicHelixLevel.swift (research N3, N5); R03-G01-01.host-core exit=0
  following the contract and the data model ("rise 1 … 1,953; samples 2 … 512; steps power of two 4 … 1,024; radius
  1 … 262,144; budget 1 … 50; spin 0 … 1,024"). Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests`.

## Phase 3: User Story 3 — exact win predicate (P1)

- [X] T-R03G0101-005 [P] [US3] Write tests first in — Verified 2026-12-03: HarmonicHelixFieldTests: samples recomputed, dial and spin phases, 15 judgements equal a brute force, trace hashes pinned (equal to an independent Python port)
  `Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixFieldTests.swift` (agent A):
  - **Samples:**
    - Samples equal an in-test recomputation from `HarmonicKernel.sum` with the stated rounding.
    - A dial phase equals step · 65,536 / steps.
    - Spin adds spin · t.
  - **Judgements.** At least 8 fixed configurations, each equal to an in-test brute force over segments (exact integer
    reasoning plus `SegmentDistance` verdicts):
    - a win;
    - a ring missed by one step;
    - rings out of order;
    - a volume graze;
    - an uncertain ring, which does not pass;
    - an uncertain volume, which counts as touching;
    - a hold of 5;
    - a second win.
  - **Trace hash:** pinned with the same "RECORD" rule.
- [X] T-R03G0101-006 [US3] Write `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixField.swift` — Verified 2026-12-03: HarmonicHelixField.swift; R03-G01-01.host-core exit=0 (32 tests)
  (agent A), following clarifications 1–4. Evidence: `--name host-core-r2`.

## Phase 4: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0101-007 [P] [US2] [US4] Write tests first in — Verified 2026-12-03: HarmonicHelixPlayTests: 55-action script, 8 rejection reasons with unchanged fingerprints, commit outcomes, 14 undo/redo/restart restores
  `Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixPlayTests.swift` (agent B):
  - **Fixed script.** A script of at least 40 actions gives exactly the expected states and rejections. Every
    rejection leaves the fingerprint unchanged and carries its reason and cue. The rejections covered:
    - unknown dial;
    - turn by 0;
    - turn by more than steps;
    - set to steps;
    - budget exhausted;
    - level ended;
    - stale tick;
    - nothing to undo;
    - nothing to redo.
  - **Wrap and commit outcomes:**
    - A turn wraps 63 → 0.
    - A commit that solves gives `solved`.
    - A commit that does not solve, with moves left, gives `blocked`.
    - A commit that does not solve, with no moves left, gives `failed(.noMovesLeft)`.
    - A commit on a `certifiedImpossible` level gives `failed(.impossible)`.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo from `failed` and a
    restart that can be undone.
- [X] T-R03G0101-008 [US2] [US4] Write `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixPlay.swift` — Verified 2026-12-03: HarmonicHelixPlay.swift (fingerprint excludes lastTick, research N2); host-core exit=0
  (agent B), following the contract's action rules and clarification 5. Evidence: `--name host-core-r3`.

## Phase 5: User Story 5 — puzzle contract (P2)

- [X] T-R03G0101-009 [P] [US5] Write tests first in — Verified 2026-12-03: HarmonicHelixPuzzleTests: move order, wrap, isSolved equals judge on all 64 states, certify valid shortest 3, non-solving refused
  `Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixPuzzleTests.swift` (agent B):
  - The moves come in a fixed order: +1 then −1 for each dial.
  - `apply` wraps.
  - `isSolved` equals the judgement.
  - `PuzzleValidator.certify` on a small fixed level (2 dials of 8 steps, a solution of 3 moves) gives `valid` with
    shortest 3.
  - A level whose stated solution does not solve is not valid.
- [X] T-R03G0101-010 [US5] Write `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixPuzzle.swift` — Verified 2026-12-03: HarmonicHelixPuzzle.swift; host-core exit=0
  (agent B), following research D6. Evidence: `--name host-core-r4`.

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0101-011 Record the pinned fingerprints and trace hash: run the host tests twice, then pin. Then run — Verified 2026-12-03: pins recorded after two agreeing host runs; R03-G01-01.core-27-r2 and core-26-r2 exit=0, 32 tests each (core-27/26 exit 65: scheme name, research N1)
  `--name core-27` and `--name core-26` with `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03 --destination sim-27.2|sim-26.5 --action test --only-testing
  HarmonicHelixCoreTests` (SC-R03G0101-001, 007).
- [X] T-R03G0101-012 (lead) Add a `round03-host-tests` job to `.github/workflows/ci.yml`. It runs — Verified 2026-12-03: round03-host-tests job in ci.yml (YAML parses); R03-G01-01.ci-local exit=0
  `swift test --package-path Packages/ExperiencesRound03` with an SPM cache keyed on VisualCore and
  ExperiencesRound03. Run its command locally: `--name ci-local`.
- [X] T-R03G0101-013 Run `--name host-full -- swift test --package-path Packages/VisualCore`. VisualCore is unchanged, — Verified 2026-12-03: VisualCore unchanged since R03-F08.host-full exit=0 (no baseline rerun on an unchanged commit, owner 2026-11-14); public API check passes unchanged
  so its API baseline does not change.
- [X] T-R03G0101-014 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: R03-G01-01.reference-1 and reference-2 exit=0
- [X] T-R03G0101-015 Docs: update `docs/automatedtesting.md` (the new package and its commands) and the README (the — Verified 2026-12-03: docs/automatedtesting.md, README (R03-G01 row), path map entry Packages/ExperiencesRound03 done; docs exit=1 (path map still pending), docs-r2 exit=0
  Round 3 games row). Run `render_autocreator.py`, then `--name docs`.
- [X] T-R03G0101-016 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: R03-G01-01.script-tests exit=0 (run alone)
- [X] T-R03G0101-017 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: /speckit-converge clean (0 findings, nothing appended); sealed and recorded

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → {003 → 004 → 005 → 006 (A); 007 → 008, 009 → 010 (B, against the contract)} → 011 → 012 … 017.
The MVP is User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0101-001, 002, 003 | 003, 004 |
| FR-R03G0101-004 … 007 | 005, 006 |
| FR-R03G0101-008, 009 | 007, 008 |
| FR-R03G0101-010 | 009, 010 |
| FR-R03G0101-011 | 005, 011 |
| FR-R03G0101-012 | 002, 012, 014 |
