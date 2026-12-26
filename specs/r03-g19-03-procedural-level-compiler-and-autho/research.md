# Research: R03-G19-03 — Pendulum Timeglass curriculum

All facts were checked read-only at commit 1bc82161f (unchanged through f29d1526c for the files this feature reads)
and on the specify- and clarify-time exact model of the committed R03-G19-01 rules and R03-G19-02 solver (lead
scratchpad `g1903/`: `tgbase.py`, `compiler.py`, `probe.py`, `authored.py`, `catalog.py`, `validate.py`,
`certify.py`, `cx.py`, `firstdrafts.py`, `dup.py`, `clarify_seeds.py`, `clarify_band3.py`, `clarify_budget.py`,
`clarify_draws.py` and their `.json`/`.out` outputs, all kept; built on `g1901/` and `g1902/`). Model figures are
labelled as model; the Swift figures are recorded in §Tuning after the probe test runs. Three plan-time model runs
were made with scripts kept beside the model (`plan_stages.py`, `plan_stages2.py`, `plan_small.py`, output
`plan_stages.out`, `plan_small.out`; no file in the repository): the first seed of every stage reason and repair kind
(D14), and the small test manifest with its cross-band copy and exhausted shape (D11); their figures are labelled
"plan-time model".

## D1 — Nothing lifted; every game-free step is shared

- **Decision:** no VisualCore change (spec clarify Q7). The compiler calls `CurriculumRepair.repaired`,
  `CurriculumDraw.competitor`, `CurriculumIdeas.isTaught`, `PuzzleWalk.walk`, `PuzzleReplay.replayed`,
  `CurriculumAcceptance.accept`, `CurriculumBandFiller.fillOne`, `CurriculumBandAssembly.assemble` and `joinBands`,
  `CanonicalJSON.leastFingerprint`, `CurriculumManifestCheck`, `CurriculumText` and `CurriculumDocument.decodeCatalog`;
  the free rejection string carries `blocked`, `clash` and `walk`. `CurriculumIdeas.firstTwin` is not called (no
  relabeling twin exists: pivots are drawn strictly increasing and every pendulum has its own track).
- **Rationale:** owner reuse ruling 2026-12-03. What stays in `PendulumTimeglassCore` is game rule: the
  hidden-schedule draft with its hold classes, the draft run helper and its level-free judgement (built only of
  `ShuttleStep`, `TimeglassSchedule.isHeld`, `BodyContact`), the window-and-lock repair, the ideas and the key's image
  layout with its line mirror.
