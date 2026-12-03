# Implementation Plan: R03-G02-01 — Ripple Clockwork: domain rules and normalized action contract

**Branch**: `r03-g02-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Ripple Clockwork's pure rule kernel `RippleClockworkCore` to the existing package
`Packages/ExperiencesRound03` (created by R03-G01-01), modelled on `HarmonicHelixCore`:

- a versioned integer level (gears, dials, ratio selectors, nodes, capsules) with canonical encoding and fingerprint;
- exact particle positions over the 512-tick clock cycle from R03-F03's `HarmonicKernel`, rounded to grid units, and
  exact sub-ticks of 1/2, 1/4 and 1/8 tick;
- node hits by exact integer squared distance over each node's 5 hold ticks;
- the adaptive sub-tick capsule test with the integer sagitta bound S_k through `SegmentDistance` verdicts;
- normalized actions with typed rejections, play with undo, redo and restart;
- a `PuzzleRules` conformance.

Host tests run on macOS; simulator package tests prove the fingerprints and trace hash on both runtimes. The existing
`round03-host-tests` CI job runs `swift test --package-path Packages/ExperiencesRound03`, so it covers the new test
target without a workflow change (checked at implement; changed only if the job filters by name).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HarmonicKernel`, `Harmonic`, `SegmentDistance`, `Segment3`, `Vec3`, `ContactVerdict`,
    `StableHash`.
  - VisualCoreSimulation: `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`, `FairnessBudget`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G02-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing RippleClockworkCoreTests`.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement (512 ticks × 8 gears, ≤ 512 · 8 · 16 sub-chord tests) measured on the host and
  not asserted; each test class under 30 s.
- **Constraints:** integer truth; `Double` only inside `SegmentDistance` calls on whole-number coordinates ≤ 1,000,000;
  Foundation only for `Data` and `JSONEncoder`/`JSONDecoder`; no app target, no rendering dependency.
- **Scale/Scope:** 4 source files, 4 test files, one Package.swift edit.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | Game module, not part of the VisualCore public API (no baseline change). | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Dense brute-force references and fixed scripts written before the code. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pinned fingerprints and a trace hash on 3 platforms. | PASS |
| VII Native, accessible UI | No UI; reasons and per-node facts are describable as text. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | All limits validated on load; sub-tick depth bounded at 3. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G02. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
RippleClockworkLevel (schema 1, integer) ── encode/decode, fingerprint (StableHash) ── validate → RippleClockworkError
ClockSettings (dial steps, ratio indices) ──► effective gears (ratio r_i, phase φ_i)
RippleClockworkField.position(gears, tick, subdivision k, j)
    per axis: HarmonicKernel.sum([(A or V, 128·r/2^k, φ [+16,384 for cos])], tick: 2^k·t + j) → Q30 → round → GridPoint
RippleClockworkField.judge(level, settings)
    nodes: positions at T_j … T_j+4 (mod 512) → exact squared distance ≤ radius²       → NodeFacts
    volumes: k = sagittaDepth(gears, minRadius); chords of 512·2^k sub-intervals
             SegmentDistance.squared(chord, axis) vs (radius + S_k), bound → verdict      → first VolumeContact
    → ClockJudgement (one reason: first missed node, else first contact)
RippleClockworkPlay (state, undo/redo stacks) ── apply(RippleClockworkAction)
    → .success(state) | .failure(ActionRejected)
RippleClockworkPuzzle: PuzzleRules (State = ClockSettings, Move = (control, ±1)) ── PuzzleValidator.certify (R03-G02-02)
```

Package dependency graph: `RippleClockworkCore` → VisualCoreMath, VisualCoreSimulation (nothing else; no Harmonic Helix
dependency). The app links nothing until R03-G02-10; no XcodeGen change.

Context lifecycle: none (no GL). CPU renderer isolation: later renderers read `positions(...)` and `judge(...)`
results; nothing in this target reads pixels or frame times.

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                                 modify (lead)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkLevel.swift               new (agent A)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkField.swift               new (agent A)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPlay.swift                new (agent B)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPuzzle.swift              new (agent B)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkLevelTests.swift     new (agent A)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkFieldTests.swift     new (agent A)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkPlayTests.swift      new (agent B)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkPuzzleTests.swift    new (agent B)
README.md, docs/automatedtesting.md                                                       modify (lead)
```

Interfaces: [contracts/ripple-clockwork-core.md](contracts/ripple-clockwork-core.md).
Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, gears, dials, ratios, controls present, nodes, volumes, budget, hold; the first bad
  value throws `RippleClockworkError` with an `r3-g02.*` reason code.
- **Arithmetic:** integer except `SegmentDistance`, whose inputs are whole numbers ≤ 262,144 + 262,144 in magnitude,
  exact in `Double`; `uncertain` counts as touching.
- **Phases** are reduced modulo 65,536 in `Int64`; cosine is the phase plus 16,384. Q30 → grid rounding is
  round-half-away-from-zero with an integer divisor.
- **Sagitta bound** S_k is computed in `Int64` with ceiling division; k ≤ 3 always (bounded work).
- **Singular derivative:** nothing divides by velocity; chords of zero length become point-to-segment tests.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | The host command in Technical Context |
| `core-27`, `core-26` | The simulator command, one per runtime |
| `baseline-host` | VisualCore host tests, unchanged by this feature |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Deterministic fixture format: fixed levels written in Swift; pinned fingerprints and trace hashes recorded from the
first host run after two runs agree, and cross-checked by the dense brute force (1/8-tick sampling with exact integer
distances to the capsule axis computed independently in the test). Device automation: none (pure logic; nothing
prepared or enabled).

## Rollback

Revert the commits; the target is additive.

## Parallel work and ownership

- **Agent A:** Level, Field and their tests (drafted in a scratchpad copy).
- **Agent B:** Play, Puzzle and their tests, coded against A's contract.
- **The lead:** Package.swift, documents, installation, runs, ticks and commits. Agents never build or commit.

Memory budget: one judgement holds at most 512 · 8 grid points (≈ 100 KB) and no caches.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* a later renderer draws the epicycle as a smooth ribbon that visibly skims a gear tooth while the
kernel says "clear", or the particle sits visibly inside a node a tick early and the player feels cheated. *Causes
guarded against here:* the sagitta bound is conservative (the kernel can only block, never miss a graze), node hits are
exact integers at the stated ticks, and the kernel exports the exact 512 positions so the renderer draws what was
judged. *Residual risk:* a renderer that interpolates with a spline instead of the exact sub-tick positions; R03-G02-04
must sample `positions` at sub-ticks.

## Complexity Tracking

None: a new target in an existing package, no constitution deviation.
