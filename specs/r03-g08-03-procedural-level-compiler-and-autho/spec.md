# Feature Specification: R03-G08-03 — Phase Prism: procedural level compiler and authored curriculum

**Feature Branch**: `r03-g08-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`)

**Created**: 2026-12-10

**Status**: Draft

**Ledger gate**: R03-G08-03 (migration ledger, game feature of experience R03-G08) · FR-R03G0803-###,
SC-R03G0803-###, T-R03G0803-###

**Input**: the archived R03-G08-03 `/speckit-specify` prompt (round3.md) with the canonical overrides of the
invocation. Feature contract: "Implement seeded generation, difficulty bands, uniqueness/reachability checks and 96-
or 100-level complete catalog." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios
and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PhasePrismCore` in `Packages/ExperiencesRound03` and adds no app
  target, bundle identifier, scheme or store listing. The experience `r03-g08.phase-prism` is premium; entitlement
  comes from the shared purchase controller, and nothing in this feature touches it.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Prior completions (traceability to the 2 earlier features of this game):**
  - R03-G08-01 (pass): `PhasePrismLevel` (a crystal of 2 … 6 lanes and 1 … 8 layers; 1 … 24 chambers joining lanes
    l and l + 1 in one layer, each with an arm 0 … 3, a start phase dial 0 … 3 and an adjustable flag, no two chambers
    of one layer sharing a lane, at most 8 adjustable; 1 … 3 packets with a source lane, a start harmonic, a sorted
    allowed list within 1 … 4 and 1 … 8 beads in strictly increasing layer; 0 … 12 traps on no bead; budget 1 … 60;
    at most 1,000,000 settings; the `certifiedImpossible` flag; canonical stored form and fingerprint),
    `PhasePrismCrystal` (the seen phase (h · arm + dial) mod 4, the exact readout of every facet through the shared
    `QuarterTurnOptics` with intensities over 4^k, the judgement `solved`, `beadDim`, `trapLit` or `impossible`, the
    sound prefix form, variables, domains, `stepped` and `dialSteps`), `PhasePrismPlay` (dial turns of 1 move, undo,
    redo, restart, commit) and `PhasePrismPuzzle` (shared puzzle contract).
  - R03-G08-02 (pass 2026-12-10): `PhasePrismSolver` (the adjustable variables searched by the shared `ProductSearch`
    with the prefix judgement; the solving setting of fewest dial turns with its turns, the count of solving
    settings over the whole space, a contrast, a work budget of 4,000,000 nodes and a refutation certificate of at most
    65,536 entries), the board rule `PhasePrismPuzzle.isBoard`, and `PhasePrismReplay` (digest, actions, witness and
    certificate checks).
- **Shared features reused (never forked):** R03-F07 (`LevelManifest` seeds, `LevelVarietyPlanner` with
  `planCurriculum`); R02-F23 (`PuzzleValidator`); `CurriculumBandAssembly` (R03-G07-03), `CurriculumBandFiller`,
  `CurriculumRejection`, `StoredJSONValue`, `CurriculumText` and `CurriculumDocument`; `CanonicalJSON`;
  VisualCoreMath (`SeededRandom`, `SeedDerivation`, `StableHash`, `RingTurns`, `QuarterTurnOptics`).
- **Reuse (owner ruling 2026-12-03):** the band assembly is already shared (six compilers call
  `CurriculumBandAssembly.assemble`; checked 2026-12-10), so Phase Prism calls it and copies nothing. The acceptance
  verdict that every round-three compiler repeats (solve; refuse `trivial`, `unsolvable`, `undecided`; refuse a missing
  certificate, a count above 1, a different target, moves outside the band, moves plus slack above 60, no contrast and
  a witness that does not replay) would be its eighth copy; it is lifted into VisualCoreSimulation as a proposal
  (clarification 5 and the second session), and every earlier compiler whose order it reproduces adopts it with its
  stored curriculum byte-identical.
- **Procedural art acceptance:** this feature produces level data only. The screenshots captured from the GL renderer
  that prove the code-only art of these levels (interference beads lighting along crystal facets, analytic
  oscillators, Fourier curve meshes, interference heightfields and emissive colour) belong to R03-G08-04 (hero
  renderer), which renders levels of this curriculum; no mock-up or screenshot is claimed here.

## Clarifications

### Session 2026-12-10 (specify; decisions recorded autonomously)

These were answered under the owner's standing delegation. Facts were checked read-only at commit 291a63aba and on a
short model of the committed light rule: a coupler of phase q = i^p acts as M(q) with M(q₁)M(q₂) = M(q₁q₂), so two
chambers stacked on one lane pair act only through the sum of their seen phases; phases 1 and 3 give the same
intensities after a single coupler; a chamber on lanes that receive no light never changes any facet; and a harmonic
dial whose allowed harmonics see the same phase (h · arm mod 4) in every chamber its light reaches cannot be told
apart. The prompt's input-model, camera, gesture, geometry, normal and shading choices do not arise in a data-only
feature; they belong to R03-G08-04 and later. D3 resource caps do not arise (no device work before
ImplementationLock-100).

- Q: Does the app compile the catalog at launch or load a stored one? → A: A stored one.
  - The compiler runs in the test target; its output is a JSON resource of `PhasePrismCore`
    (`PhasePrismCurriculum.json`, schema 1, through the shared `CurriculumDocument`, sorted keys, LF). The app decodes
    it, checks the schema and the digest, and refuses a mismatch with `r3-g08.curriculum`. A host test recompiles
    from the manifest, one band per test case, and requires byte equality with the resource.
  - **Rejected:** compiling at launch (solver work on a phone); levels as Swift literals (slow type checking on CI).
- Q: How is a level generated? → A: From a hidden target setting, by the rules below and the "Band shapes" table.
  - Lanes, layers, the chambers (layer by layer, lanes drawn without overlap), arms (0 in bands 1–2), adjustable
    flags, fixed phases, packets with sources and allowed lists, and a hidden target (every adjustable phase and
    harmonic) are drawn within the band's shape.
  - **Twin exclusion at draw time:** every adjustable chamber must receive light from at least one packet at the
    target (a nonzero amplitude on one of its lanes just above it), no two adjustable chambers may stand on the same
    lane pair in consecutive layers, no adjustable chamber may lie below the deepest bead or trap (nothing would
    judge it), and an adjustable harmonic dial needs a fixed chamber with an odd arm that receives its light (arm 1
    or 3 gives a distinct seen phase for each of 1 … 4, and a fixed dial cannot cancel the change, whereas an
    adjustable dial can always turn by −Δh · arm and restore every seen phase). A draw that breaks a rule is redrawn;
    after 64 failed draws the attempt is rejected as `noCandidate`.
  - Beads: per packet, the facets of full intensity at the target (numerator 4^k) are listed by layer; the bead count
    is drawn from the band's range and the beads from distinct layers, always including the deepest full facet.
    A packet with no full facet below its first chamber, or fewer beads than the band's minimum, redraws the crystal
    (at most 64 draws, then `noCandidate`).
  - Traps: drawn from the facets dark for every packet at the target (numerator 0), on no bead, count from the
    band's range.
  - The start is the target turned by drawn offsets (at most 64 draws): every adjustable phase by −2 … 2 and every
    adjustable harmonic by −⌊|allowed| / 2⌋ … ⌊|allowed| / 2⌋ positions on its list. A draw equal to the target or
    that already solves is skipped; the first whose `dialSteps` to the target lies in the band's move range is the
    start; none: `noCandidate`.
  - **Uniqueness repair:** while the solver reports more than one solving setting, the first solving setting other
    than the target in `witness.certificate.solutions` (odometer order) is the competitor. Facets are scanned in
    (packet, layer, lane) order for the first where the competitor's numerator differs from the target's: when the
    target is full there and the packet has no bead in that layer, a bead is added; when every packet leaves it dark at
    the target and it is on no bead, a trap is added; otherwise the scan goes on. At most 16 rounds and the level
    limits (8 beads per packet, 12 traps). A candidate still ambiguous, one with no separating facet, or one that would
    exceed a limit is rejected as `ambiguous`; one without a listed competitor (certificate nil) as `uncertified`.
  - **Fallback (planning probe):** if a band's `undecided`, `uncertified` or `ambiguous` rejections keep it from
    filling within its attempts, the probe narrows that band in this order: fewer adjustable chambers, fewer layers,
    fewer lanes; the narrowed values are recorded in research and the table here. No band is ever widened beyond the
    R03-G08-01 limits.
  - **Rejected:** beads drawn independently of a target (most draws are unsolvable and teach nothing); fully random
    phases with repair only (stacked and dark dials make most candidates ambiguous).
- Q: Which levels are authored, and what does each idea mean? → A: 10 authored levels, the first 2 of each band, with
  the ideas of the "Ideas" section below.
  - An authored level is a fixed recipe (lanes, layers, chambers, packets with allowed lists, target phases and
    harmonics, start phases and harmonics, beads, traps) and a note of at most 80 characters. Authored levels pass
    every check; a failing one refuses the whole compilation.
  - **Rejected:** generated levels only (ideas would appear at random); more than 2 authored levels per band.
- Q: How are levels ordered, and what do the digest and the geometry key cover? → A: In each band the 2 authored
  levels come first in their written order, then the 18 generated levels sorted by moves, then fingerprint. Level ids
  are `pp-001` … `pp-100` (`CurriculumText.levelID(prefix: "pp", index:)`).
  - The digest is `CurriculumText.catalogDigest` over the catalog id and one line per level:
    `<fingerprint> <moves> <phases> <harmonics>`, the target's phases and harmonics each joined by ","
    (`CurriculumText.joined`).
  - The geometry key is the `CanonicalJSON` fingerprint of the level without id and budget, chambers sorted by
    (layer, lane), packets sorted by their canonical encoding and traps sorted, taken as the smaller of the keys of the
    level and of its lane mirror (lane l → lanes − 1 − l, a chamber on l → lanes − 2 − l). The coupler is symmetric in
    its two lanes, so the mirror is the same puzzle; listing chambers, packets or traps in another order is too.
  - **Fallback path:** a band that cannot be filled fails compilation in the test; the stored resource is never
    replaced by a partial catalog, and the app only loads the verified resource.
- Q: What is lifted into VisualCore? → A: The acceptance verdict, as a proposal.
  - A game-free `CurriculumAcceptance` in VisualCoreSimulation (name fixed in planning): given a summary of a solver
    result (kind, solution count, certificate present, target equal to the hidden one, move count, contrast present)
    with the band's move range, slack and the largest budget, and a replay closure, it returns nil or the
    `CurriculumRejection` of the first failed check in the fixed order of the reuse note above.
  - Phase Prism uses it; the adopters and the two games that keep their own chains are fixed in the second session
    below.
  - **Rejected:** a generic compiler (each game's recipe, witness and errors differ); an eighth copy of the verdict.

### Session 2026-12-10 (clarify, second pass; resolved autonomously from the committed code)

The actual public API this feature builds on, read from the committed source (commit e66ad212a):

- `PhasePrismSolver.solve(_ level: PhasePrismLevel, start: PrismSetting? = nil, budget: Int = defaultBudget)
  throws(PrismSolverError) -> PrismSolverResult`; `defaultBudget` 4,000,000, `maxBudget` 100,000,000,
  `certificateLimit` 65,536. `PrismSolverResult` is `.solved(PrismWitness)`, `.trivial(PrismWitness)`,
  `.unsolvable(work:certificate: ProductRefutation?)` or `.undecided(work:)`. `PrismWitness` carries `target:
  PrismSetting`, `moves: [PrismMove]`, `changedVariables`, `solutionCount`, `work`, `contrast: PrismContrast?`,
  `certificate: ProductRefutation?` (its `solutions` list every solving setting as domain-index vectors in
  `PhasePrismCrystal.variables` order) and `contradictsFlag`, with `moveCount` and `isUnique`.
- `PhasePrismCrystal.readout(_:_:packet:) -> OpticsReadout` (`numerator(layer:lane:)` over `denominator(layer:)` =
  4^layer), `judge`, `physicalJudge`, `variables`, `domain`, `setting(_:values:) -> PrismSetting?`, `stepped`,
  `dialSteps(_:from:to:) -> Int?`; `PhasePrismPuzzle(level:)` with `moves(in:)`, `apply(_:to:)`, `isSolved(_:)` and
  `isBoard(_:)`; `PhasePrismReplay.digest(_:actions:)`, `actions(for:)`, `verify(_:witness:) -> Bool`,
  `verifyCertificate(_:_:) throws(RefutationError) -> Int` and `pipelineParts(_:)`.
- `CurriculumBandAssembly.assemble(band:shapeCount:perBand:authored:authoredCount:attempts:seed:as:check:candidate:)
  throws(Failure) -> CurriculumBandAssembled<Value>` (authored values first, then the filler's, with the rejection
  totals); `CurriculumBandFiller` with `CurriculumCandidate(value:order:fingerprint:key:)` and
  `CurriculumRejection(reason:)`; `CurriculumDocument<Entry>(schema:id:seed:entries:rejections:digest:)` with
  `encoded(using:)` and `decoded(_:schema:)`; `CurriculumText.seedHex`, `joined`, `catalogDigest(id:lines:)` and
  `levelID(prefix:index:)`; `LevelVarietyPlanner.planCurriculum(_:seed:bands:perBand:) -> [LevelVariety]`.
- The acceptance chains after the solve, read from the seven earlier compilers: Color Alchemy Spires, Harmonic
  Archipelago and Prism Symphony refuse trivial, unsolvable, undecided, uncertified, ambiguous, outOfBand, overBudget,
  noContrast, unverified in that order; Gradient Locksmith and Bessel Fountain insert targetFails after ambiguous;
  Ripple Clockwork omits uncertified and uses its own rejection type; Harmonic Helix checks targetFails last.

- Q: What exactly is the lifted acceptance verdict, and who adopts it? → A: One game-free function in
  VisualCoreSimulation, `CurriculumAcceptance.verdict(kind:certified:unique:targetMatches:moves:range:slack:
  largestBudget:hasContrast:replays:) -> CurriculumRejection?` (proposal; final names fixed in planning).
  - `kind` is one of solved, trivial, unsolvable, undecided; `certified` and `targetMatches` are optional, nil skipping
    that check; `replays` is a closure run last. Order: trivial, unsolvable, undecided, uncertified, ambiguous,
    targetFails, outOfBand, overBudget (moves + slack above the largest budget), noContrast, unverified.
  - Adopters: Phase Prism (every check), Color Alchemy Spires, Harmonic Archipelago and Prism Symphony (target check
    skipped), Gradient Locksmith and Bessel Fountain (every check). Ripple Clockwork (no certificate check, own
    rejection type) and Harmonic Helix (target check last) keep their chains; the planning reuse audit records why.
    Every adopter's stored curriculum, digest and pinned test values stay byte-identical.
  - **Rejected:** forcing Ripple Clockwork and Harmonic Helix into one order (their rejection totals in the stored
    resources would change); a verdict that calls the solver itself (each game's solver and witness types differ).
- Q: How are facet intensities read for beads, traps and the repair? → A: Through `PhasePrismCrystal.readout` per
  packet at the target (and at the competitor): a facet is full when `numerator(layer:lane:)` equals
  `denominator(layer:)`, dark when it is 0. Light "received" by a chamber in layer k means a nonzero numerator in
  layer k − 1 on one of its two lanes for some packet (layer 0: the packet's source lane).
  - **Rejected:** a second propagation in the compiler (it would duplicate the committed optics).
- Q: How is the stored witness written, and what is a catalog entry's form? → A: As in Bessel Fountain: the level in
  its canonical stored form, the witness as the target's phases and harmonics plus its turns as (variable, direction)
  pairs, changed variables, solution count, the contrast as its turn and its judgement's `canonicalText`, the idea
  tag (authored levels only), the variety record and the band and index. Decoding re-checks each level through
  `PhasePrismLevel.decode` and refuses anything else with `r3-g08.curriculum`.
  - **Rejected:** storing the certificate (up to 65,536 entries per level; the test recomputes it).
- Q: Which variety record does each level carry? → A: `LevelVarietyPlanner.planCurriculum` with a Phase Prism variety
  spec of its own (palette and look axes chosen in planning, rules untouched), one record per level index, as the
  earlier games do; the renderer reads it in R03-G08-04.
- Q: What are the camera, gesture, geometry, normal, shading and D3 resource choices? → A: None arise here: this
  feature produces level data only. They belong to R03-G08-04 (hero renderer) and later features; D3 waits for
  ImplementationLock-100.

## Product meaning

A player of Phase Prism meets 100 crystals in a fixed order. Light packets enter at the top of a lane, every chamber
splits, passes or swaps them by the phase it shows to their harmonic, and a crystal is solved when every packet lights
its beads at full brightness and no packet lights a trap. The first crystals teach one idea at a time: one chamber
before one bead, turning a dial back, a trap and a chamber that never turns, a harmonic dial and arm lengths, two
packets sharing chambers, then wide crystals of six lanes or three packets. Every crystal solves within its move
budget, has exactly one solving setting, and differs from every other crystal even when mirrored or listed in another
order. The same catalog appears on every device because it is compiled from a fixed seed and checked against a pinned
digest.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A complete, ordered catalog of 100 crystals (Priority: P1)

The player opens Phase Prism and finds 100 crystals in 5 bands of 20, from one chamber above one bead to wide
crystals with harmonic dials, fixed chambers, traps and several packets. Each crystal solves within its budget.

**Why this priority**: without a catalog there is nothing to play; the renderer, interaction and progression features
consume it.

**Independent Test**: load the catalog and check that it has 100 levels in band order, that each level is valid, and
that its stored witness replays to `solved` within the level's budget.

**Acceptance Scenarios**:

1. **Given** the curriculum manifest, **When** the catalog is compiled, **Then** it holds exactly 100 levels, bands
   1–5 with 20 each, in band order.
2. **Given** any catalog level, **When** its stored witness is checked with `PhasePrismReplay.verify` and its turns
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

### User Story 3 - Each crystal is unique, proven and fair (Priority: P1)

Every catalog level has exactly one solving setting in the whole space of its adjustable dials, proven by the
solver's refutation certificate and re-checked from the level alone; a contrasting wrong turn that the crystal judges;
and a move count within its band's range. No two levels share a fingerprint or a geometry key.

**Why this priority**: an ambiguous or trivial crystal breaks hints and teaching; duplicates waste the catalog.

**Independent Test**: for every level, re-run the solver, re-check its certificate with
`PhasePrismReplay.verifyCertificate` (count 1), and compare fingerprints and geometry keys pairwise.

**Acceptance Scenarios**:

1. **Given** a catalog level, **When** the solver runs, **Then** the result is `solved` (never `trivial`,
   `unsolvable` or `undecided`) with a solution count of 1, a certificate, a contrast and moves in the band's range.
2. **Given** the 100 levels, **When** their fingerprints and geometry keys are compared, **Then** all are distinct.

---

### User Story 4 - An authored teaching sequence (Priority: P2)

Each band opens with 2 authored crystals written as fixed recipes by the curriculum author, which introduce that
band's ideas, each with a one-line teaching note. Generated crystals fill the rest and use only ideas already taught.

**Why this priority**: teaching order matters for a premium game; generated crystals alone would introduce ideas at
random.

**Independent Test**: check that the first 2 levels of each band are the authored ones with their idea tags, and that
no level uses an idea before the level that introduces it.

**Acceptance Scenarios**:

1. **Given** the catalog, **When** the first 2 levels of each band are read, **Then** they are the authored levels in
   their written order, each with its idea tag and note.
2. **Given** any level, **When** its ideas are listed, **Then** each was introduced at or before that level.

---

### User Story 5 - Refusals, reports and the shared acceptance verdict (Priority: P2)

A curriculum author who writes a bad manifest or authored level gets a typed refusal naming the first bad value. A
band that cannot be filled within its attempt limit fails with a report of rejection counts by reason. The acceptance
verdict repeated in the earlier compilers is shared, and the earlier stored catalogs stay unchanged.

**Why this priority**: the compiler must fail closed, and an eighth copy of the same verdict would violate the reuse
ruling.

**Independent Test**: feed at least 6 invalid inputs and one unfillable band and check each refusal's reason code and
the rejection counts; recompile every adopting game's curriculum through the shared verdict and compare bytes and
digests with its stored resource.

**Acceptance Scenarios**:

1. **Given** a manifest whose band count is not 5, **When** compiled, **Then** it is refused with `r3-g08.curriculum`.
2. **Given** a band whose attempt limit is too small to fill it, **When** compiled, **Then** compilation fails with
   the band index and the rejection counts by reason; no partial catalog is returned.
3. **Given** the curricula of the adopting games, **When** they are recompiled through the shared verdict, **Then**
   their bytes and pinned digests equal the stored resources.

---

### Edge Cases

- **A candidate whose start already solves:** rejected as `trivial`.
- **A candidate the solver cannot decide within the work budget:** rejected as `undecided`, never accepted.
- **Two adjustable chambers stacked on one lane pair:** only the sum of their phases acts on the light; settings with
  the same sum and the same intermediate intensities solve alike, so the draw excludes them and the repair rejects any
  that remain as `ambiguous`.
- **A dark dial:** an adjustable chamber whose lanes receive no light at the target changes no facet; excluded at draw
  time.
- **A harmonic twin:** an adjustable dial can cancel a harmonic change (seen phase h · arm + dial), and allowed
  harmonics 1 and 3 behind even arms see the same phases; excluded at draw time (a fixed chamber with an odd arm must
  receive the dial's light).
- **A candidate with more than one solving setting after the repair rounds:** rejected as `ambiguous`.
- **A candidate whose certificate would exceed 65,536 entries:** rejected as `uncertified`; uniqueness is never
  accepted without a certificate.
- **A candidate whose move count is outside the band's range:** rejected as `outOfBand`; one whose moves plus the
  band's slack exceed 60: `overBudget`.
- **A candidate equal to an earlier level (fingerprint or geometry key, mirror included):** rejected as `duplicate`.
- **A generated candidate that uses an idea not introduced by its band:** rejected as `untaught`.
- **A candidate with no contrast:** rejected as `noContrast` (every accepted single turn from the target still
  solves).
- **A candidate the level refuses, or whose hidden target does not solve:** rejected as `invalidLevel` or
  `targetFails`; `unverified` when the witness does not replay.
- **A packet with no full-intensity facet:** no bead can be drawn; the crystal is redrawn, and after 64 failed draws
  the attempt is `noCandidate`.
- **An authored level that fails any check:** compilation is refused; authored levels are never skipped.
- **Seed 0 or the largest seed:** valid; seeds are full 64-bit values.
- **An authored level outside its band's move range:** allowed; authored levels are checked against moves 1 … 60
  with their own slack.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0803-001**: The curriculum MUST hold exactly 100 levels in 5 bands of 20, in band order (proposal: the
  contract allows 96 or 100; 100 gives every band 20 levels).
- **FR-R03G0803-002**: Compilation MUST be a pure, deterministic function of the manifest (id, seed, bands) and the
  authored levels, with no clock, no system random source and no file input.
- **FR-R03G0803-003**: Each band MUST state its shape: lanes, layers, packets, harmonic dials with their list sizes,
  adjustable and fixed chambers, arms, beads per packet, traps, move range and budget slack, as in the band table and
  the rules of clarification 2.
- **FR-R03G0803-004**: A generated level MUST be built from a hidden target setting: the crystal and the target are
  drawn under the twin exclusion; beads are drawn from the target's full facets and traps from its dark facets; and
  the start is the target turned by drawn offsets at a move count in the band's range.
- **FR-R03G0803-005**: Every catalog level MUST be accepted only when the R03-G08-02 solver returns `solved` within
  its work budget, with the hidden target as its target, moves in the band's range and at most the level's budget, a
  contrast, and a stored witness that `PhasePrismReplay.verify` accepts.
- **FR-R03G0803-006**: Every catalog level MUST have exactly one solving setting in the whole space, proven by the
  solver's refutation certificate, which `PhasePrismReplay.verifyCertificate` re-checks to a count of 1;
  `PuzzleValidator.certify` and a brute force with the public judgement MUST agree on the levels small enough for a
  short test (at most 4,096 settings).
- **FR-R03G0803-007**: No two catalog levels MAY share a fingerprint or a geometry key (clarification 4).
- **FR-R03G0803-008**: The first 2 levels of each band (10 in all) MUST be authored teaching levels, each with an idea
  tag and a note of at most 80 characters. No level MAY use an idea before the level that introduces it; idea use is
  defined below.
- **FR-R03G0803-009**: Each band MUST bound its attempts (at most 10,000 per level). A band that cannot be filled MUST
  fail with its index and rejection counts by reason, and no partial catalog is returned.
- **FR-R03G0803-010**: The catalog MUST have a digest over its catalog id and one line per level (fingerprint, move
  count, target phases and harmonics), pinned in tests. The catalog is stored as a JSON resource (schema 1) through the
  shared `CurriculumDocument` that a host test recompiles byte for byte; the app loads only a resource whose schema
  and digest check.
- **FR-R03G0803-011**: Each level MUST carry a variety record from R03-F07's `LevelVarietyPlanner` so the renderer can
  vary its look without changing the rules.
- **FR-R03G0803-012**: Invalid manifests and authored levels MUST be refused with a typed error
  (`r3-g08.curriculum`) naming the first bad value. Band assembly MUST use the shared `CurriculumBandAssembly` and
  `CurriculumBandFiller`, the text helpers the shared `CurriculumText` and the envelope the shared
  `CurriculumDocument`; the acceptance verdict (clarification 5) MUST be lifted into VisualCoreSimulation with `///`
  docs, API baseline and tests, and adopted by every earlier compiler of identical order with its stored curriculum
  and digest byte-identical. The R03-G08-01 and R03-G08-02 code keeps its behaviour; new game code goes into new files
  of `PhasePrismCore`.

