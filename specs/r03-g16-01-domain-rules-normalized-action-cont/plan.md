# Implementation Plan: R03-G16-01 — Color Vaults: domain rules and normalized action contract

**Branch**: `r03-g16-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free functions to `VisualCoreMath` and Color Vaults' pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1601-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `HueStep.isOnArc(from:width:)`, whether a hue lies on the arc of `width` steps from `start` up the ring. No arc
     test exists on the hue ring; the vault's subtractive filters are its first user.
   - `DriveTree.adjacentPairs()`, the parent–child and sibling pairs of a tree, sorted. No shared function lists them;
     the vault's walls are its first user.
   Both have `///` docs, an API-baseline update, a README row and their own tests (`HueStepArcTests`,
   `DriveTreeAdjacencyTests`), each in its own file so `HueRing.swift` and `DriveTree.swift` keep their writers.
2. **Color Vaults' pure kernel `ColorVaultsCore`** in `Packages/ExperiencesRound03`, modelled on
   `InterferenceOrchardCore`:
   - a versioned integer level (chambers by parent, source hue, gate shifts and filters, pinned gates, targets, budget,
     impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
   - the setting (a shift per gate), the hues along each path (`HueStep.adding`), the light through the filters
     (`isOnArc`), the walls (`adjacentPairs`), the readout, the judgement (`unmatched` with astray, leaking and
     clashing chambers) and its prefix-sound constraint form over the turnable gates;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance (Move = `DialTurn`), the readout hash and the judgement digest over reachable
     settings (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `ColorVaults` joins CI round-three host group c (research
S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HueStep` (`init?(_:)`, `init(wrapping:)`, `adding(_:)`, `glyph`, `name`), `HueGlyph`,
    `DriveTree` (`init?(parents:signs:)`, `depth(of:)`, `followers(of:)`, `turned(_:node:by:moduli:)`),
    `RingTurns.stepped(_:direction:count:)`, `DialTurn` (`init?(control:direction:)`), `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`, and the new `HueStep.isOnArc` and
    `DriveTree.adjacentPairs`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)` and `joined`, `SnapshotHistory`,
    `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`,
    `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` and
    `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint form; the solver is
    R03-G16-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G16-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'HueStepArcTests|DriveTreeAdjacencyTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing ColorVaultsCoreTests`,
    and `Packages/VisualCore` (scheme `VisualCore-Package`, `VisualCoreMathTests/HueStepArcTests` and
    `VisualCoreMathTests/DriveTreeAdjacencyTests`). They need the owner's Developer Tools step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement walks at most 12 chambers and 21 walls; the digest visits at most 4,096
  settings; a full enumeration of 20,736 settings is the solver's (R03-G16-02). Measured on the host, not asserted;
  each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 2 new shared source files, 2 shared test files; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `isOnArc` and `adjacentPairs` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Arc, pairs and independent field tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every chamber and gate is text-describable with glyphs, never colour alone. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the field sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G16. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  HueStep (existing: adding, difference, distance, glyph, name)
      ── isOnArc(from:width:) → Bool                                 new (HueStep+Arc.swift)
  DriveTree (existing: root, depth, sign, followers, turned)
      ── adjacentPairs() → [(lower, higher)]                         new (DriveTree+Adjacency.swift)
  RingTurns, DialTurn, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

ColorVaultsCore
  ColorVaultsLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, tree (DriveTree, signs +1)
      ── validate → ColorVaultsError
  VaultSetting (a shift per chamber; entry 0 is 0)
  ColorVaultsField
      hues(level, setting) → [HueStep]               hue[k] = hue[parent].adding(shift[k]), chambers in order
      lit(level, setting) → [Bool]                   lit[k] = lit[parent] && !hue[k].isOnArc(from: a_k, width: w_k)
      walls(level) → [[Int]]                         tree.adjacentPairs()
      readout / judge / physicalJudge                solved | unmatched(astray:leaks:clashes:) | impossible
      firstViolation(level, prefix:) → Int?          decided chambers only: 0 astray, 1 leak, 2 clash
      variables(level), domainSize 12                turnable gates in order; value the shift
      turns(level, setting) / turned(level, setting, turn) → VaultSetting?
      readoutHash(level, setting), judgementDigest(level)   ReachableDigest, nil above 4,096 settings
      gateID(level, control:) / control(level, id:)  g<k>, canonical only
      describe(level, setting, chamber:), describe(level, setting, gate:)
  ColorVaultsPlay (state, SnapshotHistory) ── apply(ColorVaultsAction) → Result<Outcome, ActionRejected>
  ColorVaultsPuzzle: PuzzleRules (State = VaultSetting, Move = DialTurn)
```

Package dependency graph: `ColorVaultsCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G16-10; no XcodeGen change here (the products join `project.yml` at R03-G16-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads pixels or
frame times. The Swift/GLSL boundary is first drawn in R03-G16-04 (snapshots) and R03-G16-05 (the program); this
feature has no GLSL. Device automation: none here; the device rows come at R03-G16-10 and run only after
ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/HueStep+Arc.swift                                  new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/DriveTree+Adjacency.swift                          new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/HueStepArcTests.swift                           new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/DriveTreeAdjacencyTests.swift                   new (agent A)
docs/api/visualcore-public-api.txt                                                            update (lead, --update)
Packages/VisualCore/README.md                                                                 modify (lead)
Packages/ExperiencesRound03/Package.swift                                                     modify (lead)
.github/workflows/ci.yml                                                                      modify (lead)
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsLevel.swift                           new (agent B)
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsField.swift                           new (agent B)
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPlay.swift                            new (agent C)
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPuzzle.swift                          new (agent C)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsTestFixtures.swift               new (agent B)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsLevelTests.swift                 new (agent B)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsFieldTests.swift                 new (agent B)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsPlayTests.swift                  new (agent C)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsPuzzleTests.swift                new (agent C)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsCounterexampleTests.swift        new (agent D)
README.md, docs/automatedtesting.md                                                           modify (lead)
```

Interfaces: [contracts/color-vaults-core.md](contracts/color-vaults-core.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, chambers (2 … 12; the five per-chamber lists of one length), nesting (entry 0
  is −1, each other parent earlier, depth ≤ 3, ≤ 3 children; the `DriveTree` initialiser must also succeed), source
  (0 … 11), shift (0 … 11, entry 0 is 0), filter (start 0 … 11, width 0 … 6, both 0 for chamber 0), pinned (sorted,
  distinct chambers 1 … n − 1; 1 … 4 gates turnable), targets (−1 … 12, entry 0 is −1, at least one target), budget
  (1 … 60), startSolved (the start setting does not solve). The first bad value throws `ColorVaultsError` with an
  `r3-g16.*` reason code; decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** every hue is a `HueStep`, reduced mod 12 at every gate by `adding(_:)`; shifts step with
  `RingTurns.stepped(_:direction:count: 12)`. No sum grows past 11 + 11, so no overflow is possible; no float exists.
- **Exactness:** hues, light, walls and moves are integers and booleans; no tolerance anywhere.
- **Nested turn:** the tests compare `hues` after every accepted turn with `DriveTree.turned(old hues, node: k, by:
  ±1, moduli: [12, …])` (research S3), so the subtree moves exactly as the shared tree turns it.
- **Constraint soundness:** variables are the turnable gates in order, each with domain 0 … 11. A chamber is decided
  when every turnable gate on its path is decided, and a decided chamber's hue and light never change when later
  variables are fixed, so a refuted prefix has no solving completion. The independent model on 2026-12-23 (research
  S4): `ProductSearch` over the fixture does 37 units of work with 33 dead ends on constraint 0 and the one solution
  [3, 8, 8]; counterexample 1, 13 units, no solution (11 on 0, 1 on 2); counterexamples 2 and 3, 13 units, one
  solution each ([2], [1]; 11 on 0). The tests repeat the brute-force comparison over every prefix.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter` the two shared test classes |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (and the two shared files) |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `ColorVaults` added, run with `swift test` (research S8) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal`, maxLength 10 (one solving setting among the 1,728); the fixture's
shortest witness is 5 steps, reached by 10 shortest sequences; `PuzzleValidator` saturates its path and solved-state
counts at 2, so it reports shortest 5, one solved state and 2 shortest paths (the tests count the 10 themselves); its
explored count is read from the first host run (research S5). `ColorVaultsError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g16-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all). The hues, light, judgements and counts are
predicted by the independent Python model (research S7); the fingerprints, readout hash and judgement digest are
predicted by it before the first build from the contract's canonical bytes, pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (a plain-loop hue, arc, light and wall evaluation written
separately from the kernel and the shared functions, every setting of each counterexample enumerated). Device
automation: none.

## Rollback

Revert the commits. The game target, `isOnArc` and `adjacentPairs` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `HueStep+Arc.swift`, `DriveTree+Adjacency.swift` and their tests.
- **Agent B:** Level, Field, the shared test fixtures and the level and field tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 12 chambers (five short integer lists); a readout holds 12 chambers, 11 gates
and at most 21 clash pairs; a judgement digest holds at most 4,096 settings of at most 11 integers (under 1 MB).

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer mixes the glowing pools additively where nested rooms overlap, tints the glass
of each gate with its filter's colours and lets the light tubes blend from the parent's hue into the child's. A pool
nested inside another then looks like a mix of two hues, a dark chamber under a bright parent glows faintly through the
glass, near-similar hues (one step apart) read as the same colour, and players cannot tell which pool is astray, which
clash is the one the exclusion forbids, or whether a dark target is really dark. *Causes guarded against here:* the
truth is one integer hue and one lit flag per chamber, computed along one path, with no mixing; each chamber's hue is
named by its glyph and number, its light and target state are explicit in the readout, the clashing walls are listed,
and every chamber and gate is text-describable. *Residual risk:* the renderer (R03-G16-04/05) must draw each pool from
the CPU readout only, show the glyph on every lit pool, mark dark chambers with an unlit symbol rather than a dim
colour, keep glass tints and tube gradients out of the pool colour, and outline clashing walls; that is checked there
with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, two shared functions as extensions, no constitution deviation.
