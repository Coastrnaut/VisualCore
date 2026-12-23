# Implementation Plan: R03-G17-01 — Photon Orchard: domain rules and normalized action contract

**Branch**: `r03-g17-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds a shared, game-free lattice direction type and a lattice step to `VisualCoreMath` and Photon
Orchard's pure rule kernel (owner ruling 2026-12-03; spec FR-R03G1701-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `LatticeAxis`, the six axis directions of the integer lattice in the fixed order +x, +y, +z, −x, −y, −z, with
     `unit`, `opposite`, `turned(by:)` (through `RingTurns`) and `name`. No integer axis type exists; the orchard's
     prism dials and beams are its first users.
   - `GridPoint.stepped(along:)` (one cell along an axis, nil on overflow) and `GridPoint.isInside(size:)` (the box
     test of a lattice of the given sides). No shared lattice step or 3D box test exists.
   Both have `///` docs, an API-baseline update, a README row and their own tests (`LatticeAxisTests`,
   `GridPointLatticeTests`), each in its own file so `GridPoint.swift` keeps its writer.
2. **Photon Orchard's pure kernel `PhotonOrchardCore`** in `Packages/ExperiencesRound03`, modelled on
   `ColorVaultsCore`:
   - a versioned integer level (lattice size; emitters, prisms, fruits and leaves by cell; pinned prisms; budget;
     impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
   - the setting (a direction per prism), beam traces (`stepped(along:)`, `isInside`, `HueStep.adding`, the loop key),
     the readout, the judgement (`unripe` with dark and bruised fruits and lost beams) and its prefix-sound constraint
     form over the turnable prisms;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance (Move = `DialTurn`), the readout hash and the judgement digest over reachable
     settings (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `PhotonOrchard` joins CI round-three host group c
(research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `GridPoint` (`init(x:y:z:)`), `HueStep` (`init?(_:)`, `init(wrapping:)`, `adding(_:)`, `glyph`,
    `name`), `HueGlyph`, `RingTurns.stepped(_:direction:count:)`, `DialTurn` (`init?(control:direction:)`),
    `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and the new `LatticeAxis`,
    `GridPoint.stepped(along:)` and `GridPoint.isInside(size:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)` and `joined`, `SnapshotHistory`,
    `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`,
    `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` and
    `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint form; the solver is
    R03-G17-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G17-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'LatticeAxisTests|GridPointLatticeTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhotonOrchardCoreTests`,
    and `Packages/VisualCore` (scheme `VisualCore-Package`, `VisualCoreMathTests/LatticeAxisTests` and
    `VisualCoreMathTests/GridPointLatticeTests`). They need the owner's Developer Tools step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement walks at most 11,540 cells (research S3); the digest visits at most 1,296
  settings; the fixture's 216 settings are enumerated in the tests. Measured on the host, not asserted; each test class
  under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 2 new shared source files, 2 shared test files; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `LatticeAxis` and the lattice step name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Axis, step and independent trace tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every fruit, prism and beam is text-describable, glyphs and arrows not colour. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; every trace bounded by its loop key. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G17. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  LatticeAxis: plusX … minusZ ── unit, opposite, turned(by:) (RingTurns), name   new (LatticeAxis.swift)
  GridPoint (existing: x, y, z, vector, manhattanDistance)
      ── stepped(along:) → GridPoint?, isInside(size:) → Bool                    new (GridPoint+Lattice.swift)
  HueStep, HueGlyph, RingTurns, DialTurn, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

PhotonOrchardCore
  PhotonOrchardLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, object(at:) cell map
      ── validate → PhotonOrchardError
  OrchardSetting (a raw direction per prism)
  PhotonOrchardField
      trace(level, setting, emitter:) → BeamReadout
          cell = cell.stepped(along: dir); !isInside → out; leaf/emitter → lost; fruit → arrives;
          prism → hue = hue.adding(shift), dir = setting's; (prism, dir, hue) seen → loop
      readout / judge / physicalJudge          solved | unripe(dark:bruised:lost:) | impossible
      firstViolation(level, prefix:) → Int?    decided beams only: 0 lost, 1 wrong hue, 2 dark when all decided
      variables(level), domainSize 6           turnable prisms in order; value the raw direction
      turns(level, setting) / turned(level, setting, turn) → OrchardSetting?   LatticeAxis.turned(by: ±1)
      readoutHash(level, setting), judgementDigest(level)   ReachableDigest, nil above 4,096 settings
      prismID(level, control:) / control(level, id:)  p<k>, canonical only
      describe(level, setting, fruit:/prism:/beam:)
  PhotonOrchardPlay (state, SnapshotHistory) ── apply(PhotonOrchardAction) → Result<Outcome, ActionRejected>
  PhotonOrchardPuzzle: PuzzleRules (State = OrchardSetting, Move = DialTurn)
```

Package dependency graph: `PhotonOrchardCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G17-10; no XcodeGen change here (the products join `project.yml` at R03-G17-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)` (the beam paths become the
spline light tubes); nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G17-04
(snapshots) and R03-G17-05 (the program); this feature has no GLSL. Device automation: none here; the device rows come
at R03-G17-10 and run only after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/LatticeAxis.swift                                  new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/GridPoint+Lattice.swift                            new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/LatticeAxisTests.swift                          new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/GridPointLatticeTests.swift                     new (agent A)
docs/api/visualcore-public-api.txt                                                            update (lead, --update)
Packages/VisualCore/README.md                                                                 modify (lead)
Packages/ExperiencesRound03/Package.swift                                                     modify (lead)
.github/workflows/ci.yml                                                                      modify (lead)
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardLevel.swift                       new (agent B)
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardField.swift                       new (agent B)
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPlay.swift                        new (agent C)
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPuzzle.swift                      new (agent C)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardTestFixtures.swift           new (agent B)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardLevelTests.swift             new (agent B)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardFieldTests.swift             new (agent B)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardPlayTests.swift              new (agent C)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardPuzzleTests.swift            new (agent C)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardCounterexampleTests.swift    new (agent D)
README.md, docs/automatedtesting.md                                                           modify (lead)
```

Interfaces: [contracts/photon-orchard-core.md](contracts/photon-orchard-core.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, size (3 sides 1 … 5, 2 … 64 cells), emitters (1 … 4; directions 0 … 5, hues
  0 … 11), prisms (1 … 8; shifts 0 … 11, directions 0 … 5), pinned (sorted, distinct prisms; 1 … 4 turnable), fruits
  (1 … 6; hues 0 … 11), leaves (0 … 16), cells (each 3 coordinates inside the lattice, no two objects in one cell),
  budget (1 … 60), startSolved (the start setting does not solve). The first bad value throws `PhotonOrchardError`
  with an `r3-g17.*` reason code; decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** every hue is a `HueStep`, reduced mod 12 at every prism by `adding(_:)`; directions step with
  `LatticeAxis.turned(by:)` (`RingTurns.stepped` on 6). Coordinates stay in 0 … 4 inside the lattice and leave it by
  one cell at most before the beam ends, so `stepped(along:)` never returns nil for a valid level (the field treats
  nil as `out`, fail-closed). No float exists.
- **Termination:** every prism entry adds a new (prism, direction, hue) key or ends the beam as `loop`; with at most
  576 keys and at most 4 empty cells between objects, every trace ends (research S3).
- **Constraint soundness:** variables are the turnable prisms in order, each with domain 0 … 5. A beam is decided when
  its trace ends before an undecided prism, and a decided trace never changes when later variables are fixed, so a
  refuted prefix has no solving completion. The independent model on 2026-12-23 (research S4): `ProductSearch` over
  the fixture does 19 units of work with 13 dead ends on constraint 0, 2 on 1 and the one solution [1, 2, 5];
  counterexample 1, 7 units, no solution (5 on 0, 1 on 1); counterexamples 2 and 3, 7 units, one solution each ([4],
  [0]; 5 on 0). The tests repeat the brute-force comparison over every prefix.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter` the two shared test classes |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (and the two shared files) |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `PhotonOrchard` added, run with `swift test` (research S8) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal`, maxLength 10 (one solving setting among the 216); the fixture's
shortest witness is 5 steps, reached by 30 shortest sequences; `PuzzleValidator` saturates its path and solved-state
counts at 2, so it reports shortest 5, one solved state and 2 shortest paths (the tests count the 30 themselves); its
explored count is read from the first host run (research S5). `PhotonOrchardError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g17-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all). The traces, judgements and counts are
predicted by the independent Python model (research S7); the fingerprints, readout hash and judgement digest are
predicted by it before the first build from the contract's canonical bytes, pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (a plain-loop trace with literal offset triples, written
separately from the kernel and the shared functions, every setting of each counterexample enumerated). Device
automation: none.

## Rollback

Revert the commits. The game target, `LatticeAxis` and the lattice step are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `LatticeAxis.swift`, `GridPoint+Lattice.swift` and their tests.
- **Agent B:** Level, Field, the shared test fixtures and the level and field tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 30 objects (cells of three integers each); a readout holds at most 4 beam paths of
2,885 cells (about 280 KB at 24 bytes a cell), 6 fruits and 8 prisms; a judgement digest holds at most 1,296 settings
of at most 8 integers (under 1 MB).

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer blends crossing light tubes additively, tints each glass prism with the hues
passing through it and lets bloom from a ripe fruit spill onto its neighbours. Where two beams cross in an empty cell
the tube looks like a third hue, a prism carrying two beams glows in a mix of both, a bruised fruit next to a ripe one
looks half-lit, and near-similar hues (one step apart) read as the same colour, so players cannot tell which beam
bruises which fruit, which beam is lost behind a leaf, or which way a prism points. *Causes guarded against here:* the
truth is one integer hue per beam segment and one path per beam, computed with no mixing; each fruit's target and
arriving hues are named by glyph and number and its state is explicit in the readout, every lost beam names how it was
lost, and every prism's direction is an axis with a name. *Residual risk:* the renderer (R03-G17-04/05) must draw each
tube from the CPU path only, show the hue glyph along every tube, keep crossing tubes separate (no additive blending of
truth colours), mark a bruised fruit with its own symbol rather than a dimmer glow, draw every prism's direction as an
arrow, and end lost beams with a visible break mark; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, one shared enum and two shared functions, no constitution deviation.