### Band shapes (clarification 2; the planning probe may only narrow them)

Every level keeps the ranges of R03-G08-01. Moves are the witness's turn count; budget = moves + slack, at most 60.
"Dials" counts adjustable packets with the size of their allowed lists; "Adj." and "Fixed" count chambers; "Arms" is
the arm range of every chamber.

| Band | Lanes | Layers | Packets | Dials (harmonics) | Adj. | Fixed | Arms | Beads per packet | Traps | Moves | Slack |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2–3 | 2–3 | 1 | 0 | 1–2 | 0 | 0 | 1–2 | 0 | 1–2 | 4 |
| 2 | 3–4 | 3–4 | 1 | 0 | 2–3 | 0–2 | 0 | 1–3 | 1–2 | 3–5 | 3 |
| 3 | 3–4 | 4–5 | 1 | 1 (2–3) | 2–4 | 0–2 | 0–3 | 2–3 | 1–3 | 3–7 | 3 |
| 4 | 4–5 | 5–6 | 2 | 0–1 (2–3) | 3–5 | 1–3 | 0–3 | 2–3 | 2–4 | 4–9 | 2 |
| 5 | 5–6 | 6–8 | 2–3 | 1–2 (2–4) | 4–5 | 1–4 | 0–3 | 2–4 | 3–6 | 5–12 | 2 |

