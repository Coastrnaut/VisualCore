# Implementation Plan: R03-G04-01 — Harmonic Archipelago: domain rules and normalized action contract

**Branch**: `r03-g04-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds three shared, game-free pieces to `VisualCoreMath`, adopts two of them in the earlier wave games,
and adds Harmonic Archipelago's pure rule kernel (owner ruling 2026-12-03; spec FR-R03G0401-004, 005; second-pass
clarifications 1 and 3).

1. **Shared pieces in `VisualCoreMath`**, each with `///` docs, an API-baseline update, README rows and its own
   `VisualCoreMathTests`:
   - `GridPoint`: the integer grid point that Harmonic Helix and Ripple Clockwork each declare word for word, with
     `GridPoint.roundedQuotient(_:_:)`, the division rounded half away from zero that Helix's Field (Q30 sums) and
     Compiler (means) each hold (analysis A1).
   - `StandingMode`: A · sin(π n k / M) · cos(θ + n · Ω · t) as two `Harmonic` terms of the existing `HarmonicKernel`.
   - `PolylineCourse`: the ordered-sphere entries, the first capsule contact and the first close pair of two
     polylines, on the `SegmentDistance` verdicts. "Uncertain" never passes a sphere and always touches.
2. **Adoption, with every pin unchanged:** Harmonic Helix replaces its ring-entry and capsule-contact helpers with
   `PolylineCourse`, its two rounding helpers with `GridPoint.roundedQuotient`, and drops its `GridPoint`; Ripple
   Clockwork drops its `GridPoint`.
3. **Harmonic Archipelago's pure kernel `HarmonicArchipelagoCore`** in `Packages/ExperiencesRound03`, modelled on
   `PrismSymphonyCore`:
   - a versioned integer level (islands, bridges, stones, volumes, clearance, drift) with canonical encoding and
     fingerprint;
   - exact bridge samples from `StandingMode` sums;
   - the per-tick course, contact and clearance judgement over ticks 0 … 6;
   - normalized actions with typed rejections, play with undo, redo and restart;
   - a `PuzzleRules` conformance.

Host tests run on macOS; simulator package tests prove the fingerprints, the trace hash and the judgement digest on both
runtimes. The `round03-host-tests` CI job runs the whole `Packages/ExperiencesRound03` package without a filter
(`.github/workflows/ci.yml` line 307), so the new target needs no workflow change. The VisualCore host job runs
`VisualCoreMathTests`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `StableHash`, `HarmonicKernel` and `Harmonic`, `Segment3`, `SegmentDistance`, `ContactVerdict`,
    `Vec3`, and the new `GridPoint`, `StandingMode` and `PolylineCourse`.
  - VisualCoreSimulation: `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`, `FairnessBudget`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G04-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests`, the same with
    `--filter HarmonicHelix` and `--filter RippleClockwork`, and
    `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    HarmonicArchipelagoCoreTests`, the same for `HarmonicHelixCoreTests` and `RippleClockworkCoreTests`, and
    `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreMathTests/StandingModeTests`
    (and `PolylineCourseTests`, `GridPointTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement tick (at most 264 samples of 8 kernel terms, 5,632 course verdicts and 28,672
  clearance verdicts) measured on the host and not asserted; each test class under 30 s.
- **Constraints:** integers for the truth, `Double` only inside `Segment3` with whole-number coordinates (exact); the
  game target uses Foundation only for `Data` and `JSONEncoder`/`JSONDecoder`; the shared pieces import nothing but
  their own module; no app target, no rendering dependency.
- **Scale/Scope:** 3 shared source and 3 shared test files; 3 adopted files; 4 game source files and 4 game test files;
  Package.swift, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | The three shared types name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Independent evaluation and brute-force contact tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; Helix and Ripple pins kept. | PASS |
| VII Native, accessible UI | No UI; each island's mode and phase are text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked segments. | PASS |
| X Licensing and provenance | Original rules from the archived design; standing waves are textbook physics. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G04. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  GridPoint(x, y, z: Int)                       (moved from HarmonicHelixCore and RippleClockworkCore, same keys)
  StandingMode(mode n 1…8, amplitude A even, phase θ) ── terms(segments M, tick t, drift Ω) → [Harmonic] (2 terms)
                                                     ── kernelTick(k, segments M) = k · 32,768 / M
  PolylineCourse ── entries(segments, spheres) → [Int?], inOrder
                 ── firstContact(segments, capsules) → (segment, capsule)?
                 ── firstClose(a, b, clearance, exemptA, exemptB) → (segmentA, segmentB)?
  HarmonicKernel.sum, SegmentDistance.squared/bound/verdict   (existing)

