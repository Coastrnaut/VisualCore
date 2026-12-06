# Feature Specification: R03-G07-03 — Bessel Fountain: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g07-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-03 (migration ledger, game feature of experience R03-G07) · FR-R03G0703-###,
SC-R03G0703-###, T-R03G0703-###

**Input**: the archived R03-G07-03 `/speckit-specify` prompt (round3.md) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `BesselFountainCore` in `Packages/ExperiencesRound03` and adds no
  app target, bundle identifier, scheme or store listing. The experience `r03-g07.bessel-fountain` is premium;
  entitlement comes from the shared purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G07-01 (pass 2026-12-06): `BesselFountainLevel` (a basin of R = 8, 12 or 16 rings, 1 … 4 slots of kind fixed,
    amplitude or full with modes strictly increasing in 1 … 5 and a start (mode, level) with level in −L … L, limit L
    1 … 3, pump P 1 … 12 bounding Σ |level|, 1 … R + 1 crowns (ring, low, high), 0 … 8 lids (first, last, ceiling),
    at most 1,000,000 settings of the adjustable slots, budget 1 … 60, hold 6, a start that does not already rise,
    the `certifiedImpossible` flag, stored form and fingerprint), `BesselFountainBasin` (exact integer heights
    h(k) = Σ level · D_R(mode, k) from the shared `DrumModes` table, the judgement with one reason, its sound prefix
    form, domains), `BesselFountainPlay` (mode and level steps of 1 move, undo, redo, restart, commit) and
    `BesselFountainPuzzle` (shared puzzle contract).
  - R03-G07-02 (pass 2026-12-06): `BesselFountainSolver` (the adjustable slots searched by the shared `ProductSearch`
    with the interval prefix judgement, the witness of fewest steps in a pump-safe order with its contrast, the count
    of raising settings over the whole space, a work budget of 2,000,000 nodes, a refutation certificate of at most
    65,536 entries), the board rule `BesselFountainPuzzle.isBoard`, `BesselFountainReplay` (digest, actions, witness
    and certificate checks), and the shared `CheapestSolution` and `PuzzleContrast` (VisualCoreSimulation).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner` with
  `planCurriculum`); R02-F23 (`PuzzleValidator`); `CurriculumBandFiller`, `StoredJSONValue`, `CurriculumText`
  (`isSlug`, `seedHex`, `seed(hex:)`, `joined`, `catalogDigest`, `levelID`, `isWithin`, `resourceData`) and
  `CurriculumDocument` (R03-G06-03); `CanonicalJSON`; VisualCoreMath (`SeededRandom`, `SeedDerivation`, `StableHash`,
  `RingTurns`, `DrumModes`).
- **Reuse (owner ruling 2026-12-03):** Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony
  and Ripple Clockwork each hold the same band assembly in their compiler (`compileDetailed`): refuse a band index
  outside the shapes, refuse too few authored recipes, check the band's authored recipes in order against one shared
  `seen` set, fill the rest with `CurriculumBandFiller`, and return the authored values followed by the generated ones
  with the rejection totals. Bessel Fountain would be the sixth copy, so the assembly is lifted into
  VisualCoreSimulation as a proposal, and the five games adopt it with their stored curricula, digests and pinned
  test values byte-identical. Harmonic Helix assembles its bands another way and keeps it (clarification 5).
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (concentric liquid waves forming a glowing tower, analytic
  oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G07-04 (hero
  renderer), which renders levels of this curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-06 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. The facts were checked read-only at commit 384a333db:
`BesselFountainLevel.init` refuses a start that already rises (`startRises`), more than 1,000,000 settings, a crown on
the rim excluding 0 and a lid over the rim with a ceiling at or below 0; `BesselFountainSolver.solve` counts the
raising settings within the pump over the whole space (`FountainWitness.raisingSettings`), returns the witness of
fewest steps (`stepCount`), a contrast and a certificate of at most 65,536 entries whose `solutions` list every raising
setting in odometer order; the play's budget counts steps (undo, redo, restart and commit are free); and the five
compilers named above repeat the same band assembly. The prompt's input-model, camera, gesture, geometry, normal and
shading choices do not arise in a data-only feature; they belong to R03-G07-04 and later. D3 resource caps do not
arise either (no device work before ImplementationLock-100).

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `BesselFountainCore`
    (`BesselFountainCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app
    decodes it, checks the schema and the digest, and refuses a mismatch with `r3-g07.curriculum`. A host test
    recompiles from the manifest, one band per test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target, by the rules below and the "Band shapes" table.
  - The ring count, limit, slot kinds and each full slot's allowed modes are drawn within the band's shape. A hidden
    target term (mode, level) is drawn per slot: a mode from the slot's list, a level in −L … L, at least one
    adjustable slot at a level other than 0, and Σ |level| ≤ P. Fixed slots keep their target term as their start.
  - Twin exclusion (planning probe, research D2 step 2): the adjustable slots' mode lists are pairwise disjoint (taken
    from one shuffled pool of 1 … 5), and every full or fixed slot's target level is nonzero. A full slot at level 0
    looks the same at every mode, and two adjustable slots sharing a mode can trade level between them; neither twin
    can be told apart by any crown.
  - Crowns are drawn at distinct rings of the target profile, each window containing the target's height, with a
    half-width drawn from the band's range; lids are drawn over ring spans with a ceiling above the target's highest
    height on the span by a drawn gap. In bands 1–3 crowns sit only at rings where the target height is at least 0.
  - The pump is drawn: in bands 1–3 it equals Σ L over the adjustable slots plus Σ |level| of the fixed slots (it
    never binds); in bands 4–5 it is at least the target's Σ |level| and below that sum (it binds).
  - The start is the target moved by drawn steps of the adjustable slots (mode steps over the list, level steps
    within ±L and the pump); the solver's least step count from that start must lie in the band's move range.
  - **Uniqueness repair:** while the solver reports more than one raising setting, the first raising setting other
    than the target in `witness.certificate.solutions` (its odometer order) is the competitor; at the first ring, by
    ring order, where the competitor's height differs from the target's, a crown around the target's height with a
    half-width below that difference replaces the crown already on that ring, or is added when the ring carries none
    and the crown count is below the band's maximum (research D3; at most 17 rounds). A candidate still ambiguous,
    one that would need a crown past the maximum, or whose competitor has the target's height at every ring, is
    rejected as `ambiguous`; without a listed competitor (certificate nil) it is rejected as `uncertified`.
  - **Fallback (planning probe):** if a band's `undecided` or `uncertified` rejections keep it from filling within its
    attempts, the probe narrows that band in this order: fewer full-slot modes, then a smaller limit, then fewer
    slots; the narrowed values are recorded in research and the table here. No band is ever widened beyond the
    R03-G07-01 limits.
  - **Rejected:** crowns drawn independently of a target (most draws rise nowhere and teach nothing); 4 adjustable
    full slots of 5 modes at L 3 (35⁴ settings exceed the level rule); a binding pump before band 4 (it is an idea of
    its own).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas and idea-use rules of the "Ideas" section below.
  - An authored level is a fixed recipe (rings, limit, pump, slots with kinds, modes, target and start terms, crowns,
    lids) and a note of at most 80 characters. Authored levels pass every check; a failing one refuses the whole
    compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by steps, then fingerprint. Level ids
  are `bf-001` … `bf-100` (`CurriculumText.levelID(prefix: "bf", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <steps> <target>`, the target as its terms `<mode>.<level>` slot by slot joined by "," (joined
    by the curriculum itself: `CurriculumText.joined` takes integers only).
  - The geometry key is the `CanonicalJSON` fingerprint of the level without id and budget, its slots sorted by
    (kind, modes, start mode, start level). Exchanging two slots gives the same puzzle (heights are a sum over slots),
    so such a twin is a duplicate. The basin has no other symmetry: it is radial, and negating every level turns lids
    into floors.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: What exactly is lifted into VisualCore, and who adopts it? → A: The band assembly.
  - A game-free band assembly in VisualCoreSimulation (proposal; `CurriculumBandAssembly`, second pass): given the
    band index, the shape count, the per-band and authored-per-band counts, the attempts, the seed, a closure that
    checks authored recipe i against the shared `seen` set and returns its value, and the `CurriculumBandFiller`
    candidate closure, it returns the band's values (authored first, in written order, then generated) and the
    rejection totals, or a typed refusal (band index, authored count, the filler's `shape` and `exhausted`) that each
    game maps to its own error.
  - Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and Ripple Clockwork forward their
    `compileDetailed` assembly to it; their stored curricula, digests and every pinned test value stay byte-identical.
    Harmonic Helix's assembly differs (it fills in its own loop) and stays.
  - **Rejected:** a generic compiler with entries, digests and witnesses (each game's entry fields, witness and
    errors differ); leaving the assembly copied (a sixth copy).

### Session 2026-12-06 (clarify, second pass; resolved autonomously from the committed code)

The actual public API this feature builds on, read from the committed source (commit 384a333db):

- `BesselFountainSolver.solve(_ level: BesselFountainLevel, start: FountainSetting? = nil, budget: Int =
  defaultBudget) throws(FountainSolverError) -> FountainSolverResult`; `defaultBudget` 2,000,000, `maxBudget`
  100,000,000, `certificateLimit` 65,536; `stepCount(_:from:to:) -> Int?` (the least step count between two boards).
  `FountainSolverResult` is `.solved(FountainWitness)`, `.trivial(FountainWitness)`,
  `.unsolvable(work:certificate: ProductRefutation?)` or `.undecided(work:)`. `FountainWitness` carries `target:
  FountainSetting`, `steps: [FountainMove]`, `changedSlots`, `raisingSettings`, `work`, `contrast: FountainContrast?`
  and `certificate: ProductRefutation?` (whose `solutions: [[Int]]` lists the raising settings as domain-index vectors
  of the adjustable slots), with `stepCount` and `isUnique`.
- `BesselFountainBasin.heights(_:setting:) -> [Int]`, `judge(_:setting:) -> FountainJudgement` (`rises`),
  `domain(_:slot:) -> [DrumTerm]` (mode-major in list order, then level −L … L) and `assigned(_:prefix:)`;
  `BesselFountainPuzzle(level:)` with `moves(in:)`, `apply(_:to:)`, `isSolved(_:)` and `isBoard(_:)`.
- `BesselFountainReplay.digest(_:actions:) -> String`, `actions(for:)`, `verify(_:witness:) -> Bool`,
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` and `pipelineParts(_:)`.
- `CurriculumBandFiller.fill(band:perBand:authored:attempts:seed:seen:as:candidate:) throws(Failure)` for `Failure:
  CurriculumFillFailure` (which refines `CurriculumManifestFailure`: `manifest(_:)`, `shape(band:reason:)`,
  `recipe(index:reason:)`, plus `exhausted(band:level:rejections:)`).
- `CurriculumDocument<Entry>(schema:id:seed:entries:rejections:digest:)` with `encoded(using:) -> Data` and
  `decoded(_:schema:) -> Result<CurriculumDocument, CurriculumDocumentError>` (`resource`, `schema(Int)`).

- Q: How wide are the crown windows and how high the lids? → A: In units of 32 height steps (the table's scale is
  1,024 per level unit).
  - A crown's half-width w is drawn per crown: bands 1–2 w in 128 … 384, band 3 in 96 … 256, bands 4–5 in 64 … 192,
    each a multiple of 32; its window is h − w … h + w around the target height h, clipped to ±12,288.
  - A lid spans 1 … 3 consecutive rings in 0 … R − 1, drawn first, then its length; its ceiling is the target's
    highest height over the span plus a gap drawn in 64 … 256 (multiples of 32), clipped to 12,288; lids are sorted
    by (first, last) and a lid equal to an earlier one is redrawn.
  - A repair crown gets half-width min(the band's largest w, |h_c − h_t| − 1) around the target height; a narrowed
    crown keeps its centre at the target height with that half-width. A difference |h_c − h_t| of 1 gives w 0, which
    is allowed (an exact crown).
  - **Rejected:** windows drawn independently of the target (the target would often fail them); asymmetric windows
    (no teaching gain, one more drawn value).
- Q: How is the start drawn from the target? → A: At most 64 draws; each moves every adjustable slot from its target
  term by a mode offset in −⌊|modes| / 2⌋ … ⌊|modes| / 2⌋ over its list (0 for an amplitude slot) and a level in
  −L … L. A draw whose Σ |level| exceeds the pump, that equals the target, or that already rises is skipped; the first
  draw whose `stepCount` to the target lies in the band's move range is the start. No fitting draw: `noCandidate`.
  - In band 1 the `lower` idea is taught by authored level 2; a generated band-1 level whose witness lowers a level is
    allowed (`lower` is introduced in band 1).
  - **Rejected:** a start walked by random single steps (the step count would follow a random walk, not the range).
- Q: What shape does the lifted band assembly take? → A: A game-free `CurriculumBandAssembly` in VisualCoreSimulation
  with one generic function `assemble<Value: Sendable, Failure: CurriculumFillFailure>(band:shapeCount:perBand:
  authored:authoredCount:attempts:seed:as:check:candidate:) throws(Failure) -> (values: [Value], rejections:
  [String: Int])`. Order: a band index outside 0 ..< shapeCount → `Failure.shape(band:reason: "band")`; fewer than
  (band + 1) · authored recipes → `Failure.manifest("authored")`; then `check(i, &seen)` for each authored recipe i of
  the band in order (the game's own refusal propagates); then the filler with the shared `seen` set; the values are the
  authored ones followed by the generated ones in the filler's order.
  - Proof: the five adopting games recompile their curricula byte-identically against their committed resources, and
    their pinned tests pass unchanged; Ripple Clockwork adds a `CurriculumFillFailure` conformance (its error already
    has the `exhausted` case).
  - **Rejected:** passing the manifest itself (each game's manifest type differs); the assembly building entries (the
    entry fields differ).
- Q: What variety record does each level carry? → A: `LevelVarietyPlanner.planCurriculum` with a Bessel variety spec
  of its own (palette and look axes chosen in planning, rules untouched), one record per level index, as the six
  earlier games do; the renderer reads it in R03-G07-04.
- Q: Which rings may carry crowns and lids? → A: Rings 0 … R − 1 only (every mode is 0 at the rim, so a rim crown or
  lid would teach nothing); a crown ring is drawn among the rings with |h| > 0 at the target (bands 1–3 also h ≥ 0),
  without repetition, and the crowns are sorted by ring.

## Product meaning

A player of Bessel Fountain meets 100 basins in a fixed order. Each basin is a round pool whose emitters each ring at
one radial drum mode with a signed strength; the water's crest at every ring is the sum of those modes, and a basin
rises when the crest passes every crown window and stays below every lid. The first basins teach one idea at a time:
one emitter and one crown, lowering a strength, two emitters and a lid, a mode dial and an emitter that never turns,
a pump that cannot feed every emitter at once and a crown below the water line, then wide basins of sixteen rings or
four emitters. Every basin rises within its step budget, has exactly one raising setting, and differs from every
other basin even with its emitters listed in another order. The same catalog appears on every device because it is
compiled from a fixed seed and checked against a pinned digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 basins (Priority: P1)

The player opens Bessel Fountain and finds 100 basins in 5 bands of 20, from one emitter under one crown to wide
basins with mode dials, a fixed emitter, a binding pump, troughs and lids. Each basin rises within its budget.

**Why this priority**: without a catalog there is nothing to play; the renderer, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `BesselFountainReplay.verify` and its steps
   are played through the public play followed by a commit, **Then** both give `solved` and the steps are at most the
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

### User Story 3 - Each basin is unique, proven and fair (Priority: P1)

Every catalog level has exactly one raising setting within the pump in the whole space of its adjustable slots,
proven by the solver's refutation certificate and re-checked from the level alone; a contrasting wrong step that the
basin judges; and a step count within its band's range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial basin breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`BesselFountainReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a raising count of 1, a certificate, a contrast and steps in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored basins written as fixed recipes by the curriculum author, which introduce that band's
ideas, each with a one-line teaching note. Generated basins fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated basins alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and the shared band assembly (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The band
assembly copied in five compilers is lifted into VisualCore and used by all six, with the five earlier stored
catalogs unchanged.

**Why this priority**: the compiler must fail closed, and a sixth copy of the same assembly would violate the reuse
ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; recompile the five earlier games' curricula through the shared assembly and compare bytes and
digests with their stored resources.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with `r3-g07.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** the curricula of Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and
   Ripple Clockwork, **When** they are recompiled through the shared assembly, **Then** their bytes and pinned digests
   equal the stored resources.

---

### Edge Cases

- **A candidate whose start already rises:** the level refuses it (`startRises`); rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **A candidate with more than one raising setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose step count is outside the band's range:** rejected as `outOfBand`; one whose steps plus the
  band's slack exceed 60: rejected as `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key):** rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (every accepted step from the target still rises).
- **A candidate the level refuses, or whose hidden target does not rise:** rejected as `invalidLevel` or
  `targetFails`; `noCandidate` when the generator finds no fitting draw; `unverified` when the witness does not
  replay.
- **Two slots of one mode whose levels cancel:** a target with slot a at (m, +1) and slot b at (m, −1) has the same
  profile as both at level 0 (and as both at (m, 0) with any other split summing to 0); no crown separates them, so
  the candidate is rejected as `ambiguous`.
- **A target profile of all zeros:** no crown window can tell it from the resting basin; the generator redraws.
- **A crown on the rim:** every mode is 0 at ring R; the generator never places a crown or lid there.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against steps 1 … 60
  with their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0703-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 gives every band 20 levels).
- **FR-R03G0703-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0703-003**: Each band MUST state its shape: rings, slots, adjustable and full slots with their mode counts,
  fixed slots, limit, whether the pump binds, crowns with their half-widths, lids, move range and budget slack. The
  bands grow from one emitter under one crown to wide basins with mode dials, a fixed emitter, a binding pump,
  troughs and lids, as in the band table and the rules of clarification 2.
- **FR-R03G0703-004**: A generated level MUST be built from a hidden target setting: the kinds, modes and target terms
  are drawn; the crowns are drawn at target heights; the lids are drawn above the target; the pump is drawn by the
  band's rule; and the start is the target moved by drawn steps at a step count in the band's range.
- **FR-R03G0703-005**: Every catalog level MUST be accepted only when the R03-G07-02 solver returns `solved` within
  its work budget, with steps in the band's range and at most the level's budget, a contrast, and a stored witness
  that `BesselFountainReplay.verify` accepts.
- **FR-R03G0703-006**: Every catalog level MUST have exactly one raising setting within the pump in the whole space,
  proven by the solver's refutation certificate, which `BesselFountainReplay.verifyCertificate` re-checks to a count
  of 1; `PuzzleValidator.certify` and a brute force with the public judgement MUST agree on the levels small enough
  for a short test (at most 4,096 settings).
- **FR-R03G0703-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G0703-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G0703-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0703-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, step
  count, target terms), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the shared
  `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema and
  digest check.
- **FR-R03G0703-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` so the renderer can
  vary its look without changing the rules.