Planning narrowed three cells (research D6): band 1 moves 1–3 → 1–2 and band 2 moves 2–5 → 3–5, so the band
medians rise strictly, and band 5 adjustable chambers 4–6 → 4–5, which quarters its largest space and certificate.
A phase dial costs at most 2 turns and a harmonic dial at most ⌊|allowed| / 2⌋, so every band's largest move count is
reachable (band 1: 2 dials · 2 = 4 ≥ 2; band 3: 4 · 2 + 1 = 9 ≥ 7; band 5: 5 · 2 + 2 · 2 = 14 ≥ 12). The largest space
is 4⁵ · 4 · 4 = 16,384 settings (band 5), far inside the 1,000,000 of the level rule and the solver's 4,000,000-node
budget; the probe's largest certificate held 12,288 entries, below 65,536.

### Ideas (clarification 3)

Two authored levels open each band: band 1 `beads`, `turnBack`; band 2 `trap`, `fixedChamber`; band 3
`harmonicDial`, `arm`; band 4 `twoPackets`, `sharedChamber`; band 5 `wideCrystal`, `practice`. A `practice` level
repeats its band's ideas with a harder start. Idea use: `beads` by every level; `turnBack` by a witness with a −1 turn;
`trap` by at least one trap; `fixedChamber` by a fixed chamber; `harmonicDial` by an adjustable packet; `arm` by a
chamber with an arm other than 0; `twoPackets` by 2 or more packets; `sharedChamber` by a chamber that receives light
from two packets at the target; `wideCrystal` by 6 lanes, 7 or more layers or 3 packets. Every idea a band's shape can
produce is introduced by that band's authored levels or earlier ones, so a generated level uses an untaught idea only
by a generator fault (rejected as `untaught`).