HarmonicArchipelagoCore
  HarmonicArchipelagoLevel (schema 1) ── encode/decode, fingerprint (StableHash)
      ── validate → HarmonicArchipelagoError
  ArchipelagoSettings (mode index, phase step per island)
  HarmonicArchipelagoField.samples(level, bridge, settings, tick) → [GridPoint]
      base(k) = round(P + (Q − P) · k / M);  z += round_Q30(Σ StandingMode terms at kernelTick(k or M − k))
      samples 0 and M are the anchors
  HarmonicArchipelagoField.judge(level, settings)  ticks 0 … 6, stop at the first unsatisfied
      per bridge: PolylineCourse.entries/inOrder over its stones, firstContact over the volumes
      per pair i < j: firstClose at the clearance (shared-island ends exempt, 2 segments)
      → ArchipelagoJudgement (heldTicks, failing tick, one reason: missedStone, else touchedVolume, else crossing)
  HarmonicArchipelagoField.traceHash(level, settings)  (little-endian Int64 x, y, z; ticks, bridges, samples)
  HarmonicArchipelagoPlay (state, undo/redo stacks)
      ── apply(HarmonicArchipelagoAction) → .success | .failure(rejection)
  HarmonicArchipelagoPuzzle: PuzzleRules (State = ArchipelagoSettings, Move = (island, mode|phase, ±1))

HarmonicHelixCore (adoption)    spiralTick → PolylineCourse.entries and firstContact; shared GridPoint
RippleClockworkCore (adoption)  GridPoint from VisualCoreMath
```

Package dependency graph: `HarmonicArchipelagoCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G04-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later
renderers read `samples(...)` and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first
drawn in R03-G04-04 (snapshots) and R03-G04-05 (the shader signature `HarmonicArchipelagoScene`); this feature has
no GLSL.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/GridPoint.swift                                  new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/StandingMode.swift                               new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/PolylineCourse.swift                             new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/GridPointTests.swift                          new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/StandingModeTests.swift                       new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/PolylineCourseTests.swift                     new (agent A)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixField.swift                     modify (agent D)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixLevel.swift                     modify (agent D)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixCompiler.swift                  modify (agent D)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkLevel.swift                 modify (agent D)
docs/api/visualcore-public-api.txt                                                          update (lead, --update)
Packages/VisualCore/README.md                                                               modify (lead)
Packages/ExperiencesRound03/Package.swift                                                   modify (lead)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoLevel.swift         new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoField.swift         new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPlay.swift          new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoPuzzle.swift        new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoLevelTests.swift  new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoFieldTests.swift  new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoPlayTests.swift   new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoPuzzleTests.swift new (agent C)
README.md, docs/automatedtesting.md                                                         modify (lead)
```

Interfaces: [contracts/harmonic-archipelago-core.md](contracts/harmonic-archipelago-core.md), which also names
`GridPoint`, `StandingMode` and `PolylineCourse` for the documented-API check. Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, islands, bridges, stones, volumes, clearance, drift, budget, hold; the first bad
  value throws `HarmonicArchipelagoError` with an `r3-g04.*` reason code. The coordinate bound of the spec (anchors
  and stones inside the box, displacement ≤ 131,072) guarantees every `Segment3` is in range, so the judge never
  throws; `StandingMode` keeps every kernel term in range by construction (n ≤ 8, |A / 2| ≤ 16,384, phase reduced).
- **Arithmetic:** phases are `Int` reduced with a non-negative remainder mod 65,536; Q30 sums are rounded half away
  from zero once per sample; coordinates are whole numbers, exact in `Double`.
- **Contacts:** "uncertain" never passes a stone and always touches a volume or the clearance, so rounding can only
  go against the player.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests` |
