# Feature Specification: R03-G14-03 — Surface Sonata: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g14-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G14-03 (migration ledger, game feature of experience R03-G14) · FR-R03G1403-###,
SC-R03G1403-###, T-R03G1403-###

**Input**: the archived R03-G14-03 `/speckit-specify` prompt (round3.md line 15177) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision." Product intent:
"Tune vibrating heightfield patches to balance rolling beads."

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `SurfaceSonataCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, XcodeGen scheme or store listing. The experience R03-G14 is premium; entitlement comes
  from the shared purchase controller, and nothing in this feature touches it. No advertising of any kind.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05, R03-G11-03, R03-G12-03 and R03-G13-03 wait for a hosted CI
  run; nothing here depends on any of them.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G14-01 (pass 2026-12-24): `SurfaceSonataLevel` (version 1; id a slug of 1 … 32 characters; 1 … 4 oscillator
    patches, each with an amplitude 1 … 4, a start frequency 1 … 4 and a start phase 0 … 11; sorted pinned patches,
    1 … 3 of them turnable; 1 … 4 beads on distinct samples 0 … 23 of the 24-sample membrane ring, each with a cradle
    window of start 0 … 23 and length 1 … 6; budget 1 … 60; a start that solves is refused (`startSolved`); the
    `certifiedImpossible` flag; reason codes "r3-g14.<code>"; canonical stored form and fingerprint), `SonataSetting`
    (`frequencies`, `phases`, `line`), `SurfaceSonataMembrane` (the height at sample x is Σ amplitude ·
    C[(frequency · x + 2 · phase) mod 24] on the pinned cosine table through the shared `CyclicProfile.harmonicSum`;
    each bead rolls by strict steepest descent through the shared `CyclicProfile.descent`, and a bead whose two
    neighbours are equally lower teeters; solved when every bead rests inside its cradle, no two share a rest and none
    teeters; `physicalJudge`, `judge`, `variables`, `setting(_:values:)`, `firstViolation`, `violates`, `dialID`),
    `SurfaceSonataPlay` (turn, undo, redo, restart, commit) and `SurfaceSonataPuzzle` (the shared puzzle contract with
    `DialTurn` moves; control 2k is patch k's frequency dial, which stops at 1 and 4, and 2k + 1 its phase dial, which
    wraps).
  - R03-G14-02 (pass 2026-12-25): `SurfaceSonataSolver.solve(_:start:budget:)` (the shared `CheapestDialSearch` over a
    frequency line of 4 and a phase ring of 12 per turnable patch; result `solved`, `trivial`,
    `unsolvable(work:certificate:)` or `undecided(work:)`; `SonataWitness` with `target`, `moves`, `changedEntries`,
    `solutionCount`, `work`, a contrast `SonataContrast?`, a certificate `ProductRefutation?` of at most 131,072
    entries and `contradictsFlag`; `defaultBudget` 4,000,000; work 53, 2,549 or 122,357 nodes for 1, 2 or 3 turnable
    patches), `SurfaceSonataPuzzle.isBoard` and `SurfaceSonataReplay` (`digest`, `actions(for:in:)`, `verify`,
    `verifyCertificate`, `pipelineParts`).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner.planCurriculum`);
  R02-F23 (`PuzzleValidator`, `PuzzleRules`); `CurriculumAcceptance` with `CurriculumSolveSummary`;
  `CurriculumBandAssembly` (with `joinBands`), `CurriculumBandFiller`, `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` (with `decodeCatalog`), `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas` (`isTaught`); `CanonicalJSON` (with
  `leastFingerprint`); `SeededRandom` and `SeedDerivation`; VisualCoreMath (`StableHash`, `CyclicProfile` with
  `descent` and `harmonicSum`, `RingTurns`).
