# Implementation Plan: R03-G03-01 — Prism Symphony: domain rules and normalized action contract

**Branch**: `r03-g03-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two things.

1. A shared, game-free hue and chord kernel in `VisualCoreMath` (owner ruling 2026-12-03; spec FR-R03G0301-004,
   second-pass clarification 1). `HueStep` is a step of the fixed ring Z_12 with a transfer sum, the signed circular
   difference, the circular distance, the glyph code and a name. `ChordKind` holds the six three-step shapes, their
   pitch sets at a root, and the roots at which three steps sound them. It has `///` docs, an API-baseline update,
   README rows and its own `VisualCoreMathTests`.
2. Prism Symphony's pure rule kernel `PrismSymphonyCore` in `Packages/ExperiencesRound03`, modelled on
   `RippleClockworkCore`:
   - a versioned integer level (prisms, three voices, junctions, neighbour pairs) with canonical encoding and
     fingerprint;
   - exact voice hues as running `HueStep` sums;
   - chord junctions judged by `ChordKind` set matching;
   - neighbour exclusion (listed and implied by shared prisms);
   - normalized actions with typed rejections, play with undo, redo and restart;
   - a `PuzzleRules` conformance.

Host tests run on macOS; simulator package tests prove the fingerprints and the judgement digest on both runtimes. The
`round03-host-tests` CI job runs the whole `Packages/ExperiencesRound03` package (checked at implement; changed only if
it filters by name), and the VisualCore host job runs `VisualCoreMathTests`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `StableHash` and the new `HueStep`, `ChordKind` (no dependency of their own).
  - VisualCoreSimulation: `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`, `FairnessBudget`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G03-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests` and
    `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PrismSymphonyCoreTests`,
    and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreMathTests/HueStepTests`
    (and `ChordKindTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement (≤ 39 hues, ≤ 6 chord tests of 12 roots, ≤ 68 neighbour tests) measured on the
  host and not asserted; each test class under 30 s.
- **Constraints:** integers only; Foundation only for `Data` and `JSONEncoder`/`JSONDecoder` in the game target; the
  shared kernel imports nothing; no app target, no rendering dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 4 game source files and 4 game test files; Package.swift,
  API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `HueStep`/`ChordKind` are game-free colour arithmetic (no game names); baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Exhaustive tables (144 sums, 72 chord sets) and brute force written before the code. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pinned fingerprints and a judgement digest on 3 platforms. | PASS |
| VII Native, accessible UI | No UI; glyph code and hue names make every hue describable without colour. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | All limits validated on load; `HueStep(_:)` fails on values outside 0 … 11. | PASS |
| X Licensing and provenance | Original rules from the archived design; chord shapes are standard music theory facts. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G03. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  HueStep(0…11) ── adding(transfer) · difference(to:) −5…6 · distance(to:) 0…6 · glyph (shape 0…3, marks 1…3) · name
  ChordKind (major, minor, diminished, augmented, suspended, quartal) ── steps(root:) · roots(sounding: [HueStep])

PrismSymphonyCore
  PrismSymphonyLevel (schema 1, integer) ── encode/decode, fingerprint (StableHash) ── validate → PrismSymphonyError
  PrismSettings (prism indices) ──► transfers δ_p = allowed[index]
  PrismSymphonyField.hues(level, settings) → [voice][k] HueStep  (h(v,0) = source; h(v,k) = h(v,k−1).adding(δ))
  PrismSymphonyField.judge(level, settings)
      junctions: ChordKind.roots(sounding: three hues) ∋ root (or non-empty for any root) → JunctionFacts
      neighbours: listed pairs, then implied pairs (prism order; (A,B), (A,C), (B,C))   → conflicts
      → PrismJudgement (one reason: first unsounded junction, else first conflict)
  PrismSymphonyPlay (state, undo/redo stacks) ── apply(PrismSymphonyAction) → .success(state) | .failure(rejection)
  PrismSymphonyPuzzle: PuzzleRules (State = PrismSettings, Move = PrismMove(prism, ±1)) ── PuzzleValidator.certify
```

Package dependency graph: `PrismSymphonyCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G03-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later
renderers read `hues(...)` and `judge(...)`; nothing reads pixels or frame times.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift                                  new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/HueRingTests.swift                          new (agent A)
docs/api/visualcore-public-api.txt                                                        update (lead, --update)
Packages/VisualCore/README.md                                                             modify (lead)
Packages/ExperiencesRound03/Package.swift                                                 modify (lead)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyLevel.swift                   new (agent B)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyField.swift                   new (agent B)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPlay.swift                    new (agent C)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPuzzle.swift                  new (agent C)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyLevelTests.swift         new (agent B)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyFieldTests.swift         new (agent B)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyPlayTests.swift          new (agent C)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyPuzzleTests.swift        new (agent C)
README.md, docs/automatedtesting.md                                                       modify (lead)
```

`HueStepTests` and `ChordKindTests` are two suites in `HueRingTests.swift` (one writer). Interfaces:
[contracts/prism-symphony-core.md](contracts/prism-symphony-core.md), which also names `HueStep` and `ChordKind` for
the documented-API check. Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, prisms, voices, junctions, neighbours, budget, hold; the first bad value throws
  `PrismSymphonyError` with an `r3-g03.*` reason code.
- **Arithmetic:** `Int` only; a hue is reduced once per sum with a non-negative remainder; `HueStep(_:)` is failable
  and `HueStep(wrapping:)` reduces any `Int` (including negatives) into 0 … 11.
- **Chords:** `roots(sounding:)` compares sorted three-element sets for each of 12 roots; two equal steps never match.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `math-27`, `math-26` | The VisualCore package simulator run of `HueStepTests` and `ChordKindTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PrismSymphony` |
| `baseline-host` | VisualCore host tests |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Deterministic fixture format: fixed levels written in Swift; pinned fingerprints and the judgement digest (SHA-256 of
the canonical text of every setting's judgement of a small level) recorded after two agreeing host runs, and
cross-checked by an independent brute force (hues as explicit sums mod 12, chords against all 12 roots by sorting).
Device automation: none.

## Rollback

Revert the commits; both additions are additive (a new public type pair and a new target).

## Parallel work and ownership

- **Agent A:** `HueRing.swift` and `HueRingTests.swift` (shared kernel).
- **Agent B:** Level, Field and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **The lead:** Package.swift, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents draft
  in a scratchpad copy and never build or commit.

Memory budget: one judgement holds at most 39 hues and 68 pair facts (well under 10 KB) and no caches.

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer's bloom and translucent glass make neighbouring hues one step apart look the
same, or a dark palette mode merges hues 0 and 11, so players believe a chord or a conflict that the kernel judges
otherwise. *Causes guarded against here:* the truth is discrete Z_12 steps with no colour judgement; every hue has an
injective glyph (shape and marks) and a name, so the UI can show the CPU's facts without colour; conflicts and chords
are listed per position. *Residual risk:* the palette itself (R03-G03-04/05) must keep adjacent steps apart and draw
the glyphs; that is checked there.

## Complexity Tracking

None: a new target in an existing package and one shared kernel file, no constitution deviation.

## Analysis amendments (`/speckit-analyze`, 2026-12-03)

- A1 (MEDIUM, tasks T-R03G0301-016): the documented-API check named only the game sources; it now also names
  `VisualCoreMath/HueRing.swift`, so FR-R03G0301-004's `///` requirement on the shared kernel is checked.
- A2 (LOW, tasks T-R03G0301-015): the CI job `round03-host-tests` runs the whole package without a filter, so the new
  target is covered without a workflow change; the task now states it.
- No CRITICAL or HIGH finding. 12 of 12 requirements and 8 of 8 success criteria have tasks. The solver and
  uniqueness proof of the source prompt belong to R03-G03-02, the shader signature to R03-G03-05; this feature has
  no shader, bundle, scheme, texture or mesh memory, and no thread affinity (pure value types).

Stale assumptions to verify before execution: no type named `HueStep`, `HueGlyph` or `ChordKind` exists in
`Packages` (checked 2026-12-03); `PuzzleRules`, `PuzzleValidator.certify` and `StableHash` keep the signatures read
at clarify; `Packages/VisualCore` sources are unchanged since R03-G02-10 (b03bca034) when T-R03G0301-001 runs.