### Input schema (proposal)

- **Manifest:** `id` (lowercase slug), `seed` (UInt64), `bands` (5 entries), `authored` (10 recipes).
- **Band:** `name`, `count` (20), `authored` (2), `attempts` (1 … 10,000), lanes, layers, packets, dials with list
  sizes, adjustable and fixed chambers, arms, beads per packet, traps, `moves` (a range within 1 … 32) and `slack`
  (0 … 10); the values are the table above.
- **Authored level:** a fixed recipe (lanes, layers, chambers, packets with allowed lists, target and start phases and
  harmonics, beads, traps), an `idea` tag and a `note`.
- **Catalog entry:** index, band, level, witness (target, turns, changed variables, solution count), contrast, idea
  tag (authored levels) and variety.

Impossible states, each refused or never produced:

- a catalog with fewer or more than 100 levels;
- a level whose witness does not verify, or whose moves exceed its budget;
- a level with more than one solving setting, or whose uniqueness has no certificate;
- two levels with the same fingerprint or geometry key (mirror included);
- a level that uses an idea before its introduction;
- a level marked `certifiedImpossible`, or one whose hidden target does not solve.

### Nonfunctional guardrails

- Pure logic, deterministic, `Sendable` values; integers only; no clock or system random source.
- Each test class runs under 30 s on the host (measured, not asserted on CI); solver work is counted, never timed.
- The stored resource is decoded once and stays under 1 MB (proposal; measured in planning).

