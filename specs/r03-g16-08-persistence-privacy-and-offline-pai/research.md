# Research: R03-G16-08 — Color Vaults persistence

VC stands for `Packages/VisualCore/Sources`, R3 for `Packages/ExperiencesRound03`. Code facts were read on 2026-12-26.
"Model" is the stand-alone Python script `model/run_all.py`; its 131 PROBE lines are predictions, not evidence.

## D1 — One save family, one more game

**Decision.** `ColorVaultsSave` is `PuzzleSave<ColorVaultsGame>` and the core is a `PuzzleExperienceCore`. The game
writes only its play object, its restore check, its outcome parser and its constants.
**Why.** Save form, decode order, migration, session, digest and watching exist and are pinned by eight games.
**Rejected.** An own save type (a duplicate by the spec); a new VisualCore type for hue shifts (one caller).

## D2 — The optional last tick (lift L1)

**Decision.** `PlayRestoreCheck.tickIsPossible`, `PuzzleSaveParts.tickValue` and `PuzzleSaveParts.tick`.
**Why.** Polar Waveglass holds the rule and both JSON directions privately; Color Vaults needs all three.
**Rejected.** An optional overload of `countersInRange` (that function also checks the budget, and an overload on `Int?`
makes calls with a literal `nil` or an `Int` hard to read); one combined "optional integer" reader (the name would hide
that `null` has a meaning here).

## D3 — Guide records as controls (lift L2)

**Decision.** `guide.card` and `guide.step` in the shared session, declared only when `recordsGuide` is true.
**Why controls.** The presenter may change the game only through actions; a refusal while watching, the input check and
the digest then come free. A direct setter would bypass the engine.
**Why a protocol requirement with a default.** The eight games need no edit, and the shared `controls` reads the game's
own value.
**Rejected.** A third argument of `tailControls` (its callers pass `hints:` by hand, and the order of the tail is pinned
in nine games); recording inside `level.open` (a card would count as seen before it was shown); sending the card's level
as a value (the open level already names it, and a wrong value would need another refusal).

**No-op requests are accepted.** A presenter may send the record twice, for example after a restore. A refusal would be
announced to the player for something that is not a mistake.

## D4 — The moves rule

**Decision.** `RingTurns.holds` over the turnable gates, all of size 12.
**Proof plan.** The Swift test walks all settings and move counts of cv-003 (84 pairs), cv-041 (1,872) and cv-081
(25,920) breadth first and compares. Model: the same on all 100 levels, 616,500 pairs, 0 differences. On those three
levels 27, 540 and 5,623 pairs are reachable.
**Note.** All rings are even, so an odd excess never fits. This is stricter than Polar Waveglass, which has odd rings.

## D5 — The outcome parser

**Decision.** An exact parser with order checks (contract). **Finding.** Parsing the integers and comparing the text
again would accept `2-1`, `4,1` and three empty lists, because they reproduce themselves. The parser therefore checks
order and that something is wrong. Model: the outcome text of every one of the 40,800 boards parses.
**Rejected.** Checking rooms against the level in the parser: the outcome comparison already refuses a room that the
judgement does not name, with the more telling reason.

## D6 — Save size

**Decision.** The shared limit of 65,536 bytes stays. **Figures (model).** Largest honest save 57,042 bytes (margin
8,494); an upper bound in which every turn has the longest text 59,234 (margin 6,302); all witnesses 43,331.
**How the honest figure is found.** Each of the 100 levels has exactly one solving setting. A small search over all
splits of the budget into turns up and down per gate gives the longest JSON text that still solves. The rest of the save
takes all cards, tutorial step 4, the longest play object over all boards and last tick `Int.max`.
**Test.** The test builds the kept list from a simple rule, checks that every solution replays, prints the byte count
and asserts the limit. It also asserts the computed upper bound, so a later change of the catalog cannot pass unseen.
The simple rule (each witness preceded by pairs −1, +1 on the highest gate) gives 54,446 bytes of kept list against the
exact 54,846. The upper bound covers the difference.
**If it grows.** A budget sum above about 1,190 turns at the present 53 bytes per turn (overhead included) would reach
the limit. The catalog is fixed until release. A larger one needs a shorter action form, which is a schema change.

## D7 — A bad kept solution, by layer

**Decision.** Three tests: strict decode refuses; the core drops 1; the engine refuses the snapshot. **How the engine
case is made without another catalog.** `PuzzleSession.init(catalog:…)` (`VC/VisualCoreExperience/PuzzleSession.swift`)
is public and does not check. A test core with cv-002's witness filed under cv-001 writes a payload and a digest; an
`ExperienceSnapshot` of both goes through `ExperienceEngine.restore`. Model: the two digests differ.

## D8 — Failed checks and the trace

**Decision.** `commitEntersHistory` false. **Regression test.** cv-001: four turns up, a failed check, undo, commit.
The solve keeps 3 turns. Model: with the value set to true nothing is kept.

## D9 — Stills

**Decision.** Two pairs on iOS 27.2 at 390 × 844, authored first view, tier 0, beat 0, marks off, factor 1, no
selection: cv-081 after 3 turns before and after a restore; cv-041's last watched step against its solved vault.
Rendered through `ColorVaultsLitDrawing`; no shader and no drawing code changes.
**Rejected.** More levels: the drawing reads only the setting, which the digests already compare.

## D10 — Evidence route

**Decision.** Host first; the simulator from a `git archive` export, because the simulator's tests stall when they open
files under the Documents folder. The reference regression runs in two chunks from a fresh clone. The CI state is read
and stated, never waited for (owner, 2026-12-26).

## D11 — What the nine games must prove

**Decision.** Three cheap facts instead of nine full suites: no edit in their folders apart from Polar's two sources; no
`recordsGuide` in their cores; their save, core and privacy suites pass (pinned control lists, bytes and digests; 0
forbidden references).
**Rejected.** All suites of all nine games: drawing and rule kernels do not read the changed files.

## Rulings of the lead (2026-12-26)

All ten points are ruled as recommended.

| # | Question | Ruling |
|---|---|---|
| R1 | Is a guide record with nothing to record accepted or refused? | Accepted and unchanged, as FR-006 says "changes nothing". |
| R2 | `recordsGuide` as a protocol requirement, or an argument of `tailControls`? | Requirement with a default; the nine games need no edit. |
| R3 | Where do the two controls stand? | After the tail, so every existing list stays a prefix of an opted-in one. |
| R4 | R03-G16-10 must repair Harmonic Helix too, but it has no `PuzzleSession`. | Write now into R03-G16-10's input that eight games opt in with one line and Harmonic Helix adopts the two cases by hand or moves to the shared session. |
| R5 | Which size does the test assert? | The limit for the built save and for the computed upper bound; print both. |
| R6 | Are self-reproducing but unordered outcome texts `invalidPlay`? | Yes, as "judgement text not canonical" in the edge cases. |
| R7 | A fresh clone for the reference regression, or the earlier one? | Fresh; two `git diff --no-index` rows prove that the shared sources are equal. |
| R8 | May the model's digests become pins? | No. They are predictions. A pin needs two agreeing host runs; a difference from the model stops the gate until explained. |
| R9 | States 1 and 2 have the same state digest. Is that a problem for "14 of 14"? | No. The test compares each state with its own restore and states 13 different digests. |
| R10 | Should the cv-041 moves walk stay in the Swift test? | Yes, with cv-003 and cv-081: together 27,876 pairs, a fraction of a second expected. |