- **FR-R03G0703-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g07.curriculum`) naming the first bad value. Band filling MUST use the shared `CurriculumBandFiller`, the text
  helpers the shared `CurriculumText` and the envelope the shared `CurriculumDocument`; the band assembly copied in
  five compilers (clarification 5) MUST be lifted into VisualCoreSimulation with `///` docs, API baseline and tests,
  and Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and Ripple Clockwork MUST adopt
  it with their stored curricula and digests byte-identical. The R03-G07-01 and R03-G07-02 code keeps its behaviour;
  new game code goes into new files of `BesselFountainCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G07-01. Moves are the witness's step count; budget = moves + slack, at most 60.
"Adjustable" counts amplitude and full slots; "full" counts full slots and their mode-list sizes; "fixed" counts fixed
slots. "Pump" says whether the pump binds (below Σ L over the adjustable slots plus the fixed levels).

| Band | Rings | Slots | Adjustable | Full (modes) | Fixed | Limit | Pump | Crowns | Lids | Moves | Slack |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 8 | 1 | 1 | 0 | 0 | 1–2 | free | 1–2 | 0 | 1–3 | 4 |
| 2 | 8 | 2 | 2 | 0 | 0 | 2 | free | 2–3 | 0–1 | 2–5 | 3 |
| 3 | 8–12 | 2–3 | 2 | 1 (2–3) | 0–1 | 2 | free | 2–4 | 1–2 | 3–7 | 3 |
| 4 | 12 | 3 | 2–3 | 1–2 (2–4) | 0–1 | 2–3 | binds | 3–5 | 1–3 | 4–9 | 2 |
| 5 | 12–16 | 3–4 | 3 | 1–2 (2–5) | 0–1 | 2–3 | binds | 4–6 | 2–4 | 5–12 | 2 |

A slot's least step count from its start is at most ⌊|modes| / 2⌋ mode steps plus 2L level steps, so every band's
largest move count is reachable (band 1: 2L = 4 ≥ 3 at L 2; band 2: 4 + 4 ≥ 5; band 3: 1 + 4 + 4 = 9 ≥ 7; band 5:
3 adjustable slots of up to 2 + 6 = 8 steps each). With disjoint adjustable mode lists (at most 5 modes in all) the
largest space is 14 · 14 · 7 = 1,372 settings (two full slots of 2 modes and one amplitude slot at L 3), so every
search stays far inside the default work budget; the planning probe measured certificates of at most 537 entries
(research D6), far below 65,536.

### Ideas (clarification 3)

Two authored levels open each band: band 1 `oneCrown`, `lower`; band 2 `twoSlots`, `lid`; band 3 `modeDial`,
`fixedSlot`; band 4 `pumpBinds`, `trough`; band 5 `wideBasin`, `practice`. A `practice` level repeats its band's ideas
with a harder start. Idea use: `oneCrown` by every level; `lower` by a witness with a level −1 step; `twoSlots` by 2 or
more adjustable slots; `lid` by at least one lid; `modeDial` by a full slot; `fixedSlot` by a fixed slot; `pumpBinds`
by a pump below Σ L over the adjustable slots plus the fixed levels; `trough` by a crown whose high is below 0;
`wideBasin` by 16 rings or 4 slots. Every idea a band's shape can produce is introduced by that band's authored levels
or earlier ones, so a generated level uses an untaught idea only by a generator fault (rejected as `untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), rings, slots, adjustable and full slots
  with mode counts, fixed slots, limit, pump rule, crowns with half-widths, lids, `moves` (a range within 1 … 32) and
  `slack` (0 … 10); the values are the table above.