### Key Entities

- **Curriculum manifest:** id, seed, bands, authored recipes.
- **Band shape:** lanes, layers, packets, dials and list sizes, adjustable and fixed chambers, arms, beads, traps,
  move range, slack, attempts.
- **Authored level:** recipe, idea tag, note.
- **Catalog:** id, entries, rejection totals, digest.
- **Catalog entry:** index, band, level, witness, contrast, idea, variety.
- **Acceptance verdict (VisualCoreSimulation):** a solver-result summary, move range, slack, largest budget and replay
  check; nil or the first rejection.

## Success Criteria *(mandatory)*

- **SC-R03G0803-001**: The catalog holds 100 levels, 20 per band, and 100% of witnesses verify within their level's
  budget.
- **SC-R03G0803-002**: 100% of levels have exactly one solving setting, each proven by a certificate re-checked to a
  count of 1; `PuzzleValidator.certify` and a brute force with the public judgement agree on every level of at most
  4,096 settings.
- **SC-R03G0803-003**: 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 levels, and both a
  reordered twin and a lane-mirror twin of a catalog level are refused as duplicates.
- **SC-R03G0803-004**: The catalog digest matches a pinned value on 3 of 3 platforms (host, iOS 27.2, iOS 26.5), and
  compiling twice gives identical bytes.
