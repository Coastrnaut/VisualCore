# Implementation Plan: R03-G07-01 — Bessel Fountain: domain rules and normalized action contract

**Branch**: `r03-g07-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to `VisualCoreMath` and Bessel Fountain's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G0701-004, 005, 012).

1. **Shared piece in `VisualCoreMath`:** `DrumModes`, the pinned integer table of a circular membrane's radial modes,
   D_R(n, k) = round(1,024 · J₀(j₀,ₙ · k / R)) for R ∈ {8, 12, 16}, n ∈ 1 … 5, k ∈ 0 … R (195 integers), the zeros
   j₀,ₙ as documented constants (the renderer's drum frequencies, R03-G07-04), and the signed superposition of
   `DrumTerm` values (mode, level) into a profile. It has `///` docs, an API-baseline update, a README row and its own
   `DrumModesTests` (every entry recomputed from a J₀ power series in `Double`). No committed game computes a Bessel
   function today, so there is nothing to adopt (research D2).
2. **Bessel Fountain's pure kernel `BesselFountainCore`** in `Packages/ExperiencesRound03`, modelled on
   `GradientLocksmithCore`:
   - a versioned integer level (rings, limit, pump, slots with kind, modes, start mode and level, crowns, lids,
     budget, hold) with canonical encoding (`CanonicalJSON`) and fingerprint;
   - heights through `DrumModes.profile`, crowns, lids, the pump, the judgement with one reported reason and a sound
     prefix form over partly known settings;
   - normalized actions with typed rejections and cues, play with undo, redo and restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable boards.

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes. The `round03-host-tests` CI job runs `Packages/ExperiencesRound03` without a filter (ci.yml,
"ExperiencesRound03 host tests"), so the new target needs no workflow change (research D6). The VisualCore host job
runs `VisualCoreMathTests`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `RingTurns.distance(from:to:count:)` and `plan(from:to:count:)`, `StableHash.sha256Hex`, and the
    new `DrumModes` with `DrumTerm`.
  - VisualCoreSimulation: `CanonicalJSON.data(_:)` and `fingerprint(_:)`, `CurriculumText.isSlug(_:maxLength:)`,
    `SnapshotHistory` (undo and redo, lifted at R03-G06-01),
    `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify`, `PuzzleUniqueness.goal`, `ProductSearch.run(domainSizes:
    budget:keepLimit:violated:onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (used by the tests to
    prove the prefix form; the solver is R03-G07-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G07-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests` and
    `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing BesselFountainCoreTests`
    and `Packages/VisualCore` (scheme `VisualCore-Package`, `VisualCoreMathTests/DrumModesTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement sums at most 4 × 17 products and checks at most 17 crowns and 136 lid rings;
  the digest visits at most 4,096 boards. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only in the truth (the `Double` J₀ series lives only in the tests); the game target uses
  Foundation only for `Data`; `DrumModes` imports nothing beyond its module; no app target, no rendering dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 4 game source files and 5 game test files; Package.swift,
  API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `DrumModes` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | The power-series table test and independent judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every slot, crown and lid is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design; J₀ zeros are mathematical constants. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G07. | PASS |
| XIII Code-driven visuals | No visuals here; the table is computed mathematics, not an asset. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  DrumTerm(mode: 1…5, level: Int)
  DrumModes
      ── ringCounts [8, 12, 16], modes 1…5, scale 1,024, zeros j₀,₁ … j₀,₅ (Double constants, renderer use)
      ── shape(rings:mode:) → [Int]?            the pinned row D_R(n, 0 … R); nil outside the table
      ── profile(rings:terms:) → [Int]?         Σ level · D_R(mode, k) per ring; nil for an unknown ring count or mode
      ── peak(rings:mode:from:through:) → Int?  max |D_R(n, k)| over rings k in the range (prefix bounds)
  RingTurns, StableHash                          (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, PuzzleRules, ProductSearch, RefutationChecker (existing)

BesselFountainCore
  BesselFountainLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → BesselFountainError
  FountainSetting (every slot's DrumTerm, fixed slots included)
  BesselFountainBasin
      heights(level, setting) → [Int]                      DrumModes.profile
      judge(level, setting) → FountainJudgement            crowns, lid contacts, pump; reason crownUnmet(ring) else
                                                           lidContact(lid, ring)
      bounds(level, assigned: [DrumTerm?]) → [ClosedRange<Int>]   per ring: known sum + ±Σ unknown L · peak
      firstViolation(level, assigned:) → FountainViolation?        sound prefix test; exact when nothing is unknown
      violates(level, assigned:, constraint:) → Bool               the per-constraint form for RefutationChecker
      domain(level, slot:) → [DrumTerm]                    mode-major, then level −L … L (the search variable)
      readoutHash(level, setting), judgementDigest(level) (BFS over puzzle moves, nil above 4,096 boards)
      describe(level, setting, slot:), describe(level, setting, crown:)
  BesselFountainPlay (state, undo/redo snapshots) ── apply(BesselFountainAction) → Result<State, ActionRejected>
  BesselFountainPuzzle: PuzzleRules (State = FountainSetting, Move = FountainMove(slot, dial, direction))
```

Package dependency graph: `BesselFountainCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G07-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later renderers
read `heights(...)` and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn in
R03-G07-04 (snapshots, the breathing from `DrumModes.zeros`) and R03-G07-05 (the shader program `BesselFountainScene`);
this feature has no GLSL.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/DrumModes.swift                                       new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/DrumModesTests.swift                               new (agent A)
docs/api/visualcore-public-api.txt                                                               update (lead, --update)
Packages/VisualCore/README.md                                                                    modify (lead)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainLevel.swift                        new (agent B)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainBasin.swift                        new (agent B)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPlay.swift                         new (agent C)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPuzzle.swift                       new (agent C)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainLevelTests.swift              new (agent B)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainBasinTests.swift              new (agent B)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainPlayTests.swift               new (agent C)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainPuzzleTests.swift             new (agent C)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainCounterexampleTests.swift     new (agent D)
README.md, docs/automatedtesting.md                                                              modify (lead)
```

Interfaces: [contracts/bessel-fountain-core.md](contracts/bessel-fountain-core.md), which also names `DrumModes` for
the documented-API check. Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, rings, limit, pump, slot count, each slot in order (kind, modes count, modes range,
  modes order, start mode, start level), at least one adjustable slot, the start pump, crowns (count, ring, range,
  low ≤ high, order, one per ring), lids (count, rings, first ≤ last, ceiling range, order), the rim (a crown on ring R
  excluding 0, a lid over ring R with ceiling ≤ 0), settings (≤ 1,000,000), budget, hold, the start not already
  risen. The first bad value throws `BesselFountainError` with an `r3-g07.*` reason code.
- **Arithmetic:** heights are `Int` sums of at most 4 products of |level| ≤ 3 and |D| ≤ 1,024 (|h| ≤ 12,288; no
  overflow). The only modulo is the mode dial's wrap over the allowed list, written once in `stepped(mode:)`, and its
  fewest-step reading goes through `RingTurns`.
- **Table:** the 195 integers are literals; the test recomputes each from J₀(x) = Σ (−x²/4)ᵐ / (m!)² in `Double` and
  compares after rounding half away from zero; no entry lies within 10⁻⁶ of a boundary (checked 2026-12-06).
- **Prefix soundness:** for an unknown slot, the contribution at ring k lies in −L · peak … L · peak, where peak is
  the largest |D_R(n, k)| over its allowed modes; a crown is violated only when the known sum plus that interval
  misses [low, high], a lid only when the known sum minus every unknown peak already reaches the ceiling, the pump only
  when the known Σ |level| exceeds it. The test compares the prefix form with brute force over every completion.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `math-27`, `math-26` | The VisualCore package simulator run of `DrumModesTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (shared docs: `api`) |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | `swift test --package-path Packages/ExperiencesRound03` unfiltered, as the CI job runs it |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one rising setting), not `.solution`: the fixture's 3-move witness has
several orderings. `BesselFountainError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g07-fx-small` and the three
counterexamples of the spec). The fingerprints, readout hash and judgement digest are pinned after two agreeing host
runs. They are cross-checked by an independent evaluation in the tests: every height re-summed from the table with
plain loops, every crown and lid re-checked over all rings, and every setting of each counterexample enumerated.
Device automation: none.

## Rollback

Revert the commits. The game target and `DrumModes` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `DrumModes.swift` and `DrumModesTests.swift`.
- **Agent B:** Level, Basin and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a basin holds at most 4 slots, 17 heights, 17 crowns and 8 lids; the digest holds at most 4,096 boards
(under 1 MB); the shared table is 195 integers.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws the fountain breathing between crests with each mode at its own drum
frequency, adds interference shimmer and bloom, and lights crowns when the animated surface passes through them. The
surface passes every crown at some instant between crests, so the hoops flash "passed" while the crest judgement says
`crownUnmet`; or a lid glows at its rim from bloom although the crest is clear. Players read the shimmer as the truth.
*Causes guarded against here:* the truth is the crest profile only, integer heights from a pinned table; the judgement
names the first unmet crown and lists every lid contact; heights and windows are text-describable. *Residual risk:* the
renderer (R03-G07-04/05) must light crowns and lids from the crest judgement only, never from the animated surface,
and mark the crest pose clearly; that is checked there with CPU state masks and screenshots.

## Analysis amendments (`/speckit-analyze`, 2026-12-06)

- A1 (MEDIUM, FR-R03G0701-002, contract, research D4):
  - *Finding.* The contract gave the level's fingerprint as `CanonicalJSON.fingerprint`, which hashes a different
    encoding (unescaped slashes, no LF) than FR-R03G0701-002's "SHA-256 of that encoding".
  - *Fix.* The level fingerprint is `StableHash.sha256Hex(Array(canonicalData()))`, as in Gradient Locksmith;
    `CanonicalJSON.fingerprint` is used only for the play state (T-R03G0701-011).
- A2 (LOW, FR-R03G0701-007, contract): the spec words the prefix as "slots 0 … j set, the rest unknown"; the
  contract's `assigned: [DrumTerm?]` admits any unknown subset. The slot-order prefix is the case the search uses
  (`assigned(prefix:)`), and soundness is tested on every partial assignment, so the wider form satisfies the
  requirement; no text changed.
- Checked and consistent:
  - **Signatures:** `CanonicalJSON.data(_:)` (sorted keys, one LF) and `fingerprint(_:)`, `StableHash.sha256Hex(_:
    [UInt8])`, `SnapshotHistory` (`record`, `undo(from:)`, `redo(from:)`), `RingTurns.distance(from:to:count:)` and
    `plan(from:to:count:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` with an `Int?`
    violated index, `RefutationChecker.verify(_:violates:solves:)`, `PuzzleUniqueness.goal`,
    `FairnessBudget.maxNodes` 1,000,000.
  - **Paths and CI:** `Packages/ExperiencesRound03/Package.swift` declares one library per Core (as
    `GradientLocksmithCore`); ci.yml's "ExperiencesRound03 host tests" runs the package unfiltered;
    `VisualCoreMathTests` is the VisualCore math test target; `check_public_api.py`, `check_documented_api.py`, `validate_docs.py` and
    `xcodebuild_package.py` exist; no `BesselFountain` or `DrumModes` name exists in `Packages` yet.
  - **Names:** reasons `levelEnded`, `staleTick`, `unknownControl`, `fixedSlot`, `modeLocked`, `badDirection`,
    `budgetExhausted`, `levelLimit`, `pumpOverrun`, `nothingToUndo`, `nothingToRedo`; cues `shakeSlot`, `lockSlot`,
    `flashPump`, `flashBudget`, `none`; `crownUnmet`, `lidContact`; `noMovesLeft`, `impossible`; hold 6 — the same in
    spec, data model, contract and tasks.
  - **Coverage:** 12 of 12 requirements and 8 of 8 success criteria have tasks; US2 has 4 and US3 2 acceptance
    scenarios, as T-R03G0701-010 cites; every task maps to a story or a requirement; no constitution conflict.
  - **Unique mechanic and shader signature:** the mechanic is choosing drum modes and signed levels under a pump to
    pass crowns below lids (spec §Rejection as a duplicate); the shader signature is the program `BesselFountainScene`
    of R03-G07-05, first drawn there.
- Not applicable to this feature (pure logic): GLES shader version, texture and mesh memory, thread affinity, bundle
  and device identity. The game identity is the catalogue's `r03-g07.bessel-fountain`, premium; target runtimes are
  the iOS 27.2 and 26.5 simulators and the macOS host.

Stale assumptions to verify before execution:
- No type named `DrumModes` or `DrumTerm` exists in `Packages` (checked 2026-12-06).
- `Packages/VisualCore` is unchanged since the X-R03-G06 follow-through when T-R03G0701-001 runs.
- The `round03-host-tests` job is still unfiltered.

## Complexity Tracking

None: a new target in an existing package and one shared file, no constitution deviation.