- **Authored level:** a fixed recipe (rings, limit, pump, slots with kinds, modes, target and start terms, crowns,
  lids), an `idea` tag and a `note`.
- **Catalog entry:** index, band, level, witness (target, steps, changed slots, raising count), contrast, idea tag
  (authored levels) and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose steps exceed its budget;
- a level with more than one raising setting, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key;
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not rise.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; measured in planning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** rings, slots, adjustable, full and mode counts, fixed slots, limit, pump rule, crowns and
  half-widths, lids, move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.
- **Band assembly (VisualCoreSimulation):** band index and counts, authored check, candidate closure; ordered values
  and rejection totals or a typed refusal.

## Success Criteria *(mandatory)*

- **SC-R03G0703-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0703-002**: 100% of levels have exactly one raising setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with the public judgement agree on every level of at most
  4,096 settings.
- **SC-R03G0703-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels, and a slot-order
  twin of a catalog level is refused as a duplicate.
- **SC-R03G0703-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0703-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0703-006**: Within each band the generated levels' step counts never decrease, and the band median of steps
  rises strictly from band 1 to band 5.
- **SC-R03G0703-007**: At least 6 invalid inputs are refused with `r3-g07.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0703-008**: The host and simulator tests pass; the CI job runs them; the five earlier games' curricula
  recompile byte-identically through the shared assembly; the API baseline changes only by the shared assembly; the
  reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `BesselFountainReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G07-04 renders levels; later features show the catalog, teaching notes
  and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 2,000,000 per candidate; certificates
  at most 65,536 entries; levels within the ranges of R03-G07-01 (R 8, 12 or 16, 1 … 4 slots, L 1 … 3, P 1 … 12,
  1 … R + 1 crowns, 0 … 8 lids, budget 1 … 60), at most 1,372 settings by the band table.