- **Reuse (owner ruling 2026-12-03).** One game-free step this compiler needs exists nowhere in the shared packages:
  the rest of a strict steepest descent from every index of a cyclic profile (nil where it teeters). The aimed repair
  (clarification 2) compares two settings' rest maps, and every later "rolling bead on a ring" game would copy it; it
  is lifted beside `CyclicProfile.descent` as `CyclicProfile.rests` (clarify Q1). The bead placement, the repair rule
  and the geometry key are game rules and stay in `SurfaceSonataCore`.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (iridescent standing-wave membranes under a dark ceiling, analytic
  oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G14-04 (scene
  compiler) and R03-G14-05 (lighting and post-processing), which render levels of this curriculum; no mock-up or
  screenshot is claimed here.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 9c485ca26 and on
the independent exact model of the committed R03-G14-01 rules and R03-G14-02 solver (the model that produced every
expectation of the R03-G14-02 solver tests, 109 of 109 pins). Rule facts used below:

- **Uniqueness is rare by chance.** A level drawn from a hidden target with random beads and length-1 cradles at the
  target's rests had exactly one solving setting in 8 of 58 one-patch drafts and in 0 of 38 two-turnable drafts: many
  settings leave every bead in the same basin. A uniqueness repair is therefore required, not a safety net.
- **Chosen beads make targets unique.** With at most 4 beads chosen among the starts whose target rest is settled and
  distinct, 30 of 30 one-turnable targets, 20 of 60 two-turnable targets and 2 of 8 three-turnable targets became
  unique; the rest are *hidden*: another setting has the same rest at every one of the 24 starts, so no bead or
  cradle can tell it from the target (counterexample 3).
- **Equal turnable amplitudes are twins.** Two turnable patches of equal amplitude can swap their frequency and phase
  without changing a single height, so a target with different (frequency, phase) pairs on them always has a second
  solution (counterexample 1). Drawing the turnable amplitudes distinct removes this.
- **Exact symmetries.** Two maps preserve the solution set and every move distance: the reflection x → −x (each phase
  p → −p mod 12, each bead b → −b, each cradle window [s, s + L − 1] → [−s − L + 1, −s]; descent picks the lower
  neighbour and teeters on a tie, so it mirrors) and any reordering of the patches (with their dials). Rotating the
  ring by s needs the phase shift f · s / 2 for each frequency f, which changes with every frequency turn, so it
  preserves the solutions but not the move count and is not a symmetry.

The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only feature;
they belong to R03-G14-04 and later. D3 resource caps do not arise beyond the resource size below. The source's
"adaptive swept-segment collision" is the committed descent and collision judgement of R03-G14-01 and adds no rule.

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `SurfaceSonataCore`
    (`SurfaceSonataCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it through the shared `decodeCatalog`, checks the schema and the digest, and refuses a mismatch with
    `r3-g14.curriculum`. A host test recompiles from the manifest, one band per test case, and requires byte equality
    with the resource.
  - **Rejected:** compiling at launch (up to 122,357 solver nodes per three-patch candidate, several candidates per
    level, on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, in this order, within the "Band shapes" table:
  1. **Shape:** the patch count P and the bead count are drawn from the band; the band fixes the turnable count m.
     Patches 0 ..< m are turnable and patches m ..< P pinned.
  2. **Amplitudes:** the m turnable amplitudes are drawn distinct from 1 … 4 (else `twin`); a pinned amplitude is
     drawn from 1 … 4.
  3. **Target:** one frequency 1 … 4 and one phase 0 … 11 per patch; a pinned patch's start is its target.
  4. **Beads (constructive):** each bead start is drawn from the samples whose descent at the target settles (no
     teeter) at a rest no earlier bead uses; too few such samples: `crowded`. Beads are stored in start order.
  5. **Cradles:** each bead gets a drawn length from the band and a window drawn so the target rest lies inside.
  6. **Aimed repair** (the shared `CurriculumRepair.repaired`, at most 8 rounds): while the solver counts more than
     one solution, the competitor is the first certificate solution other than the target
     (`CurriculumDraw.competitor`). The first bead (in start order) whose cradle is longer than 1 and whose rest under
     the competitor differs from its target rest (or teeters) gets the length-1 cradle at its target rest. Otherwise,
     while the band allows another bead, a bead is added at the first sample, scanning from a drawn offset, that is not
     a bead, settles at the target at an unused rest, and rests elsewhere (or teeters) under the competitor; its cradle
     is the length-1 window at its target rest. Neither possible: `ambiguous`; no certificate: `uncertified`.
  7. **Start:** a move count n is drawn from the band; the shared `CurriculumDraw.start` (64 tries) draws, per
     turnable patch, a frequency index shift in −h … h (h = 0 in band 1, else 3; index taken modulo 4) and a phase
     shift in −6 … 6; the distance is the sum of the frequency line distances and the phase ring distances; a draw
     equal to the target or one that solves is skipped; none at distance n: `noCandidate`.
  8. **Solve and accept:** the level is built (a refusal is `invalidLevel`), the solver runs from the start with its
     `defaultBudget`, and acceptance follows clarification 4.
  - **Rejected:** random beads without repair (0 of 38 two-turnable drafts unique); a free bead draw that is rejected
    on a teeter or a shared rest (it wasted 3,521 of 4,950 band-4 attempts in the probe); an exhaustive search for the
    smallest separating bead set (correct, but O(24⁴) rest comparisons per draft over the whole space; the aimed
    repair reaches the same levels through the solver the compiler runs anyway).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (amplitudes, the hidden target, pinned patches, beads, cradles, start, slack)
    with an idea tag and a note of at most 80 characters. Authored levels pass every check; a failing one refuses the
    whole compilation. Their concrete recipes are in the clarify session below.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How does the compiler call the shared acceptance? → A: Through `CurriculumAcceptance.accept` with the witness of
  `solved` (kind `solved`), else the kind of the result and no witness (`trivial`, `unsolvable`, `undecided`).
  - The summary is `CurriculumSolveSummary(kind: .solved, certified: witness.certificate != nil, unique:
    witness.solutionCount == 1, targetMatches: witness.target == hidden target, moveCount: witness.moves.count,
    hasContrast: witness.contrast != nil)`; `largestBudget` 60; `replays` is `SurfaceSonataReplay.verify` on the level
    rebudgeted to moves + slack. A move count other than the drawn n is rejected (`turnsMismatch`).
  - The idea gate (`untaught`, through `CurriculumIdeas.isTaught`) and the duplicate check (`duplicate`) run after
    acceptance.
  - **Rejected:** a second verdict beside the shared one; accepting a `trivial` witness.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `ss-001` … `ss-100` (`CurriculumText.levelID(prefix: "ss", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <target line>`, the target's `SonataSetting.line`.
  - The geometry key is the least, over the reflection (2 images), of the canonical form of the patches as (pinned,
    amplitude, target frequency, target phase) sorted, and the beads as (start, cradle start, cradle length) sorted.
    Measured from the target, so two starts of one level share the key.
  - **Rejected:** a fingerprint-only key (counterexample 2: a reflected copy with its patches swapped has another
    fingerprint); a key over ring rotations (not exact for the move count).
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: How does the archived 100-level manifest map onto the bands? → A: The archive's 100 rows (round3.md lines
  15768 … 15867) carry a tier 1 … 10 equal to their world (10 rows each); world w is the first or second half of band
  ⌈w / 2⌉, so each catalog entry records its world (index / 10 + 1 for the 0-based index) and its tier, equal to the
  world.
  - The archived per-level seeds and "harmonic field config" indices name nothing in the committed rules; they are
    provenance only.
  - The manifest seed is the first-row seed `ee33507247b6` read as the UInt64 0x0000ee33507247b6; level and attempt
    seeds come from it through the shared `CurriculumBandFiller` (`SeedDerivation`); nothing else draws randomness.
  - **Rejected:** one generator seed per archived row (it would tie the catalog to 100 unrelated strings).
- Q: What is lifted into VisualCore? → A: One game-free step, `CyclicProfile.rests` (clarify Q1).
  - The rest map of a cyclic profile: for each index of a ring of values, the index where a strict steepest descent
    from it comes to rest, or nil where it teeters, equal index by index to the committed `CyclicProfile.descent`.
  - It comes with `///` docs, an API baseline update and tests; no existing game changes.
  - **Rejected:** a game-only rest map (the next rolling-bead games would copy it); a generic compiler (each game's
    recipe, repair and witness differ).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Five questions, each answered with the recommended option under the owner's standing delegation. The facts were read
from the committed code at commit c799a5ce0: `CyclicProfile.descent(_:from:) -> CyclicDescent?` (nil for fewer than 3
values or a start outside the ring; `path`, `teeters`, `rest`); `CurriculumRepair.repaired` with
`CurriculumProbe.settled` and `.ambiguous(goal:solutions:)`; `CurriculumDraw.start(target:sizes:halfWidths:moves:...)`
and `competitor(goal:solutions:)`; `SurfaceSonataMembrane.heights`, `rolls`, `physicalJudge`, `dialID` ("f<k>" and
"p<k>") and `SonataSetting.line` ("f0=1,p0=8;f1=…"). The 10 authored recipes were found and checked on the exact
model of the committed rules (each unique, certified, with a contrast and a replaying witness).

- Q: What exactly is lifted into VisualCoreMath? → A: `CyclicProfile.rests(_ values: [Int]) -> [Int?]` in a new
  file `CyclicProfile+Rests.swift`: an empty array for fewer than 3 values, otherwise one entry per index, nil where
  `descent(values, from: index)` teeters and its `rest` elsewhere. Cost O(n²) at most (24² here); one array.
  - The compiler uses it on `SurfaceSonataMembrane.heights(level, setting)` for the bead draw (settled, unused target
    rests), for the repair (a bead whose competitor rest differs or is nil) and for the hidden-target test of the
    counterexample (two settings with equal rest maps).
  - **Rejected:** returning `[CyclicDescent]` (callers need only the rests; the paths stay with `descent`); a shared
    "separating index" helper (which rest separates two settings is the game's bead rule).
- Q: How does the compiler call the shared repair, and which rejection reasons does it report? → A: As R03-G13-03
  does, with one Surface Sonata probe.
  - **Probe (as amended at planning, research D3):** the target must solve (`targetFails` otherwise); then an exact
    screen enumerates the turnable settings in the solver's entry order and returns the first solving setting other
    than the target: none `settled`, one `ambiguous(goal:solutions:)` with it as the only solution (domain indices of
    the solver's entries). The screen only steers the repair; acceptance rests on the solver's count and certificate.
    The R03-G13-03 probe (a one-turn-neighbour level solved from the target) was the first choice and is rejected for
    its cost: about 2.5 s per three-patch solve and about 57 band-5 attempts per level.
  - **Repair:** clarification 2, step 6 (shrink the first wide cradle the competitor leaves, else add a separating
    bead while the band allows; nil, so `ambiguous`, otherwise).
  - **Reasons**, in the order they can arise: `twin`, `crowded`, then the repair's (`targetFails`, `ambiguous`),
    `noCandidate`, `invalidLevel`, the shared acceptance verdicts (`trivial` … `unverified`), `turnsMismatch`,
    `untaught`, `duplicate`. Every refusal of a manifest, band or stored catalog is a `SonataCurriculumError` with
    reason code `r3-g14.curriculum` (cases `manifest`, `shape`, `recipe`, `exhausted(band:level:rejections:)`, `schema`,
    `digest`, `resource`), as `GardenCurriculumError` does.
  - **Rejected:** a separate uniqueness count beside the solver (two counters could disagree); a probe solved from
    the level's own start (the start is drawn after the repair).
- Q: How is the geometry key encoded? → A: `CanonicalJSON.leastFingerprint` over 2 images (identity and reflection)
  of the object `{"beads": [[start, cradleStart, cradleLength], …] sorted, "patches": [[pinned 0 or 1, amplitude,
  target frequency, target phase], …] sorted}`.
  - The reflection maps phase p to (12 − p) mod 12, bead b to (24 − b) mod 24 and cradle start s of length L to
    (25 − s − L) mod 24, so the window [s, s + L − 1] becomes [−s − L + 1, −s]. Sorting the patches removes their
    order; dial ids are not part of the key.
  - Two levels with equal keys are duplicates whatever their starts and budgets (counterexample 2 has equal keys).
  - **Rejected:** a key over the start setting (two starts of one membrane would count as different levels); ring
    rotations (not exact for the move count).
- Q: Which fields does a stored entry hold? → A: The R03-G13-03 layout with Surface Sonata names: `authored`, `band`,
  `contrast` ({reason, turn}: the turn as the row [dial id, direction] with the dial id of
  `SurfaceSonataMembrane.dialID` and direction +1 or −1, the reason as the judgement's `canonicalText`), `idea` and
  `note` (absent when nil), `index`, `level` (the level's canonical JSON object), `moveCount`, `palette`, `repairs`,
  `solutionCount`, `target` (the setting as {frequencies, phases}), `tier`, `turns` (rows [dial id, direction]),
  `variety`, `work` and `world`, and (added at planning, research D5) `slot` and `attempt`; document keys `digest`,
  `entries`, `id`, `rejections`, `schema` (1), `seed` (16 lowercase hex digits). The decoder refuses a level that
  `SurfaceSonataLevel` refuses, an unknown idea, a turn row that does not name a turnable dial, a direction other than
  ±1, and a digest mismatch.
  - **Rejected:** storing the certificate (up to 110,592 entries per band-5 level; the tests recompute it); storing
    only the recipe (the app would have to solve at launch to show a hint).
- Q: What are the 10 authored recipes? → A: These, found on the exact model by drawing with the band's generator and
  keeping the first level that teaches the idea (amplitudes; hidden target as frequencies / phases; pinned patches;
  beads with cradle start and length; start as frequencies / phases; budget = moves + the band's slack). Each solves
  uniquely in the stated moves with a certificate and a contrast; its ideas are the band's and earlier ones only.
  The recipes are the levels after the model's repair rounds, so the compiler's authored check runs 0 rounds.

| # | Idea | Amplitudes | Target f / p | Pinned | Beads (cradle start, length) | Start f / p | Moves | Budget |
|---|---|---|---|---|---|---|---|---|
| 1 | settle | [1] | [1] / [8] | — | 3 (20, 1) | [1] / [10] | 2 | 6 |
| 2 | wrap | [3] | [2] / [0] | — | 7 (6, 1), 13 (18, 1) | [2] / [9] | 3 | 7 |
| 3 | stop | [2, 1] | [4, 1] / [10, 3] | 1 | 11 (10, 1), 23 (22, 1) | [3, 1] / [1, 3] | 4 | 8 |
| 4 | pinned | [1, 1] | [4, 2] / [6, 2] | 1 | 14 (13, 1), 23 (0, 1) | [4, 2] / [9, 2] | 3 | 7 |
| 5 | pair | [4, 3, 2] | [2, 3, 3] / [2, 11, 4] | 2 | 5 (4, 1), 10 (17, 1) | [2, 4, 3] / [10, 0, 4] | 6 | 9 |
| 6 | chorus | [3, 2] | [3, 4] / [6, 4] | — | 3 (1, 1), 5 (7, 1), 17 (17, 1) | [2, 3] / [6, 7] | 5 | 8 |
| 7 | wide | [2, 3, 2] | [3, 4, 3] / [10, 3, 5] | 2 | 0 (1, 1), 7 (6, 2), 17 (20, 1) | [2, 3, 3] / [7, 0, 5] | 8 | 11 |
| 8 | teeter | [3, 1, 2] | [3, 3, 1] / [10, 3, 8] | 2 | 1 (21, 1), 4 (4, 2), 11 (12, 2), 14 (14, 1) | [4, 3, 1] / [3, 0, 8] | 9 | 12 |
| 9 | trio | [2, 3, 1] | [2, 1, 3] / [9, 2, 5] | — | 1 (0, 1), 8 (9, 1), 16 (17, 1), 18 (19, 1) | [2, 4, 4] / [10, 2, 0] | 10 | 12 |
| 10 | clash | [3, 4, 1] | [4, 3, 4] / [11, 2, 9] | — | 4 (3, 1), 8 (10, 1), 18 (17, 1), 19 (21, 1) | [3, 1, 1] / [11, 11, 6] | 12 | 14 |

  Notes (at most 80 characters each): 1 "Turn the phase until the bead rolls into its cradle."; 2 "Phases wrap: turning
  past 11 comes back to 0."; 3 "The frequency dial stops at 1 and at 4."; 4 "A pinned patch cannot be turned; tune the
  other around it."; 5 "Two free patches: both shape where the beads come to rest."; 6 "Three beads, three cradles, one
  setting."; 7 "A wide cradle holds a bead anywhere inside it."; 8 "A bead on a crest teeters; move the crest off
  it."; 9 "Three free patches, one membrane."; 10 "Beads that meet collide; give each its own valley."
  - Authored 8's contrast teeters (judgement "unsettled:0:2,3:") and the contrasts of authored 9 and 10 collide
    ("unsettled::0,1,2,3:2,3"), so each contrast idea is shown by the band that introduces it.
    The tests rebuild all 10 and require these moves, unique solutions and ideas.
  - **Rejected:** hand-written recipes not checked on a model (a fair-looking membrane is ambiguous in most drafts).

## Product meaning

A player of Surface Sonata meets 100 membranes in a fixed order. Each membrane is a ring of 24 samples whose height is
the sum of a few oscillator patches; the player turns each free patch's frequency (which stops at 1 and 4) and phase
(which wraps around twelve steps) until every bead rolls down into its own cradle without teetering on a crest or
landing on another bead. The first membranes teach one idea at a time: a single patch and a single bead, a phase turn
past zero; a frequency turn, a patch that cannot be turned; two free patches, a third bead; a wide cradle, a bead that
teeters when the membrane is wrong; three free patches, two beads that collide. Every membrane solves within its move
budget, has exactly one solving setting, and differs from every other membrane even when mirrored or with its patches
listed in another order. The same catalog appears on every device because it is compiled from a fixed seed and checked
against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 membranes (Priority: P1)

The player opens Surface Sonata and finds 100 membranes in 5 bands of 20, from one patch and one bead to three free
patches and four beads. Each membrane solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the scene, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `SurfaceSonataReplay.verify` and its turns
   are played through the public play followed by a commit, **Then** both give `solved` and the turns are at most the
   level's budget.

---

### User Story 2 - The same catalog everywhere (Priority: P1)

The catalog is a pure function of the manifest (id, seed, bands) and the authored levels. Compiling twice, or on
another platform, gives the same bytes and the same digest.

**Why this priority**: progress, hints and replays refer to levels by index and fingerprint.

**Independent Test**: compile twice and compare the digest with a pinned constant on the host and both simulators.

**Acceptance Scenarios**:

1. **Given** the stored catalog, **When** it is loaded on the host, iOS 27.2 and iOS 26.5, **Then** its digest equals
   the pinned value on all three.
2. **Given** the manifest with a different seed, **When** compiled, **Then** the generated levels differ and the
   authored ones do not.

---

### User Story 3 - Each membrane is unique, reachable, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its turnable patches, proven by the solver's
refutation certificate and re-checked from the level alone; the target is reachable from the start in the stated
number of turns; a contrasting wrong turn that the membrane judges; and a move count within its band's range. No two
levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial membrane breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`SurfaceSonataReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`, `unsolvable`
   or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored membranes written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated membranes fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated membranes alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and the shared step (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The rest map is
a shared step with its own tests.

**Why this priority**: the compiler must fail closed, and a private rest map would violate the reuse ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; run the lifted step's tests against `CyclicProfile.descent` on every index.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with
   `r3-g14.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** random integer rings of 3 … 24 values, **When** the lifted rest map runs, **Then** each entry equals the
   last index of `CyclicProfile.descent` from that index, or nil exactly where the descent teeters.

---

### Edge Cases

- **A candidate whose start already solves:** refused by the level (`startSolved`) and counted as `invalidLevel`;
  the start draw skips such draws first.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate the solver reports unsolvable:** rejected as `unsolvable` (only by a generator fault, since the
  target solves by construction).
- **A twin draft** (two turnable patches of equal amplitude; counterexample 1): no bead or cradle separates it;
  rejected as `twin` before the beads are drawn (generation draws distinct turnable amplitudes, so only an authored
  or test recipe reaches this check).
- **A hidden target** (another setting with the same rest at every sample; counterexample 3): the aimed repair finds
  no bead to add and the candidate is rejected as `ambiguous`.
- **Too few settled, distinct rests for the beads:** rejected as `crowded` before the cradles are drawn.
- **A candidate with more than one solving setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 131,072 entries:** cannot occur (at most 110,592 settings);
  `uncertified` stays a guarded reason, and uniqueness is never accepted without a certificate.
- **A candidate whose move count differs from the drawn n:** rejected as `turnsMismatch`; one outside the band's range
  as `outOfBand`; one whose moves plus the band's slack exceed 60 as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key, reflection and patch order included):**
  rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (with one solution, every turn from the target unsolves,
  so this needs a level with no legal turn, which the level rules exclude).
- **A candidate whose hidden target does not solve:** `targetFails`; `unverified` when the witness does not replay.
- **A start offset that crosses phase 0:** the ring distance counts the shorter way; the start draw keeps phase
  shifts in −6 … 6, so the drawn phase distance is the ring distance. A frequency shift taken modulo 4 may land
  farther than drawn; the distance closure measures the actual line distance.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 27 with
  their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1403-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 matches the archive's 10 worlds of 10 and gives every band 20 levels).
- **FR-R03G1403-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G1403-003**: Each band MUST state its shape: patch, turnable and bead counts, the largest bead count after
  repair, cradle lengths, the frequency shift of the start draw, the ideas it allows, move range and budget slack, as
  in the band table and the rules of clarification 2.
- **FR-R03G1403-004**: A generated level MUST be built from a hidden target setting: distinct turnable amplitudes,
  beads drawn at settled, distinct target rests, cradles around those rests, the aimed repair while the solver counts
  more than one solution, and a start at a drawn move count in the band's range.
- **FR-R03G1403-005**: Every catalog level MUST be accepted only through the shared `CurriculumAcceptance` with every
  check, after the R03-G14-02 solver returns `solved` within its work budget, with the hidden target as its target,
  moves equal to the drawn count, in the band's range and at most the level's budget, a contrast, and a stored witness
  that `SurfaceSonataReplay.verify` accepts.
- **FR-R03G1403-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `SurfaceSonataReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public physical judgement
  (`SurfaceSonataMembrane.physicalJudge`) MUST agree on every level of bands 1 … 4 (at most 48² = 2,304 settings) and
  on 4 levels of band 5 (110,592 each: a brute force of all 20 band-5 levels would cost about 2.2 million judgements
  per test run).
- **FR-R03G1403-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 5).
- **FR-R03G1403-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G1403-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G1403-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target line), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that host tests recompile byte for byte (bands 1 … 4 one test case each, band 5 one test
  case per generated slot from the stored earlier slots, research D5); the app loads only a resource whose schema and
  digest check.
- **FR-R03G1403-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` and its archived
  world and tier, so the scene can vary its look without changing the rules.
- **FR-R03G1403-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g14.curriculum`) naming the first bad value, through the shared `CurriculumManifestCheck`. Band assembly MUST
  use the shared `CurriculumBandAssembly` (`joinBands`) and `CurriculumBandFiller`, the repair the shared
  `CurriculumRepair`, the start draw and competitor pick the shared `CurriculumDraw`, the idea gate the shared
  `CurriculumIdeas.isTaught`, the key the shared `CanonicalJSON.leastFingerprint`, the text helpers the shared
  `CurriculumText` and the envelope the shared `CurriculumDocument`; the rest map (clarify Q1) MUST be lifted
  into VisualCoreMath and one position of the shared filler exposed as `CurriculumBandFiller.fillOne` (research D5),
  each with `///` docs, API baseline and tests, `fill`'s results unchanged. The R03-G14-01 and R03-G14-02 code keeps its
  behaviour; new game code goes into new files of `SurfaceSonataCore`.

### Band shapes (the planning probe may only narrow them)

Every level keeps the ranges of R03-G14-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
"Beads" is the drawn count; the repair may add beads up to "Most beads". "f shift" is the start draw's frequency index
half width.

| Band | Patches | Turnable | Pinned | Beads | Most beads | Cradle lengths | f shift | Moves | Slack | Space | Allowed |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 0 | 1 | 2 | 1 | 0 | 2–4 | 4 | 48 | settle, wrap |
| 2 | 2 | 1 | 1 | 2 | 2 | 1 | 3 | 3–6 | 4 | 48 | + stop, pinned |
| 3 | 2–3 | 2 | 0–1 | 2 | 4 | 1 | 3 | 5–9 | 3 | 2,304 | + pair, chorus |
| 4 | 3 | 2 | 1 | 3 | 4 | 1–2 | 3 | 7–12 | 3 | 2,304 | + wide, teeter |
| 5 | 3–4 | 3 | 0–1 | 3 | 4 | 1 | 3 | 10–16 | 2 | 110,592 | + trio, clash |

Grounding (specify-time probe on the exact model, Python's generator seeded from 0xee33507247b6, 40 acceptances per
band in bands 1 … 4 and 20 in band 5, duplicates checked within the band; planning repeats it on the Swift compiler):

| Band | Attempts per accepted level | Main rejections | Moves med/min/max | Repair rounds med/max | Beads after repair |
|---|---|---|---|---|---|
| 1 | 1.8 | ambiguous 22, untaught 10, duplicate 1 | 3/2/4 | 1/1 | 1: 12, 2: 28 |
| 2 | 4.2 | ambiguous 103, untaught 17, crowded 7 | 5/3/6 | 0/0 | 2: 40 |
| 3 | 30.0 | ambiguous 988, untaught 122, crowded 49 | 7/5/9 | 1/2 | 2: 6, 3: 28, 4: 6 |
| 4 | 41.7 | ambiguous 1,177, crowded 327, untaught 122 | 9/7/12 | 0/3 | 3: 28, 4: 12 |
| 5 | 57.3 | ambiguous 923, crowded 202 | 13/10/16 | 1/1 | 3: 2, 4: 18 |

`ambiguous` is mostly hidden targets (counterexample 3), which no bead can separate. `twin`, `targetFails`,
`turnsMismatch`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `invalidLevel`, `undecided` and `uncertified`
never occurred. Solver work is 53, 2,549 or 122,357 nodes by the turnable count (R03-G14-02), so a band-5 attempt costs
at most 122,357 nodes per repair round against the 4,000,000 budget, and its certificate has 110,592 entries against
131,072. The medians rise strictly (3, 5, 7, 9, 13); 18 of the 20 band-5 levels use the `clash` contrast. The probe's
draw order is a proposal; the Swift compiler's own draws and attempt counts are measured at planning and recorded in
research §Tuning.

### Ideas

Two authored levels open each band: band 1 `settle`, `wrap`; band 2 `stop`, `pinned`; band 3 `pair`, `chorus`; band 4
`wide`, `teeter`; band 5 `trio`, `clash`. Idea use: `settle` by every level; `wrap` by a witness whose phase turns
cross phase 0; `stop` by a witness that turns a frequency dial; `pinned` by a pinned patch; `pair` by 2 or more
turnable patches; `chorus` by 3 or more beads; `wide` by a cradle of length 2 or more; `teeter` by a contrast whose
judgement lists a teetering bead; `trio` by 3 turnable patches; `clash` by a contrast whose judgement lists colliding
beads. An idea is introduced at the first level of the band whose authored levels carry its tag (the band's 2 authored
levels introduce its ideas together). Every idea a band's shape can produce is introduced by that band's authored
levels or earlier ones, except the two contrast ideas, which any band can produce by chance and which are rejected as
`untaught` before band 4 (`teeter`) and band 5 (`clash`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug, "surface-sonata"), `seed` (UInt64; the standard manifest uses
  0x0000ee33507247b6), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), patch, turnable, bead, most-bead and
  cradle-length ranges, the frequency shift, allowed ideas, `moves` (a range within 1 … 27) and `slack` (0 … 10); the
  values are the table above.
- **Authored level:** a fixed recipe (amplitudes, hidden target, pinned patches, beads, cradles, start, slack), an
  `idea` tag and a `note`.
- **Catalog entry:** index, band, world, tier, authored flag, level, witness (target, turns as (dial id, direction)
  pairs, move count, changed entries, solution count, solver work), contrast (its turn and judgement `canonicalText`),
  repair rounds, idea tag and note (authored levels), palette and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- a level with two turnable patches of equal amplitude;
- a level with a bead that teeters, or two beads sharing a rest, at the hidden target;
- two levels with the same fingerprint or geometry key (reflection and patch order included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- **Band-5 compile cost (settled at planning, research D3 and D5).** A band-5 solve enumerates 110,592 settings
  (122,357 nodes, about 2.5 s in the debug test build), and the model needed about 57 attempts per level, mostly
  `ambiguous`. Two measures keep every test case under 30 s: the repair's probe is an exact screen that only steers
  the repair (the solver runs once per surviving candidate and alone decides acceptance), and band 5's recompilation
  runs as one test case per generated slot. The probe test measures both (research §Tuning); a narrower band-5 shape
  stays the fallback, never a wider one.
- The stored resource is decoded once and stays under 1 MB (proposal; the generated file's byte count is recorded in
  the plan's Tuning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** patch, turnable, bead and most-bead counts, cradle lengths, frequency shift, allowed ideas, move
  range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, world, tier, level, witness, contrast, repair rounds, idea, variety.
- **Shared steps (proposal):** the rest map of a cyclic profile (VisualCoreMath); one filler position
  (VisualCoreSimulation).

## Success Criteria *(mandatory)*

- **SC-R03G1403-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G1403-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with `physicalJudge` agree on every level of bands 1 … 4
  and on 4 levels of band 5.
- **SC-R03G1403-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels; a reflected copy,
  a copy with its patches reordered and a copy with both of a catalog level are each refused as duplicates.
- **SC-R03G1403-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G1403-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G1403-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G1403-007**: At least 6 invalid inputs are refused with `r3-g14.curriculum`, 1 unfillable band fails with
  its index and rejection counts, and the 3 counterexamples below are each caught as stated.
- **SC-R03G1403-008**: The host and simulator tests pass; the CI job runs them; the lifted rest map agrees with
  `CyclicProfile.descent` on every index of its test rings; the API baseline changes only by the two shared steps; the
  reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `SurfaceSonataReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G14-04 and R03-G14-05 render levels; later features show the catalog,
  teaching notes and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 131,072 entries; at most 8 repair rounds; at most 110,592 settings per level; levels within the ranges of
  R03-G14-01 (1 … 4 patches, 1 … 3 turnable, amplitudes and frequencies 1 … 4, phases 0 … 11, 1 … 4 beads, cradle
  lengths 1 … 6, budget 1 … 60).

## Counterexamples (real cases the compiler must catch)

Each was reproduced on the exact model of the committed rules (2026-12-25); the compiler tests reproduce them with the
Swift solver.

1. **A twin no bead can rescue.** Amplitudes [2, 2], both turnable; hidden target frequencies [1, 3], phases [2, 7];
   start frequencies [2, 3], phases [4, 7]; beads [0, 3, 8, 12] with length-1 cradles at the target rests [0, 7, 8,
   15]; budget 12. Swapping the two patches' (frequency, phase) gives the same heights, so the setting frequencies
   [3, 1], phases [7, 2] also solves: 2 solutions even with four length-1 cradles. The compiler rejects the recipe as
   `twin` before the beads are drawn.
2. **A reflected copy with its patches swapped.** A generated band-3 level (amplitudes [3, 1]; start frequencies
   [4, 4], phases [1, 9]; no pins; beads [6, 12, 22]; cradles at [2, 11, 18], length 1; budget 8; hidden target
   frequencies [3, 4], phases [2, 6]) and its copy reflected x → −x with the two patches swapped (amplitudes [1, 3];
   start frequencies [4, 4], phases [3, 11]; beads [2, 12, 18]; cradles at [6, 13, 22], length 1; budget 8; target
   frequencies [4, 3], phases [6, 10]) both solve uniquely in 5 turns, with different fingerprints. The geometry key is
   equal for both, so the second is refused as `duplicate`.
3. **A hidden target.** Amplitudes [1, 4], both turnable; hidden target frequencies [1, 3], phases [7, 3]. The settings
   frequencies [2, 3], phases [2, 3] and frequencies [4, 3], phases [10, 3] leave a bead started at any of the 24
   samples at the same rest as the target does (or teetering where it teeters), so no bead and no cradle can tell them
   apart, and the aimed repair finds no bead to add: `ambiguous`. As a level (start frequencies [1, 2], phases [9, 1];
   beads [0, 7, 14], the only three distinct target rests, with length-1 cradles at [2, 10, 18]; budget 12) it has 25
   solving settings; the cheapest is 3 turns away (frequencies [1, 3], phases [9, 3]) and the hidden target 5.

## Rejection as a duplicate

The feature is rejected if `SurfaceSonataCore` already holds a level catalog or compiler. It does not: `Core/` holds
Level, Membrane, Play, Puzzle, Replay and Solver only, and `Package.swift` declares no resources for
`SurfaceSonataCore` (checked 2026-12-25). This feature never adds a second solver, a second judgement, a second
acceptance verdict or a second catalog format beside R03-F07's records, uses the shared band assembly, filler,
repair, manifest check, draw, idea gate, key, curriculum text and envelope instead of copies, and the lifted rest map
exists nowhere in the shared packages (`CyclicProfile` offers `descent` from one index, `crests`, `sweep` and
`harmonicSum`, but no map over every index).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The lifted step's VisualCore tests pass and the API baseline is updated.
- The reference regression in two chunks passes.
- A hosted CI run of the resource commit passes (the new resource and the band-5 compilation time).
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Rests.swift`: the rest map, with tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileRestsTests.swift`.
- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandFiller.swift`: modify (`fillOne`), with tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumBandFillerOneTests.swift`.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataCompiler.swift`: band shapes, the seeded generator,
  bead placement, cradles, the repair call, the geometry key and the acceptance call.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataCurriculum.swift`: the manifest and the catalog with
  its digest; `SurfaceSonataCurriculum+Authored.swift` beside it: the 10 authored levels.
- `Packages/ExperiencesRound03/SurfaceSonata/Core/Resources/SurfaceSonataCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataCompilerTests.swift`,
  `SurfaceSonataCurriculumTests.swift` and a probe test that runs the compiler's generator per band.
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `SurfaceSonataCore`).
- `docs/api/` baseline: modify (the lifted step only).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, attempts and compile time per band on the Swift compiler and may
  narrow the ranges (never widen them).
- The math foundation's "u(t)=Σ A_i sin(ω_i t+φ_i)" is the committed integer membrane of R03-G14-01 (a cosine table
  with phases in twelfths); "quantize ω_i ratios and phases" is its frequency 1 … 4 and phase 0 … 11. "Bounded
  integer-frequency enumeration" is the R03-G14-02 solver with its certificate; "adaptive swept-segment collision" is
  the committed descent and collision judgement.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