- **Alternatives:** a shared "mirror a line" helper (one user, two images); a shared "separate by synchronizing tick"
  repair (the tick is this game's rule); `firstTwin` with an empty setting list (tests nothing). All rejected in
  clarify Q7.

## D2 — The draft and `draftPositions`

- **Decision:** `draft` follows spec clarify "Draws of one attempt" 1 … 8 exactly (one `int` call per count and per
  list choice even for one value). Pivots: k = 0 at A + `int(margin)`, else pivot(k − 1) + A(k − 1) + A + 1 −
  `int(overlap)`; the offset list −A … A ascending without the start positions of earlier pendulums (`blocked` before
  the offset draw when empty, a guard never reached: D14); the direction list (+1, −1) without the outward one; the
  width pivot + A of the last pendulum + 1 + `int(margin)` (`blocked` after the draw when above 24); hidden holds with r
  = T mod loop: a locked pendulum `int(0 … 1)` per slot ascending (1 held), a free one its class `int(0 … 3)`: none,
  slots 0 ..< r, slots r ..< loop, every slot. Its positions come from the internal
  `draftPositions(pivots:amplitudes:offsets:directions:` `loop:schedule:through:)`: row 0 the start positions, then per
  tick t every pendulum not held (`schedule.isHeld(k, atTick: t, loop:)`) takes one `ShuttleStep.stepped()`; a contact
  (`BodyContact.first(previous: current:)`) at any tick 0 … T is `clash`; the marks are row T.
- **Rationale:** before the marks are known no level exists, and the hidden schedule never becomes one (the
  initializer refuses a synchronizing start, `startSolved`); R03-G19-01's public API must not change. The helper adds
  no rule: it is the run's own step over the same shared primitives. The tests require `draftPositions(…, hidden,
  through: T) == PendulumTimeglassRun.positions(probeLevel, hidden)[0 … T]` and equal to
  `TimeglassFixtures.plainPositions` on every probe-test draft that reaches the probe and every catalog level
  (SC-R03G1903-009). Precedent: Wavefront Weaver's node helper (R03-G18-03 research D2), Photon Orchard's beam walk.
- **Alternatives:** a scratch level at guessed marks (another draw-free rule to keep equal); a public level-free run in
  `PendulumTimeglassRun` (changes R03-G19-01's API and pins).

## D3 — The level-free judgement `draftJudge` and domain vectors (planning finding)

- **Finding:** spec clarify Q2 step 7 says that a probe start which synchronizes is the competitor (`ambiguous(goal,
  [probe start])`) and that the repair compares the competitor's synchronizing tick c with the hidden one h. In that
  case the probe level does not exist (the initializer throws `startSolved`), so neither `PendulumTimeglassRun.
  physicalJudge` nor `PendulumTimeglassRun.schedule(_:values:)` can be called on it. The model (`compiler.py`) builds
  its level object anyway and validates separately; Swift cannot. The plan-time model shows the path is frequent:
  194, 136, 100, 22 and 42 of 1,000 probe attempts per band have a synchronizing probe start (plan-time model).
- **Decision:** internal, level-free helpers over the recipe, each built on `draftPositions` and shared primitives
  only:
  - `freePendulums(_:)`: indices not in `recipe.locked`, ascending;
  - `goal(_:)` and `values(_:_:)`: the domain vector of a schedule, per free pendulum ascending, per slot ascending,
    1 when held (the `PendulumTimeglassRun.domainSizes` order); nil for a schedule with another slot count;
  - `schedule(_:values:)`: the inverse (locked pendulums at their hidden holds, which are level data), nil unless one
    0/1 entry per variable;
  - `draftJudge(_:_:)`: scanning ticks 0 … window last over `draftPositions`, the first `BodyContact.first` gives
    `.contact(tick, first, second)`, else the first tick inside the window with every bob on its mark gives
    `.synced(tick)`, else `.unsynced` (exactly the run's judgement order, R03-G19-01; never `.impossible`).
- **Checks:** on every probe-test draft and catalog recipe whose probe level builds: `draftJudge(recipe, s) ==
  PendulumTimeglassRun.physicalJudge(probeLevel, s)` for the hidden schedule and the competitor;
  `PendulumTimeglassRun.schedule(probeLevel, values: goal(recipe)) == recipe.hidden`; `schedule(recipe, values: v) ==
  PendulumTimeglassRun.schedule(probeLevel, values: v)` for every certificate solution. On every draft with a
  synchronizing probe start: `draftJudge(recipe, probeStart)` is `.synced` (the reason the level refused it).
- **Held in reserve:** once the probe level exists, the repair may read the competitor through the run directly;
  used only if an equality test fails, and the tests compare both either way.
- **Alternatives:** building a scratch level at another start (no start is guaranteed not to synchronize); reading
  the tick from the initializer's error detail text (not a contract).

## D4 — The probe and the first listed toggle; why the probe's `invalidLevel` is unreachable

- **Decision:** internal `firstToggle(_ recipe:) -> TimeglassToggle?`: the first free pendulum, slot 0 (nil only for
  a recipe without a free pendulum, which the shapes exclude). `probeStart` applies it (the pendulum added to or
  removed from slot 0, list sorted). `probeLevel` builds the recipe's level at the probe start (id "pt-key", budget
  40); `.startSolved` → the caller's `ambiguous(goal, [values(probeStart)])`; any other refusal → `invalidLevel`.
  `probe` solves the probe level from the hidden schedule (`solve(probeLevel, start: hidden)`, default budget; a
  thrown `TimeglassSolverError` is `invalidLevel`) and maps the result as Q2 step 7.
- **Argument (every initializer rule holds for a draft of a shape that passes the shape checks):** id "pt-key" is a
  slug of 6; width ≥ 3 (pivot0 ≥ A ≥ 1, width ≥ pivot0 + A + 1) and ≤ 24 (`blocked`); 1 … 4 pendulums (pattern
  length); amplitudes within 1 … 4; tracks: pivot0 − A0 = margin ≥ 0 and pivot(k) − A(k) = pivot(k − 1) + A(k − 1) +
  1 − overlap ≥ pivot(k − 1) − A(k − 1) ≥ 0 (overlap ≤ 2, A ≥ 1), and pivot + A strictly rises with k, so the last
  pendulum's right end (width − 1 − margin) bounds every track; offsets drawn from −A … A; directions never outward;
  marks distinct (no contact at T) and on their tracks (a run stays on its track); loop from the shape (2 … 8);
  holds: `loop` sorted lists (the hidden schedule and the toggled probe start); locked sorted, never every pendulum
  (patterns hold an "f"; a lock repair needs two free pendulums); budget 40; no start contact (tick 0 positions do
  not depend on holds and the offsets exclude taken positions). Window and horizon: 0 ≤ T − before and T + after ≤
  120 hold for the standard shapes (T ≥ 3, before ≤ 1; T ≤ 12, after ≤ 1), but **not for every shape the spec's
  bounds allow** (ticks lower bound ≥ largest loop ≥ 2 with before up to 4 gives T − before = −2; ticks up to 120
  with after up to 4 gives a horizon of 124). **Adopted in the spec at the checklist step (2026-12-25):** the shape
  check refuses `before` with `before.upperBound > ticks.lowerBound` and `after` with
  `ticks.upperBound + after.upperBound > 120`
  (both inside the existing reasons and order; the standard and test shapes pass). With it the argument holds for
  every valid manifest; without it the claim is limited to `standardShapes` (the outcome stays fail-closed either
  way: such a draft is `invalidLevel`, never accepted). The solve cannot throw: budget 4,000,000 is in range and the
  hidden schedule is a board of the probe level (`loop` sorted slots, indices in range, locked holds equal to the
  start's because the probe toggles a free pendulum only).
- **Check:** `firstToggle(recipe) == PendulumTimeglassRun.moves(probeLevel, recipe.hidden).first` on every
  probe-test draft and every catalog recipe (`recipe(of:)`); the probe `invalidLevel` asserted absent over the probe
  test's drafts and the catalog; a hand recipe of width 25 reaches it directly.

## D5 — The window-and-lock repair

- **Decision:** `repair(_:competitor:mostLocked:)` with c = the `draftJudge` tick of the competitor and h = the
  `draftJudge` tick of the hidden schedule (both synchronize: the competitor is a certificate solution or the
  synchronizing probe start): c < h → window first tick c + 1; c > h → window last tick (and the horizon) c − 1;
  c = h → while the locked pendulums are fewer than `mostLocked` and two or more pendulums are free, lock the first
  free pendulum (ascending) whose holds differ from the competitor's (inserted into `locked`, sorted; its hidden holds
  become level data and the start keeps them); otherwise nil. Nil also when the competitor is not a full schedule of
  the recipe or equals the hidden one. The internal `repaired(_:mostLocked:maxRounds:)` runs
  `CurriculumRepair.repaired` (`maxRounds` 8) and counts the rounds; the competitor's domain vector is read back with
  the level-free `schedule(_:values:)` (D3).
- **Rationale:** clarify Q2 step 7: only the window and the locked list change, so the hidden schedule stays
  synchronized at h (h stays inside the narrowed window; the locked pendulum keeps its hidden holds) and the
  competitor loses (its tick leaves the window, or the locked pendulum's holds no longer match). h is the
  physical synchronizing tick of the hidden schedule, which may precede T when the window was widened before T and
  the bobs already align there; the window still contains it. Counterexample 1 (`cx-slot`) proves the nil path:
  the competitor "-|-|0" synchronizes at tick 4 like the hidden "-|0|-", the window cannot narrow and one free
  pendulum cannot be locked.
- **Model:** at most 2 repair rounds in the catalog and in the 1,000-attempt probe. First uses (plan-time model,
  probe seeds `derive(0x1903 ^ b, index: k)`, b the band index): window first tick at b 2, k 5 (later `ambiguous`;
  first accepted b 2, k 347, window 9 … 9); window last tick at b 2, k 13 (first accepted b 2, k 69, window 3 … 3);
  lock at b 3, k 0 (later `outOfBand`; first accepted b 3, k 144, locked [1, 2]). Catalog: first window-first repair at
  index 43, attempt 5; window-last at index 42, attempt 0; lock at index 62, attempt 1. These accepted seeds are the
  fixed repair fixtures of the compiler tests (one per kind).

## D6 — The walked start

`started(_:walk:random:)`: the walk length `int(walk)`, then `PuzzleWalk.walk(PendulumTimeglassPuzzle(level:
probeLevel), from: hidden, steps: n, random: &random)` (nil → `walk`), then `PuzzleReplay.replayed` from the hidden
schedule (nil → `walk`, unreachable). The walk excludes only a toggle back to the schedule before the last toggle, so
a walk may come back to a synchronizing schedule (`invalidLevel` when the level refuses the start, model 9 in the
catalog, the first at index 31, attempt 1) or toggle one entry twice (`outOfBand` from acceptance, counterexample 3).
`walk` is unreachable: every step lists free · loop ≥ 2 toggles, all applicable, and excludes at most one.

## D7 — Acceptance

`accept(_:target:moves:slack:)`: `physicalJudge(level, target)` must be `.synced` (`targetFails`);
`PendulumTimeglassSolver.solve(level, start: nil, budget: workBudget)` (a thrown `TimeglassSolverError` is
`invalidLevel`); `solved` → kind `.solved` with the witness, `trivial`/`unsolvable`/`undecided` → that kind and no
witness; `CurriculumAcceptance.accept` with the summary of spec Q4 (certified `certificate != nil`, unique
`isUnique`, `targetMatches: witness.target == target`, `moveCount`, `hasContrast: contrast != nil`), `largestBudget`
40 and `replays` = `PendulumTimeglassReplay.verify` on the level rebuilt with budget moves + slack (flag kept; a
refused rebuild is `unverified`). The band's move range is the only move check. An internal overload with a
`budget:` parameter lets the tests reach the thrown path (`budget: 0` → `.budget(0)` → `invalidLevel`) and the shared
`undecided` (`budget: 1` → `.undecided(work: 1)`), as R03-G18-03's analyze F12.

## D8 — The geometry key

As spec clarify Q5: `CanonicalJSON.leastFingerprint` over two images of the recipe at its hidden schedule: identity
and line mirror. An image is {"loop": L, "pendulums": rows, "width": w, "window": [first, last]}, one row per pendulum
[pivot, A, offset, direction, mark, locked 0/1, then one hold bit per slot of a locked pendulum's hidden holds (all 0
for a free pendulum)], rows sorted ascending (`lexicographicallyPrecedes`). The mirror maps pivot p → w − 1 − p, mark
m → w − 1 − m, offset o → −o, direction d → −d (hold bits unchanged: time is not mirrored). The horizon equals the
window's last tick and is not keyed. `geometryKey` unwraps with `?? CanonicalJSON.fingerprint(identity image)` (never
nil; no force unwrap). The start, the free pendulums' hidden holds, budget, slack, id, idea and note are not keyed.
The model's key values differ from Swift's (its own JSON text); only the equalities carry over (100 distinct keys;
authored 7 and its three copies one key).

## D9 — Recompilation in the tests; context lifecycle

- **Decision:** each band recompiles in one parameterized test case through `compileBand` (five cases) and one
  generated slot per band through `compileSlot` (the shared `CurriculumBandFiller.fillOne` with the seen set of the
  band's authored levels and the stored generated entries of earlier slots), required equal field by field to the
  stored entry after `placed`; the full `compile` runs only in the probe's write path. The stored catalog is decoded
  once per process (`static let` in the curriculum suite).
- **Rationale:** FR-R03G1903-010; the model compiles the catalog in 0.44 s (Swift about 6 s, band 5 about 4 s), so no
  per-slot split is needed unless a band case nears 30 s (§Tuning). `compileSlot` stays public so the slot proof does
  not copy the filler loop.
- **Alternatives:** per-slot cases (no time need known); copying the filler loop (reuse ruling).

## D10 — Authored recipes

The spec's 10 recipes, found by `g1903/authored.py` with each band's generator from `SeededRandom(derive(derive(S,
1000 + i), k))` and checked on the model (`catalog.py check_authored`): probe `settled` (0 repair rounds), unique,
certified, the stated moves, a contrast, ideas within the band's and earlier ones, the tag among the ideas. The Swift
compiler's authored check (repair with 0 rounds, level, acceptance with moves 1 … 12 and the recipe's own slack, idea
gate, seen) is the evidence; the tag among the ideas is a test assertion, not a compiler refusal (as R03-G17/G18).
Model predictions for the tests (hard: no draw involved): moves 2, 2, 2, 2, 3, 3, 4, 4, 9, 6; budgets 6, 6, 6, 6, 6,
6, 7, 7, 11, 8; work 7, 7, 31, 15, 29, 91, 31, 151, 181, 125; certificate entries 4, 4, 16, 8, 15, 46, 16, 76, 91,
63; the witnesses and contrasts of the spec table; authored 1's "pt-key" fingerprint at budget 40 begins
`d0348ab8d7025097552e`, authored 7's `f7543b6da48172052fc4`; the stored pt-001 fingerprint begins
`98291b89a05141fc915f` and its digest line ends " 2 0|0" (the model's canonical encoding gives the pinned Swift
fingerprints of all 10 committed R03-G19-01 fixtures).

## D11 — Attempts, the standard manifest and the small test manifest

- Attempts 2,000 per level in every band (clarify: band 5 fills 18 slots in 354 attempts; the worst slot of the
  standard manifest needs 51, of 60 alternative seeds 206); the lead may lower or raise them after the probe
  (§Tuning), never the shapes' ranges (the probe may only narrow them).
- **Small test manifest** (`TimeglassCompilerFixtures.smallManifest`, seed `SeedDerivation.derive(0x5EED_1903, index:
  0)`): before and after 0 … 0, walk 1 … 3, moves 1 … 3, slack 4, attempts 300, the cumulative standard ideas, the 10
  standard authored recipes, and one (pendulum count, loop) class per band that no other band and no authored recipe
  has (authored classes: 1 pendulum on loop 2; 2 on loops 3 and 4; 3 on loops 4 and 5; 4 on loop 4): band 0 "f" on
  loop 3 (A 1 … 2, margin 0 … 2, T 3 … 8, Most L 0), band 1 "fl", "lf" on loop 2 (A 1 … 2, overlap 1 … 2, margin
  0 … 1, T 2 … 8, Most L 1), band 2 "ff" on loop 2 (as band 1, Most L 0), band 3 "fff" on loop 3 (T 3 … 8, Most L 1),
  band 4 "f" on loop 4 (margin 0 … 2, T 4 … 10, Most L 0). The key keeps the width, loop and pendulum count, so no
  generated key repeats across bands. Plan-time model: every band fills its 18 slots (attempts 56, 43, 52, 116 and
  124; rejections band 0 ambiguous 38; band 1 clash 18, ambiguous 7; band 2 ambiguous 26, clash 8; band 3 clash 60,
  ambiguous 38; band 4 ambiguous 104, duplicate 2), generated moves 1 … 3, no key repeated across bands.
- **Exhausted band:** band 0 of the small manifest replaced by a shape with pattern "ff", loop 2, amplitudes 4 … 4,
  overlap 0 … 0, margin 4 … 4, ticks 2 … 4 and attempts 5: pivots 8 and 17, width 17 + 4 + 1 + 4 = 26 > 24, so every
  draft is `blocked` after its right-margin draw; `compileBand` throws `.exhausted(band: 0, level: 2, rejections:
  ["blocked": 5])` (arithmetic; plan-time model: blocked 5 of 5).
- **Cross-band duplicate:** the line mirror of authored index 2 (authored 3, width 11: (3,2,−2,+1,1); (7,2,+1,−1,6) L;
  the copy (7,2,+2,−1,9); (3,2,−1,+1,4) L, holds and start unchanged), tagged `lock` with its own note, placed at
  authored index 8, passes `checkAuthored` in band index 4 (2 moves, probe `settled`; plan-time model: key equal to
  authored 3's, fingerprint different), and `compile` of that small manifest throws `.exhausted(band: 4, level: 80,
  rejections: ["duplicate": 1])` from `joinBands` (plan-time model: bands 4 and 1 share one key, no other repeat).

## D12 — Stored format, decoder and the digest

- The R03-G17-03 layout with Pendulum Timeglass names (spec Q8): entry fields `attempt`, `authored`, `band`,
  `contrast` ({move, reason}; required, P6), `idea` and `note` (absent when nil), `index`, `level` (canonical level
  JSON object as `StoredJSONValue`), `moveCount`, `moves` (rows ["p<k>", slot], custom unkeyed `Codable`), `palette`,
  `repairs`, `slot`, `solutionCount`, `target` (synthesized {"holds": [[…], …]}), `tier`, `variety`, `work` (the
  witness's `work`) and `world`. Decode order and refusals: spec D1 … D17 (P1 … P6 inside D3 … D11), the digest
  last. The decoder rebuilds a `TimeglassWitness` for `verify` with `changedEntries: moveCount`, `solutionCount`,
  `work`, `contrast`, `certificate: nil`, `contradictsFlag: false` (`verify` reads only the target and the moves).
  Cost per entry: one level decode, one judgement of the target, one judgement of the contrast, one move list and one
  replay; no solve.
- `CurriculumText.catalogDigest` over the id "pendulum-timeglass" and per entry "<fingerprint> <moveCount> <target
  line>" (the stored level's fingerprint; `TimeglassSchedule.line` of the hidden schedule). The pin reads "RECORD"
  until `resource-write` writes the resource and two exit-0 host runs print the same value. The model digest
  1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b is a recorded expectation: the write path prints
  `PROBE curriculum-model-digest equal` or `differ` and every Swift line (`PROBE curriculum-line <index> <line>`); on
  `differ` the lead runs, in the model directory, `grep '^PROBE curriculum-line ' <log> | cut -d' ' -f4- | diff -
  <(tail -n +2 digest-lines.txt)`, traces the first differing draw and records it here; the catalog is not changed to
  match the model. The test carries only the digest, not the model's 100 lines.
- **Outcome (2026-12-25):** `resource-write` printed `equal` (every line equal), 100 entries and 65,804 bytes;
  `host-core` and `host-core-r2` (168 tests each) printed the same digest, which was pinned; `host-core-r3` passed with
  the pin, and `core-27`, `core-26` loaded the same resource. As installed, the decoder's D10 also refuses a contrast
  whose toggled schedule synchronizes (`PendulumTimeglassCurriculum.contrast(move:reason:target:level:)`), a case the
  digest-recomputed tamper "synced:10" reaches only through the reason text; the rows are read by
  `toggle(pendulum:slot:level:)` and compared with `differences(_:from:to:)`; the P5 bound is the curriculum's
  internal `maxRepairs` (8), a second declaration beside the compiler's public one.

## D13 — The whole-catalog proof and its cost

Per stored level (split per band, five cases): a fresh solve (`solved`, count 1, the stored moves and target), the
certificate re-checked to 1 (`verifyCertificate`), `TimeglassSolverFixtures.plainCount` = 1 (every schedule of
`plainAllSchedules`, at most 32,768, judged by `plainJudge`), `plainNearestDepth` = moveCount (`plainDepths` has no
limit; its doc comment advises "a few thousand" and `plainNearestDepth`'s "at most 4,096 schedules", which the band-5
levels exceed eightfold: at most 32,768 schedules × 15 toggles ≈ 491,520 dictionary probes per level, the model's
`certify.py` explores at most 27,824 states), and `PuzzleValidator.certify` (`.valid`, one solved state, shortest =
moves). Estimated about 10 s in Swift for all 100 (spec), measured per band in §Tuning; a band case nearing 30 s is
split by slot ranges, never trimmed. Outcome: `plainOraclesAndCertifyAgree(band:)` took 27.456 s for its five
parallel cases and `bandIsUniqueAndProven(band:)` passed after 5.912 s (`host-core-r3`, times from the run's start);
no case was split (§Tuning).

## D14 — Every rejection reason by stage

The spec's "Which reasons a test reaches" (lessons R03-G18-03 analyze F1 … F3) stage by stage. Seeds are the probe
test's `derive(0x1903 ^ b, index: k)` (b the band index) or the catalog's level index and attempt (plan-time model,
`plan_stages.py`).

| Stage | Reason | Reached by (named fixture or seed) | Or unreachable because |
|---|---|---|---|
| draft | `blocked` | probe b 4, k 11; catalog index 85, attempt 6; the exhausted shape | — |
| draft | `blocked` (before the offset draw) | — (guard; asserted for every A 1 … 4 and overlap 0 … 2 and on every seeded draft, tasks T-020) | the right end pivot + A rises by 2A(k) + 1 − overlap ≥ 1 per pendulum (A ≥ 1, overlap ≤ 2), so every earlier start (pivot + offset ≤ pivot + A) lies left of pivot(k) + A(k): offset +A is always free (analyze: no exception over A 1 … 4, overlap 0 … 2, margin 0 … 4, 1 … 4 pendulums; `compiler.py` draws the same list) |
| draft | `invalidLevel` (malformed shape) | — | a shape the manifest check refuses (an empty pattern or loop list, an amplitude below 1: before any draw; an empty pattern, a loop below 1 or a negative tick: after the first three draws); no checked manifest reaches it; reconcile 2026-12-25: no test asserts it |
| draft | `clash` | counterexample 2: catalog index 22, attempt 0 (first draft of b 1); probe b 1, k 0 | — |
| probe | `invalidLevel` | a hand recipe of width 25 (`probe` directly) | D4: every rule holds for a draft (with D4's two shape bounds); `startSolved` is `ambiguous`; the solve cannot throw |
| probe | `uncertified` | — | at most 15 hold bits per (pattern, loop) of `standardShapes`: 32,768 schedules, entries ≤ 32,768 < 65,536 (asserted per pair) |
| probe | `targetFails`, `unsolvable` | — | the hidden schedule synchronizes on every probe level (no contact 0 … T, marks at T, h kept in the window) |
| probe | `undecided` | — | at most 2^16 − 1 = 65,535 visited nodes < 4,000,000 |
| repair | `ambiguous` | counterexample 1 (`cx-slot` recipe); `cx-still` as a recipe (synchronizing probe start); probe b 0, k 0; catalog index 7, attempt 0 | — |
| walk | `walk` | — | free · loop ≥ 2 toggles per step, at most one excluded |
| start | `invalidLevel` | catalog index 31, attempt 1 (walk p1 s2, p1 s1, p1 s2, p1 s1 back to the hidden schedule: `started` succeeds, the level at that start is refused `startSolved`); probe b 1, k 156 (`aWalkBackToASynchronizingScheduleIsAnInvalidLevel`) | `started`'s own `.synchronizing` branch: a settled probe always built its level |
| acceptance | `targetFails` (pre-check) | `accept(cxAfter, target: "-|-", …)` | for a draft: the final level differs from the probe level by start, id and budget only |
| acceptance | `invalidLevel` (thrown) | internal `accept(…, budget: 0)` | for a draft: budget in range, start the level's own |
| shared | `trivial` | — | a built level's start never synchronizes (`startSolved`) |
| shared | `unsolvable` | — | `accept`'s pre-check guarantees a synchronizing schedule |
| shared | `undecided` | internal `accept(fxSmall, target: fxSolution, moves: 1...12, slack: 4, budget: 1)` | at 4,000,000 as the probe's bound |
| shared | `uncertified` | — | as the probe's bound |
| shared | `ambiguous` | `accept(cxStill, target: "-|0", moves: 1...12, slack: 4)` (3 solutions) | for a draft: a settled probe has count 1 and the solution set does not depend on the start |
| shared | `targetFails` | — | a unique set that contains the synchronizing hidden schedule has it as the target |
| shared | `outOfBand` | counterexample 3 (catalog index 24, attempt 4); cx-flag unflagged and cx-tight at budget 40 against 3 … 5; probe b 1, k 76 | — |
| shared | `overBudget` | `accept(cxAfter, target: "1|0", moves: 1...12, slack: 39)` | for the standard shapes: at most 9 + 4 ≤ 40 |
| shared | `noContrast` | — | a unique target's every toggle leaves the synchronizing set, so `PuzzleContrast.first` finds the first |
| shared | `unverified` | cx-flag (`contradictsFlag`); cx-tight replayed at its budget 1 | — |
| idea gate | `untaught` | authored 7's three copies compiled in band index 2 | generated levels: each later idea needs a shape feature earlier bands lack |
| duplicate | `duplicate` | the copies in band index 3; catalog index 3, attempt 0; the cross-band copy (D11) through `joinBands` | — |

Every "unreachable" row is asserted absent over the probe test's drafts and the catalog; the bound rows are asserted
per (pattern, loop) of `standardShapes` (2^(free · loop) ≤ 32,768).

## D15 — Counting draws

The five first-draft fixtures pin draws as `next()` counts. `SeededRandom` is `Equatable` and each `int` over a span
of at most 12 consumes one `next()` unless the value falls in the top `UInt64.max % span` values (probability below
2^−60 per draw; 100,426 of 100,426 calls of the 5,000 probe attempts took one, `clarify_draws.py`), so the compiler
tests compare the generator after `draft` (and after `candidate`) with a fresh `SeededRandom(seed: attemptSeed)`
advanced by 11, 16, 16, 21, 30 (draft) and 13, 16, 16, 21, 40 (attempt) `next()` calls (`advanced(seed:draws:)`). No
counter is added to the production code. A mismatch is traced to the first differing draw (clarify), not re-pinned.
A full draft takes 3 + 4 · pendulums + 1 + (free + loop · locked) + 2 draws (a `clash` 2 fewer); an attempt that
reaches the walk adds 1 + the walk length.

## D16 — The probe test's two modes

Attempt k of band b from `SeededRandom(seed: SeedDerivation.derive(0x1903 ^ UInt64(b), index: UInt64(k)))` (the
spec's grounding seeds), empty seen set. Default (CI): stop at 20 accepted or 1,000 attempts; model 56, 128, 539, 213
and 546 attempts (1,482 drafts). `VC_PROBE_FULL=1`: exactly 1,000 attempts per band; model accepted 404, 135, 43,
106, 32. Per band it prints, as the band finishes, `PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n>
…] moves=[<n>:<count> …] median=… repairs=[<n>:<count> …] repairsMax=… repairKinds=[first:<n> last:<n> lock:<n>]
probeStartSynced=… workMedian=… workMax=… certificateMax=… drafts=… positionsChecked=… judgeChecked=…
firstToggleChecked=… goalChecked=… walkChecked=… keyImages=… keySeconds=… seconds=…` and the model's figure beside
it; it asserts only that every band accepts and that `draftPositions`, `draftJudge`, `firstToggle` and `goal` agree
with their oracles, and that no unreachable reason of D14 occurs.

## D17 — CI

As spec clarify (CI) and plan.md "CI group c": group c (local mirror 314.1 s at R03-G17-03 and 357.4 s at R03-G18-03
with Wavefront Weaver's curriculum suites, `ci-mirror-c`; estimate about 384 s with these), budget 60
s per new suite, 30 s per case, the mirror at most 459 s, else the move to group d with a dated `ci.yml` comment and
`ci-mirror-d`, `ci-mirror-c-r2`. The CI probe test stops each band at 20 accepted (about 8 s Swift); the 1,000-attempt
grounding runs only under `VC_PROBE_FULL=1` (the `probe-full` check; `probe` is the CI mode), never in CI.

## Band table and probe numbers (spec, model)

| Band | Name | Patterns | Loops | A | Overlap | Margin | T | Before | After | Walk | Moves | Slack | Most L |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-swing | f | 2, 3 | 1–2 | 0 | 0–2 | 3–10 | 0 | 0 | 1–2 | 1–2 | 4 | 0 |
| 2 | held-neighbour | fl, lf | 3, 4 | 1–2 | 1–2 | 0–1 | 4–12 | 0 | 0 | 2–4 | 2–4 | 4 | 1 |
| 3 | two-hands | ff | 3, 4 | 1–2 | 1–2 | 0–1 | 4–10 | 0–1 | 0–1 | 3–5 | 3–5 | 3 | 0 |
| 4 | three-shadows | fff, ffl, flf, lff | 3, 4 | 2–3 | 1–2 | 0–1 | 4–10 | 0–1 | 0–1 | 4–7 | 4–7 | 3 | 2 |
| 5 | full-timeglass | fff, fffl, fflf, flff, lfff | 4, 5 | 2–3 | 1–2 | 0–1 | 5–9 | 0–1 | 0–1 | 6–9 | 6–9 | 2 | 2 |

Allowed ideas, cumulative: `hold`, `release` | + `lock`, `dodge` | + `duet`, `window` | + `trio`, `reach` | +
`quartet`, `cycle`. Band 1's overlap is 0 … 0 (one pendulum: never drawn); attempts 2,000 each.

Clarify-time probe (model; 1,000 attempts per band from `SeededRandom(derive(0x1903 ^ band, k))`, no seen set):

| Band | Accepted | Rejections | Moves (count) | Repair rounds | Work max | Cert. max | Attempts to 20 |
|---|---|---|---|---|---|---|---|
| 1 | 404 | ambiguous 596 | 1: 201, 2: 203 | 0: 404 | 15 | 8 | 56 |
| 2 | 135 | ambiguous 469, clash 360, outOfBand 25, invalidLevel 11 | 2: 90, 3: 41, 4: 4 | 0: 135 | 31 | 16 | 128 |
| 3 | 43 | ambiguous 604, clash 329, outOfBand 24 | 3: 29, 4: 9, 5: 5 | 0: 25, 1: 17, 2: 1 | 271 | 136 | 539 |
| 4 | 106 | outOfBand 375, clash 246, ambiguous 241, invalidLevel 32 | 4: 65, 5: 32, 6: 6, 7: 3 | 0: 59, 1: 40, 2: 7 | 271 | 136 | 213 |
| 5 | 32 | ambiguous 420, clash 345, outOfBand 165, blocked 35, invalidLevel 3 | 6: 23, 7: 8, 9: 1 | 0: 9, 1: 19, 2: 4 | 435 | 218 | 546 |

Synchronizing probe starts per 1,000 (plan-time model): 194, 136, 100, 22, 42.

Full model compilation (`catalog.py`): 47, 120, 427, 171 and 354 attempts per band; rejections ambiguous 542, clash
345, outOfBand 123, invalidLevel 9, blocked 9, duplicate 1; 100 distinct keys and fingerprints; generated medians 1,
2, 3, 4 and 6; at most 2 repair rounds; solver work at most 15, 31, 181, 151 and 807 and certificates at most 8, 16,
91, 76 and 404 per band; `validate.py` and `certify.py` 100 of 100. Slot 2 accepted at attempts 0, 4, 7, 7 and 0.
Model digest 1a6bfd92… (recorded expectation, D12).

First drafts (clarify; hard expectations of the compiler tests): attempt 0 of position 2 per band, from
`SeededRandom(derive(derive(S, 20 · band + 2), 0))`: band 1 level seed cfb47b34f494ec1b, width 6, loop 2, (2,2,−2,+1,0),
window 10 … 10, hidden "0|0", 11 draft draws, accepted with 1 move and 0 repairs, 13 attempt draws; band 2 clash (16,
16); band 3 ambiguous (16, 16); band 4 clash (21, 21); band 5 accepted with 9 moves and 0 repairs (30, 40); the full
rows are in spec "Model predictions".

## Tuning

Filled 2026-12-25 from the installed code (run-checks `probe`, `probe-full`, `resource-write`, `host-core`,
`host-core-r2`, `host-core-r3`). Every printed field of every band equals the model's in both probe modes (12 fields
compared per band line, 0 differences), so no attempt limit or shape changed and `probe-r2` was not needed.

| Band | CI attempts / accepted | CI rejections | Full (1,000) accepted | Full rejections | CI s |
|---|---|---|---|---|---|
| 0 first-swing | 56 / 20 | ambiguous 36 | 404 | ambiguous 596 | 0.02 |
| 1 held-neighbour | 128 / 20 | ambiguous 57, clash 48, outOfBand 3 | 135 | amb 469, clash 360, invalidLevel 11, oob 25 | 0.05 |
| 2 two-hands | 539 / 20 | ambiguous 328, clash 175, outOfBand 16 | 43 | amb 604, clash 329, oob 24 | 0.61 |
| 3 three-shadows | 213 / 20 | amb 50, clash 46, invalidLevel 9, oob 88 | 106 | amb 241, clash 246, inv 32, oob 375 | 0.69 |
| 4 full-timeglass | 546 / 20 | amb 222, blocked 21, clash 188, inv 1, oob 94 | 32 | amb 420, blocked 35, clash 345, inv 3, oob 165 | 10.00 |

CI-mode moves and medians per band: [1:8 2:12] 2; [2:11 3:8 4:1] 2; [3:15 4:4 5:1] 3; [4:13 5:4 6:2 7:1] 4;
[6:15 7:5] 6. Repairs: bands 0 and 1 none; band 2 eight levels one round (kinds first 1, last 9); band 3 six levels
(max 2 rounds; first 9, last 16, lock 101); band 4 fifteen levels (max 2; first 7, last 23, lock 124). Synchronizing
probe starts 12, 15, 54, 6, 17; work median/maximum 7/15, 15/31, 36/85, 43/271, 125/249; largest certificate 8, 16,
43, 136, 125. The CI-mode run took 29.846 s of tests; the full grounding 54.357 s.

The full compile (`resource-write`, 7.245 s of tests): band seconds 0.01, 0.03, 0.37, 0.34, 6.46 (7.21 in all); band
attempts 47, 120, 427, 171, 354 with rejections equal to the model's; 100 entries, 65,804 bytes; rejection totals
ambiguous 542, blocked 9, clash 345, duplicate 1, invalidLevel 9, outOfBand 123; slot-2 attempts [0 4 7 7 0]; pt-003's
line start and pt-100's line end equal the model's. The Swift digest
1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b equals the model's (`equal`); `host-core` and
`host-core-r2` printed it (168 tests each), and after the pin `host-core-r3` passed (168 tests, 39.607 s).

Host suite times in `host-core-r3`: `PendulumTimeglassCompilerTests` 6.268 s, `PendulumTimeglassCurriculumTests`
27.471 s, `PendulumTimeglassProbeTests` 39.607 s (the five-band `probe(band:)`; its largest band case, band 4, is
10.00 s alone, under 30 s). Largest other cases: `plainOraclesAndCertifyAgree(band:)` 27.456 s over five bands and
`bandEqualsFreshCompile(band:)` 16.237 s. The first stored entry with a locked pendulum and a move row is pt-021
(authored 3, locked p1), not pt-023 as the spec and task M8 first said; the test finds it from the resource and
prints `PROBE curriculum-p1-entry pt-021`.

Stored catalog against the probe (`resource-write` beside `probe-full`, both equal to the model): the full compile's
1,029 rejections over 1,119 attempts (ambiguous 542, clash 345, outOfBand 123, blocked 9, invalidLevel 9, duplicate 1;
per band 29, 102, 409, 153, 336) come from the same reasons as the grounding's 4,280 over 5,000
(ambiguous 2,330, clash 1,280, outOfBand 589, invalidLevel 46, blocked 35). `duplicate` arises only in the catalog
(band index 0: the probe's seen set is empty), and `blocked` only in band index 4 in both. The probe asserts that none
of its `invalidLevel`s is the probe stage's; the start stage reaches it by a walk back to the hidden schedule.

The reasons that cannot fire, each with the test that asserts its argument:

- probe `invalidLevel` (D4): reached only by a hand recipe of width 25
  (`PendulumTimeglassCompilerTests.theProbeAndRepairReachTheirReasons`); absent from every probe draft
  (`PendulumTimeglassProbeTests.probe(band:)`, `unreachableProbe`);
- probe `uncertified` and `undecided`, shared `uncertified` and `undecided` at 4,000,000: 2^(free · loop) ≤ 32,768
  schedules, 2^(bits + 1) − 1 nodes below the work budget and 2^bits below `certificateLimit` per (pattern, loop) of
  `standardShapes` (`theStandardShapesStayWithinTheSearchBounds`), and absent in `probe(band:)`;
- probe `targetFails` and `unsolvable`, shared `unsolvable`, `targetFails` and `noContrast`: on every small-catalog
  entry the target synchronizes inside the window, on its probe level too, the witness is unique and the contrast is
  the target's first listed toggle with its judgement (`theUnreachableReasonsAreGuardedByTheirArguments`); on all 100
  stored entries the same through `bandIsUniqueAndProven(band:)`;
- `walk`: a 40-step walk on authored 1's level, 20 seeds, never returns nil
  (`theUnreachableReasonsAreGuardedByTheirArguments`), and absent in `probe(band:)`;
- the draft's `blocked` before the offset draw: offset +A always listed for A 1 … 4 and overlap 0 … 2 and on every
  seeded draft (`theOffsetListAlwaysHoldsPlusA`);
- shared `trivial`: a level at a synchronizing start throws `startSolved` (the cx-slot recipe at its hidden schedule,
  `theUnreachableReasonsAreGuardedByTheirArguments`);
- `overBudget`: moves upper bound + slack ≤ 40 per standard shape (`theStandardShapesStayWithinTheSearchBounds`);
- over the first 40 candidate attempts of each standard band, no reason outside the named list and none of
  `uncertified`, `targetFails`, `unsolvable`, `undecided`, `walk`, `trivial`, `overBudget`, `noContrast`, `untaught`
  (`theUnreachableReasonsAreGuardedByTheirArguments`); `untaught` is reached only by authored 7's copies.

Whole-catalog proof per band (`bandIsUniqueAndProven(band:)`, `plainOraclesAndCertifyAgree(band:)`; every stored
level re-solved, its certificate re-checked to 1, the plain count 1, the plain depth equal to the move count and
`certify` valid):

| Band | Levels | Largest free · loop | Schedules judged by `plainCount` | Moves max | Work max | Certificate max / sum |
|---|---|---|---|---|---|---|
| 0 first-swing | 20 | 3 | 116 | 2 | 15 | 8 / 116 |
| 1 held-neighbour | 20 | 4 | 224 | 4 | 31 | 16 / 224 |
| 2 two-hands | 20 | 8 | 3,008 | 5 | 181 | 91 / 614 |
| 3 three-shadows | 20 | 9 | 3,024 | 6 | 151 | 76 / 500 |
| 4 full-timeglass | 20 | 15 | 196,864 | 9 | 807 | 404 / 1,636 |

Work and certificate maxima equal the model's (15, 31, 181, 151, 807; 8, 16, 91, 76, 404). The five band cases of
`plainOraclesAndCertifyAgree` take 27.456 s together on the host, so no case, band index 4's 196,864 schedules
included, exceeds the 30 s case bound; on the simulators the curriculum suite takes 34.393 s (iOS 27.2) and 36.034 s
(iOS 26.5).

Converge round 1 outcomes (2026-12-25). D14: the draft's `invalidLevel` guards are asserted by
`theDraftRefusesAMalformedShape` (T-R03G1903-041): patterns `[]`, loops `[]` or amplitudes `0...2` refuse before any
draw; pattern `[[]]`, loop `[0]` or ticks `-2...-1` refuse after exactly 3 draws (pattern, loop, T). `draftPositions`
returning nil is unreachable from the draft: a `ShuttleStep` exists for all 40 kept (amplitude 1 … 4, offset,
direction) triples; only the outward pairs the draft excludes give nil. D12: D10's synced guard
(`PendulumTimeglassCurriculum.contrast`) is reached directly by `aSynchronizingContrastIsRefused` (T-R03G1903-042):
on cx-still the targets `-|0` and `0|0` have first listed toggle p0 s0 leading to a synchronizing schedule
(`synced:3`); with that judgement's own text as the reason every later guard passes and the synced guard refuses. The
stored tamper set stays at 36.

### CI read (2026-12-25)

- `ci` run 51886007532 on `90691537f` (a descendant of this gate's last package commit): `completed`, `success`,
  every job green. It followed the cache-rebuilding lift push, as expected. Round-three half c, the group of this
  gate's game, ran 2,017 tests in 135 suites in 1,246.961 s of tests after a 466.09 s build (step 1,726 s), within the
  job's limit. Earlier runs on 0cd2857a6, 666ecfc0c, 7edb7b952, 73db5de29 and 28f6735c4 were cancelled by later pushes
  (concurrency), not by failures. Run 51882630571 (413789c6a) failed in `checks` only (the R03-G20-02 T-002 tick lacked
  the validator's annotation form), fixed by `daa016be3` before 90691537f.