## Counterexamples (real cases the compiler must catch)

1. **A basin with two raising settings by cancellation.** A band-2 basin whose two amplitude slots share mode 2 and
   whose target is (2, +1), (2, −1) has the profile of the resting basin, and (2, +2), (2, −2) has it too; every
   crown passes or fails for all of them alike, so hints would call the player's raised fountain wrong. The solver's
   count shows the second setting, the repair finds no ring that separates it, and the candidate is rejected as
   `ambiguous`.
2. **A slot-order twin.** Listing the same two emitters in the other order gives a new fingerprint but the same basin.
   A duplicate check on fingerprints alone would accept the twin; the geometry key, over the slots sorted, rejects it.
3. **A generated basin easier than the tutorial before it.** A random start may sit one level step from the target in
   band 4. The band's move range rejects it, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `BesselFountainCore` already holds a level catalog or compiler. It does not: R03-G07-01
has test fixtures and R03-G07-02 a solver with small test levels (checked 2026-12-06). This feature never adds a second
solver, a second judgement or a second catalog format beside R03-F07's records, uses the shared band filler,
curriculum text and envelope instead of copies, and the lifted assembly replaces, never sits beside, the private
copies it comes from.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The curriculum tests of Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and Ripple
  Clockwork pass with their stored resources unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift`: the lifted band assembly, with its
  tests in `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumBandAssemblyTests.swift`.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainCompiler.swift`: band shapes, the seeded generator,
  the uniqueness repair, the geometry key and the acceptance checks.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainCurriculum.swift`: the manifest, the authored levels
  and the catalog with its digest.
- `Packages/ExperiencesRound03/BesselFountain/Core/Resources/BesselFountainCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainCompilerTests.swift` and
  `BesselFountainCurriculumTests.swift`.
- `Packages/ExperiencesRound03/{GradientLocksmith,ColorAlchemySpires,HarmonicArchipelago,PrismSymphony,
  RippleClockwork}/Core/*Compiler.swift`: modify (adopt the lifted assembly).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `BesselFountainCore`).
- A planning probe test in `Packages/ExperiencesRound03/BesselFountain/CoreTests/` (as Gradient Locksmith's).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the six earlier games do.
- Uniqueness means one raising setting within the pump in the whole space (not only at the fewest steps): the solver
  counts the whole space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, certificate size and repair rounds per band and may narrow the
  ranges by the fallback order of clarification 2 (never widen them).
- The math foundation's "u(t) = Σ A_i sin(ω_i t + φ_i)" is the renderer's time animation of the static crest; the
  rules judge the integer profile of R03-G07-01, so phases and time add no rule here.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