- **SC-R03G0803-005**: The first 2 levels of each band are its authored levels in order; 0 levels use an idea before
  its introduction.
- **SC-R03G0803-006**: Within each band the generated levels' move counts never decrease, and the median move count
  of each band's 18 generated levels rises strictly from band 1 to band 5.
- **SC-R03G0803-007**: At least 6 invalid inputs are refused with `r3-g08.curriculum`, and 1 unfillable band fails
  with its index and rejection counts.
- **SC-R03G0803-008**: The host and simulator tests pass; the CI job runs them; every adopting game's curriculum
  recompiles byte-identically through the shared verdict; the API baseline changes only by the shared verdict; the
  reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the catalog is a pure function of the manifest and authored levels; its digest is pinned on 3
  platforms. Each level's witness replays through `PhasePrismReplay`.
- **Invalid input:** a bad manifest or authored level is refused with a typed error before any generation.
- **UI behaviour:** none in this feature. R03-G08-04 renders levels; later features show the catalog, teaching notes
  and progress.
- **Limits:** 100 levels; at most 10,000 attempts per level; solver work budget 4,000,000 per candidate; certificates
  at most 65,536 entries; levels within the ranges of R03-G08-01 (2 … 6 lanes, 1 … 8 layers, 1 … 24 chambers with at
  most 8 adjustable, 1 … 3 packets, 1 … 8 beads per packet, 0 … 12 traps, budget 1 … 60), at most 16,384 settings by
  the band table.

