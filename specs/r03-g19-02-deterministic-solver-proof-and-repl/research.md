# Research: R03-G19-02 — Pendulum Timeglass solver, proof and replay

## 0. Read-only audit (2026-12-25, at commit `4e99f9e2c`)

- `PendulumTimeglassCore` (R03-G19-01, pass 2026-12-25) holds `PendulumTimeglassLevel.swift`,
  `PendulumTimeglassRun.swift`, `PendulumTimeglassPlay.swift` and `PendulumTimeglassPuzzle.swift`; no solver, replay or
  board rule exists. `PendulumTimeglassPuzzle` has `rulesID` `r03-g19-pendulum-timeglass`, `start`, `moves(in:)`,
  `apply(_:to:)` and `isSolved(_:)` (`physicalJudge` is `synced`).
- `PendulumTimeglassRun.domainSizes(level)` returns `Array(repeating: 2, count: freePendulums.count * loop)`;
  `schedule(_:values:)` is nil unless one value per entry, each 0 or 1, and fills locked pendulums from their start
  holds; `constraintCount(_:)` returns 2; `firstViolation(_:prefix:)` is documented sound on prefixes and on a full
  prefix nil exactly when `physicalJudge` is `synced`; `violates(_:prefix:constraint:)` is false outside 0 ..< 2.
- `PendulumTimeglassRun.moves(level, schedule)` lists every free pendulum in index order, each slot 0 ..< loop
  (none when the slot count differs from the loop); `applied` adds or removes the pendulum, keeping the list sorted,
  nil for any toggle not in `moves`. `pendulumID(_:pendulum:)` returns `"p<k>"` or nil; `pendulum(_:id:)` inverts it.
- `TimeglassJudgement` is `synced(tick:)`, `contact(tick:first:second:)`, `unsynced` or `impossible` (only `judge` on a
  `certifiedImpossible` level returns the last); `canonicalText` gives `synced:<t>`, `contact:<t>:<i>,<j>`, ….
- `PendulumTimeglassPlay.apply(_:) -> Result<Outcome, ActionRejected>` checks levelEnded, staleTick (`tick < 0` or
  `tick <= last accepted tick`), unknownPendulum, badSlot, lockedPendulum, budgetExhausted, then nothingToUndo /
  nothingToRedo; `fingerprint` covers the level fingerprint, `schedule.line`, `edits` and `outcome.canonicalText`,
  never the tick. A commit maps `judge` as synced → `solved`, impossible → `impossible`, otherwise `failedCommit`.
- `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:) throws(ProductSearchError) ->
  CheapestDialOutcome?` returns nil before any work when `RingTurns.costRows(from:sizes:wraps:)` is nil; otherwise
  it records every solution into `CheapestSolution` and returns `search`, `best`, `bestCost`, `bestChanged` and
  `steps` (`RingTurns.steps(from:to:sizes:wraps:)`; a line entry moves +1 or −1, entry by entry in index order).
- `ProductSearch.run` and `RefutationChecker.verify` live in `ProductRefutation.swift` (there is no separate
  `RefutationChecker.swift`). `ProductSearch.maxVariables` is 64; the search throws `domain`, `variables`, `budget`,
  `keepLimit` before any node. `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int` checks
  size, tiling, then judgements (`size`, `gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`).
- `PuzzleContrast.first(_:from:reason:)` skips moves `apply` refuses and returns the first accepted move whose state
  `reason` judges failing. `PuzzleReplay.digest(from:actions:apply:fingerprint:)` chains `actions.count + 1`
  fingerprints through `FingerprintChain` (UTF-8 then LF, SHA-256 lowercase hex); `replayed(_:moves:from:)` returns
  nil at the first unlisted or refused move.
- `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate` (`verdict`, `explored`, `shortest`, `solvedStates`,
  `shortestPaths`, `maxBranching`); `PuzzleLevel` takes `uniqueness` and a `FairnessBudget(minLength:maxLength:
  maxBranching:nodeBudget:)` (defaults 1, —, 64, 100,000).
- Photon Orchard (R03-G17-02) composes `CheapestDialSearch.run` with `wraps` all true; its result shape (`solved`,
  `trivial`, `unsolvable(work:certificate:)`, `undecided(work:)`) is reused here by name and meaning.
- The names `PendulumTimeglassSolver`, `TimeglassSolverError`, `TimeglassSolverResult`, `TimeglassWitness`,
  `TimeglassContrast`, `PendulumTimeglassReplay`, the internal `TimeglassJudgementMemo` and `searched`, and an
  `isBoard` in `PendulumTimeglass/` have no whole-word match under `Packages/` or `Apps/` (grep, 2026-12-25).