| `host-adopters` | The round-three host tests filtered to `HarmonicHelix`, then `RippleClockwork` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `adopters-27`, `adopters-26` | The Helix and Ripple Core simulator runs (every pin unchanged) |
| `math-27`, `math-26` | The VisualCore package simulator run of the three shared suites |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (shared docs: `api`) |
| `package-delta` | `check_package_manifest.py` for Helix and Ripple, the adopted files allowed |
| `baseline-host` | VisualCore host tests |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Deterministic fixture format: fixed levels written in Swift. The fingerprints, trace hash and judgement digest
(SHA-256 of the canonical text of every setting's judgement of a small level) are pinned after two agreeing host runs.
They are cross-checked by an independent evaluation in the tests: samples from exact rational sums of the kernel's
sine values, and contacts by brute-force distance at a finer subdivision, with "uncertain" cases chosen on purpose.
Device automation: none.

## Rollback

Revert the commits. The game target is additive. The two adoptions are behaviour-preserving, and their pins prove it;
reverting them restores the game-local copies.

## Parallel work and ownership

- **Agent A:** the three shared sources and their three test files.
- **Agent B:** Level, Field and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the Helix and Ripple adoptions (four files), coded against A's contract; no test edits.
- **The lead:** Package.swift, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents draft
  in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: one judgement tick holds at most 8 · 33 samples and 8 · 32 segments (under 30 KB) and no caches.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws the membranes as smooth ribbons with bloom, interpolated between ticks,
and at a grazing camera angle a walkway seems to cross a storm volume, or to rest on a stone that the kernel says it
misses. Players then distrust the result. *Causes guarded against here:* the truth is the integer polyline per tick,
the contacts are segment verdicts where "uncertain" always goes against the player, and the judgement names the
bridge, the stone or volume and the tick, so the UI can show the CPU's facts. *Residual risk:* the ribbon width and the
interpolation (R03-G04-04/05) must stay inside the course tolerance and the stones must be drawn at their true
radius. That is checked there with CPU coverage masks.

## Complexity Tracking

None: a new target in an existing package and three shared files, no constitution deviation. The adoptions change no
behaviour.

## Analysis amendments (`/speckit-analyze`, 2026-12-04)

- A1 (MEDIUM, spec FR-R03G0401-005, plan §Summary and §Project structure, contract, tasks T-R03G0401-003 … 005):
  - *Finding.* Helix rounds half away from zero in two internal helpers: `HarmonicHelixField.rounded` for Q30
    sums, and `HarmonicHelixCompiler.roundedQuotient` for means. Archipelago needs the same rule twice, for its Q30
    samples and for its base line.
  - *Fix.* `GridPoint.roundedQuotient(_:_:)` (Int64, divisor > 0) is added beside the shared grid point. Helix's two
    helpers forward to it, with every pin unchanged, and agent D owns the Compiler file too.
- A2 (LOW, plan §Tests): `check_documented_api.py` takes one `--sources` consumer directory. The plan row now names
  the game directory only, and the shared docs are proven by `check_public_api.py` ("undocumented: 0"), as T-017
  says.
- Checked and consistent:
  - **Paths:** `Packages/ExperiencesRound03/Package.swift` declares one library per Core
    (`HarmonicHelixCore`, `RippleClockworkCore`, `PrismSymphonyCore`); the new target follows the same layout.
  - **CI:** `.github/workflows/ci.yml` line 307 runs `swift test --package-path Packages/ExperiencesRound03` with no
    filter.
  - **Signatures:** `PuzzleValidator.certify(_:rules:)` and `PuzzleRules` match the contract; `HarmonicKernel.sinCos`
    is public, so the independent evaluation can use it; `check_package_manifest.py` takes `--since` and `--allow`,
    as T-005 uses them.
- Not applicable to this feature (pure logic): GLES shader version, texture and mesh memory, thread affinity, bundle
  and device identity. The game identity is the catalogue's `r03-g04.harmonic-archipelago`, premium.
- **Unique gameplay mechanic:** standing-wave bridges pinned between islands, retuned together through shared island
  oscillators (mode number and phase), under a 7-tick hold with drift and bridge clearance. No other catalogue game
  couples a graph of curves through shared oscillators (spec §Rejection as a duplicate).
- **Shader signature:** the program `HarmonicArchipelagoScene` with `uTime`, `uSeed`, `uCamera`, `uQuality`,
  `uReduceMotion` and `uPaletteMode` (source §5.4.4). It is fixed in R03-G04-05; this feature has no GLSL.
- No CRITICAL or HIGH finding: 12 of 12 requirements and 8 of 8 success criteria have tasks.

Stale assumptions to verify before execution:
- No type named `GridPoint`, `StandingMode`, `PolylineCourse`, `CourseSphere`, `CourseCapsule`, `CourseContact` or
  `CourseClosePair` exists in `Packages/VisualCore` (checked 2026-12-04).
- The two `GridPoint` copies are still identical.
- `HarmonicHelixField.spiralTick`, `rounded` and `HarmonicHelixCompiler.roundedQuotient` keep the bodies read
  today.
- `Packages/VisualCore` is unchanged since 5abe0bf89 when T-R03G0401-001 runs.
- Ripple Clockwork's compiler mean is not adopted here; whether it repeats the rule is checked at converge.