## Counterexamples (real cases the compiler must catch)

Each was reproduced on a model of the committed light rule (2026-12-10); the compiler tests reproduce them with the
Swift solver.

1. **Two chambers stacked on one lane pair.** A 2-lane crystal with an adjustable chamber in layers 1 and 2 (arms
   2 and 0), one packet from lane 0 with allowed harmonics {1, 3} and a bead on lane 0 of layer 2 has 8 solving
   settings: every phase pair (p₁, p₂) with p₁ + p₂ ≡ 2 (mod 4), for either harmonic. The settings (1, 1) and (3, 3)
   light every facet identically (layer 1 shows 2 and 2 for both), so no bead or trap separates them; the twin
   exclusion refuses the draw, and a repair that met it would reject the candidate as `ambiguous`.
2. **A dark dial.** In a 4-lane crystal whose packet enters on lane 0, an adjustable chamber on lanes 2 and 3 in
   layer 1 receives no light; its 4 values solve alike, so the crystal has 4 times the solutions of the same crystal
   without it (16 in the probe). The draw refuses it.
3. **A lane-mirror twin.** Mirroring every lane of a catalog crystal gives a new fingerprint but the same puzzle (the
   coupler is symmetric in its two lanes; 285 of 285 random small crystals had the same solution count as their
   mirrors). A duplicate check on fingerprints alone would accept the twin; the geometry key, the smaller of the two
   keys, rejects it.

