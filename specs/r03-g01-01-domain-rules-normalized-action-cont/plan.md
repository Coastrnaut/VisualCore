# Implementation Plan: R03-G01-01 — Harmonic Helix: domain rules and normalized action contract

**Branch**: `r03-g01-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**: 2026-12-03
| **Spec**: [spec.md](spec.md)

## Summary

This feature creates `Packages/ExperiencesRound03`, modelled on `ExperiencesRound02` (feature 301), with the pure rule
kernel `HarmonicHelixCore`:

- a versioned integer level with canonical encoding and fingerprint;
- exact spiral samples from R03-F03's `HarmonicKernel`, rounded to grid units;
- ring and capsule tests through `SegmentDistance` verdicts;
- the hold predicate at spin ticks 0 … 5;
- normalized actions with typed rejections, play with undo, redo and restart;
- a `PuzzleRules` conformance.

The host tests run on the macOS host. The simulator package tests prove the fingerprints and trace hashes on both
runtimes. CI gains a host-test job for the new package.

## Technical Context

- **Language/Version:** Swift 6.
- **Primary Dependencies:**
  - VisualCoreMath: `HarmonicKernel`, `Harmonic`, `SegmentDistance`, `Segment3`, `Vec3`, `StableHash`.
  - VisualCoreSimulation: `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`, `FairnessBudget`.
- **Storage:** none. The level encoding is a value; persistence comes in a later feature.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing HarmonicHelixCoreTests`.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement under 1 ms on the host, measured and not asserted. Each test class runs in
  under 30 s.
- **Constraints:** integer truth; no Foundation in the rules except `Data` and `JSONEncoder`/`JSONDecoder` for the
  encoding; no app target.
- **Scale/Scope:** 4 source files, 4 test files, 1 package manifest, 1 CI job.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | Game module, not part of the VisualCore public API. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Brute-force references and fixed scripts written before the code. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pinned fingerprints and a trace hash on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. Status reasons are describable as text. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | All limits are validated on load. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G01. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture

```text
HarmonicHelixLevel (schema 1, integer) ── encode/decode, fingerprint (StableHash) ── validate → HarmonicHelixError
HarmonicHelixField.samples(spiral, dials, spinTick) ── HarmonicKernel.sum (Q30) → round to grid → [GridPoint]
HarmonicHelixField.judge(level, dials) ── per tick 0…hold−1: rings (SegmentDistance.squared(point:segment:) → verdict)
                                          volumes (SegmentDistance.squared(segment, axis) → verdict) → Judgement
HarmonicHelixPlay (state, history) ── apply(HarmonicHelixAction) → .accepted(state) | .rejected(ActionRejected)
HarmonicHelixPuzzle: PuzzleRules (State = dial steps, Move = (dial, ±1)) ── PuzzleValidator.certify (R03-G01-02)
```

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                             new  (lead)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixLevel.swift               new  (agent A)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixField.swift               new  (agent A)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixPlay.swift                new  (agent B)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixPuzzle.swift              new  (agent B)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixLevelTests.swift     new  (agent A)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixFieldTests.swift     new  (agent A)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixPlayTests.swift      new  (agent B)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixPuzzleTests.swift    new  (agent B)
.github/workflows/ci.yml                                                              modify (lead): round03-host-tests
docs/automatedtesting.md, README.md                                                   modify (lead)
```

Interfaces: [contracts/harmonic-helix-core.md](contracts/harmonic-helix-core.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** load-time checks run in a stated order and throw `HarmonicHelixError` with an `r3-g01.*`
  reason code.
- **Arithmetic:** all arithmetic is integer except the `SegmentDistance` calls. Their inputs are integers of at most
  1,000,000, exact in `Double`, and `uncertain` is handled conservatively (clarifications 3 and 4).
- **Phases:** phases are reduced modulo 65,536 in `Int64`. Rounding from Q30 to grid units is round-half-away-from-zero
  with an integer divisor.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | The host command in Technical Context |
| `core-27`, `core-26` | The simulator command, one per runtime |
| `baseline-host` | VisualCore host tests, unchanged by this feature |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests |
| `docs` | The documentation validator |
| `ci-local` | The new CI job's command run locally |

Fixtures are fixed levels written in code. Pinned fingerprints are recorded from the first host run after two runs
agree.

## Rollback

Revert the commits. The new package and the CI job are additive.

## Parallel work and ownership

- **Agent A:** Level, Field and their tests.
- **Agent B:** Play, Puzzle and their tests. B codes against A's contract.
- **The lead:** Package.swift, CI, documents, runs and commits.

## Pre-mortem

The risks, each with what catches it:

- **Phase wrap and rounding drift:** integer phases and grid rounding.
- **Grazing contacts that differ across devices:** the `uncertain` rule.
- **Solver blow-up later:** dials are bounded at 8 × 1,024 steps. The certification budget is R03-G01-02's.
- **A renderer judging the win:** only `judge` decides.

## Complexity Tracking

A new package, `Packages/ExperiencesRound03`. It is required by Auto-Creator.md section 16 and mirrors Round 2.