## Decisions

- **S1 Search.** Decision: `CheapestDialSearch.run` over `domainSizes` with sizes 2, `wraps` all false,
  `keepLimit` 65,536 and `violated` the memo closure around `firstViolation`. Rationale: the lifted search-and-keep
  step already counts solutions, keeps the cheapest and returns the steps; with line costs 0 / 1 the cost is the
  toggle count (clarify Q3). Alternatives: `PuzzleShortestPath` breadth-first walk (up to 2³² states for the same
  answer; rejected, spec §Why not a breadth-first walk); a private keeper (duplicate under §Rejection).
- **S2 Whole-loop judgement memo.** Decision: an internal `TimeglassJudgementMemo` value captured by the closure:
  per depth c = 0 … F − 1 one (key, judgement) pair, key = the first c · loop entries; a full vector is judged once
  and not kept. Rationale: the run decides a free pendulum only when its whole loop is in the prefix, so the
  judgement changes only at whole loops; model runs fx-small 721 (of 1,351 nodes), quad 7,841 (of 14,701). Alternatives:
  `firstViolation` at every node (correct, more runs); a per-pendulum trajectory table (a second contact test,
  rejected); an unbounded dictionary of prefixes (4,482,049 keys on wide, rejected); a shared "judge by blocks"
  parameter (one user so far, rejected under the owner rule of 2026-12-03).
- **S3 Board rule.** Decision: `PendulumTimeglassPuzzle.isBoard(_:)` exactly as clarify Q4 (loop lists, strictly
  ascending, indices 0 … n − 1, locked pendulums exactly at their start slots); budget checked first. Rationale:
  same order as R03-G17-02 and R03-G18-02. Alternatives: normalising a schedule (silently drops or moves holds).
- **S4 Entry vector and toggles.** Decision: entry e ↔ free pendulum `freePendulums[e / loop]`, slot `e % loop`;
  start value 1 exactly when that pendulum is in `start.holds[slot]`; a step (e, ±1) becomes
  `TimeglassToggle(pendulum: freePendulums[e / loop], slot: e % loop)`. Rationale: the order of `domainSizes` and
  of `PendulumTimeglassRun.moves`, so the toggles are puzzle moves in entry order (FR-R03G1902-004).
- **S5 Work and budget.** Decision: work = visited search nodes (`outcome.search.work`); budget 1 … 100,000,000,
  default 4,000,000. The contrast and the target re-judgement are not counted. Rationale: one number to bound and
  report, as in R03-G17-02.
- **S6 Contrast.** Decision: `PuzzleContrast.first(PendulumTimeglassPuzzle(level:), from: target)` with reason
  `physicalJudge` when not `synced`. Unlike Wavefront Weaver, a toggle can keep the alignment (counterexample 3), so
  the contrast is not always the first listed toggle; the tests assert the skips on cx-still, sf-03, sf-12 and sf-16.
- **S7 Seeded table.** Decision: the 20 levels `r03-g19-sf-01` … `-20` of spec §Model predictions (seed 1902), built
  through the level initializer in the tests as literals; their budgets as listed there.
- **S8 Replay.** Decision: `PuzzleReplay.digest` over a fresh `PendulumTimeglassPlay(level:)`; the 21-action list on
  fx-small pinned by the RECORD rule; `lockedPendulum` checked separately on `r03-g19-locked`.
- **S9 Certificate checker.** Decision: `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for
  dead ends and, for solutions, `schedule(level, values:)` existing and `physicalJudge` `synced`; domain sizes other
  than `domainSizes(level)` refused with `.size` before any entry. Never the solver; `certifiedImpossible` ignored.
  Alternatives: `firstViolation` nil as the solution test (same judgement as the search; no cross-check).
- **S10 Timeline-run observation.** Decision: an internal `searched(_:start:budget:)` returns
  `(result, timelineRuns)`; public `solve` forwards. Rationale: tests use `@testable import`, so no public surface
  is added for a measurement. Alternatives: a public counter (API noise); timing (not deterministic).
- **S11 Witness actions.** Decision: toggle i (0-based) → `.toggle(pendulum: id, slot: s, tick: i + 1)` with id
  `pendulumID(level, pendulum: k)`, then `.commit(tick: n + 1)`; a nil id (never on a board) gives an empty list.
  Rationale: ticks strictly increase from 1, so no `staleTick`; the play then decides `budgetExhausted` and
  `impossible`.

## Tuning

To be filled in after the first host run (`host-core`): which model values held on the first run, which RECORD
values were printed and pinned after `host-core-r2`, the measured duration of each new test class on the host, and
whether the memo's run counts (fx-small 721, quad 7,841) held. Nothing is tuned before that run.