A fourth case is guarded by the band ranges: a generated band-4 crystal whose start lies one turn from its target is
rejected as `outOfBand`, so difficulty does not collapse.

## Rejection as a duplicate

The feature is rejected if `PhasePrismCore` already holds a level catalog or compiler. It does not: R03-G08-01 has test
fixtures and R03-G08-02 a solver with small test levels (checked 2026-12-10). This feature never adds a second solver,
a second judgement or a second catalog format beside R03-F07's records, uses the shared band assembly, filler,
curriculum text and envelope instead of copies, and the lifted verdict replaces, never sits beside, the private copies
it comes from in the adopting games.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the pinned catalog digest on both runtimes.
- The curriculum tests of every adopting game pass with their stored resources unchanged.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumAcceptance.swift`: the lifted acceptance verdict, with
  its tests in `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumAcceptanceTests.swift`.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCompiler.swift`: band shapes, the seeded generator, the twin
  exclusion, the uniqueness repair, the geometry key and the acceptance checks.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCurriculum.swift`: the manifest, the authored levels and the
  catalog with its digest.
- `Packages/ExperiencesRound03/PhasePrism/Core/Resources/PhasePrismCurriculum.json`: the stored catalog.
- `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCompilerTests.swift` and
  `PhasePrismCurriculumTests.swift`.
- `Packages/ExperiencesRound03/*/Core/*Compiler.swift` of the adopting games: modify (call the lifted verdict).
- `Packages/ExperiencesRound03/Package.swift`: modify (the resource of `PhasePrismCore`).
- A probe test in `Packages/ExperiencesRound03/PhasePrism/CoreTests/` that runs the compiler's generator per band
  (after the compiler; the planning probe ran on a model of the light rule, research D6).

## Assumptions

- 100 levels (not 96) are chosen; the contract allows either.
- The catalog is compiled in the test target and stored as a verified JSON resource, as the earlier games do.
- Uniqueness means one solving setting in the whole space (not only at the fewest turns): the solver counts the whole
  space and certifies it, so the stronger property costs no extra search.
- A short probe in planning measures solver work, certificate size and repair rounds per band and may narrow the
  ranges by the fallback order of clarification 2 (never widen them).
- The math foundation's "u(t) = Σ A_i sin(ω_i t + φ_i)" is the renderer's time animation of the light; the rules judge
  the exact integer readout of R03-G08-01, so time adds no rule here.
- Teaching notes are short English strings; localization follows the app's shared string handling later.
