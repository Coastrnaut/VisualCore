# Feature Specification: R03-F07 — Seeded generation, uniqueness and progression proof (Round 3)

**Feature Branch**: `r03-f07-seeded-generation-uniqueness-and-pr` (spec directory only; work stays on `main`)

**Created**: 2026-12-02

**Status**: Draft

**Ledger gate**: R03-F07 (migration ledger, shared round feature) · FR-R03F07-###, SC-R03F07-###, T-R03F07-###

**Input**: the archived R3-F07 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md) with the canonical
overrides of the invocation.

Canonical overrides:

- **Disposition (Auto-Creator.md section 13, row Rnn-F07): extend.** This feature builds seeded generation,
  uniqueness and progression proofs on top of R02-F23 (feature 223, puzzle contract, seed generation and solver
  certification) and R02-F24 (feature 224, procedural content, balancing and catalogs).
  - Both of those features placed the puzzle framework in VisualCoreSimulation rather than a new `VisualCorePuzzle`
    module. This feature extends the same module. Creating the proposed new module is rejected: it would split one
    framework across two modules.
- **Superseded source items:**
  - "no IAP": the one USD 1.99 non-consumable of UA-F08 is the only purchase.
  - A completed earlier device campaign as a prerequisite: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
- **Device-only items:** none. Generation, certification and progression are pure CPU work proven on the host and the
  simulators. **Owner-only:** none.
- **Who the users are:**
  - The engineer writing the 25 Round 3 games. Each game needs 100 levels that are machine-checked: solvable, with a
    proven shortest or unique solution, rising difficulty, and seeded visual variety. The engineer needs these from one
    shared pipeline rather than six private files per game, as Round 2 had.
  - The player, who gets levels that always have a solution and grow harder in a fair way.
- **Consumers named by the source:** Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires. Coverage: all 25 Round 3 games, in four families (Wave mathematics 12, Chromatic logic 7, Temporal
  puzzles 3, Crystal solids 3).
- **What exists today (read-only audit of 2026-12-02; signatures verified):**
  - **VisualCoreSimulation, puzzle contract (R02-F23):**
    - `PuzzleRules` (states and moves that are hashable and codable; `moves`, `apply`, `isSolved`).
    - `PuzzleLevel` (its identity is the SHA-256 of its canonical JSON; a solution of at most 4,096 moves; a uniqueness
      promise of `none`, `goal` or `solution`; a `FairnessBudget`; an optional seed).
    - `PuzzleValidator.certify` (replays the solution, then runs a breadth-first search that proves the shortest length
      and the uniqueness promise, giving a `PuzzleCertificate`).
    - `PuzzleGenerator.generate` (seeded retries).
  - **VisualCoreSimulation, catalogs (R02-F24):**
    - `PuzzleCatalogPlan` and `PuzzleCatalogStage`.
    - `PuzzleDifficulty` (shortest length, then states explored).
    - `ProgressionRule` (`.standard`: a drop of at most 1 and a jump of at most 3 between neighbours).
    - `PuzzleCatalogBuilder`.
    - `PuzzleCatalog` (with a digest).
    - `PuzzleCatalogChecker`.
  - **Seeding and hashing:** `SeededRandom`, `SeedDerivation`, `StableHash` and `ParameterHash`.
  - **Not present:**
    - A shared pipeline that chains each level from the previous one. All 25 Round 2 games do this in their own
      generator, so none of them uses `PuzzleCatalogBuilder`.
    - A shared witness file format and a shared test helper that checks or rewrites witness files.
    - A shared counterexample (alteration) proof.
    - Progression checks across bands.
    - Seeded visual-variety parameters per level.
- **Round 3 state models** (catalog `design.state_model`): all can be expressed as discrete states for breadth-first
  certification.
  - Wave mathematics quantizes frequency ratios and phases.
  - Chromatic logic uses hue indices in Z₁₂.
  - Temporal puzzles use integer ticks with hashed snapshots.
  - Crystal solids use exact integer half-spaces (R03-F03).

## Clarifications

### Session 2026-12-02

- Q: Where does the visual-variety helper live, given that VisualCoreParameters has no dependencies and seeds live in
  VisualCoreSimulation? → A: In VisualCoreSimulation (`LevelVariety.swift`), with a new dependency VisualCoreSimulation
  → VisualCoreParameters (a leaf module, so no cycle) to call `ParameterHash.of`. Rejected: putting it in
  VisualCoreParameters (it would need VisualCoreSimulation for `SeededRandom` and `SeedDerivation`, a heavier edge);
  hashing with `StableHash` instead (it would not be the parameter hash the games already record).
- Q: Where are witness files kept, and how is rewrite mode chosen? → A: Games keep them at
  `docs/games/<slug>/levels/NNN.witness.json` (the Round 2 pattern), canonical JSON with sorted keys, LF and one
  trailing newline. `WitnessFiles.check(directory:witnesses:rewrite:)` takes rewrite as an explicit argument (a game's
  test passes its environment switch); its own tests use a temporary directory, and the reference catalog's witnesses
  are compared in memory with a pinned digest. Rejected: a global environment variable read inside the library.
- Q: What exactly counts as "broken" for an alteration? → A: An alteration turns a level (and optionally its rules)
  into an altered level; it is broken when the altered level's certificate differs from the original's in verdict or in
  shortest length. The standard alterations are `dropLast` (the solution without its last move) and `replaceFirst` (the
  first move replaced by the first other legal move); games add start or rule alterations by name, and every level
  needs at least 3 applicable alterations. Rejected: "swap two moves" as a standard alteration (many puzzles have
  commuting moves, which would flag fair levels).
- Q: How is band difficulty compared? → A: By the mean shortest solution length per band, compared exactly as
  integers (sumᵢ · countⱼ against sumⱼ · countᵢ); band means never decrease and the last band's is strictly above the
  first's; the existing `ProgressionRule.standard` applies to the whole sequence. Rejected: comparing states explored
  (it varies with solver order more than with player difficulty).
- Q: How are palettes chosen so that neighbours differ and a band shows variety? → A: Deterministically: the candidates
  are all palettes except the previous level's, and, while the band has used fewer than min(3, palettes, band count)
  palettes, also except those the band already used; the choice is candidates[derive(seed, "variety") mod count].
  Values are lower + (upper − lower) · u with u from `SeededRandom(seed: derive(seed, "variety-values")).double()`,
  in declared name order. Rejected: a free random draw (it can repeat neighbours and give a band only 2 palettes).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A game's 100 levels come from one seeded pipeline (Priority: P1)

The engineer declares a game's manifest: bands, the number of levels per band and a seed per level. The engineer also
supplies a candidate maker that may look at the previous level. The pipeline then generates every level, certifies
each one, and returns the catalog together with a count of rejections per reason. Running it twice gives identical
levels and an identical digest.

**Independent Test**: a reference puzzle with discrete states, defined in the tests, is generated as a 5-band × 4-level
catalog. Every level certifies. Two runs give the same digest. A manifest that cannot be satisfied within its attempts
is refused, and the refusal names the level and the rejection counts.

**Acceptance Scenarios**:

1. **Given** a manifest and a maker, **When** the pipeline runs, **Then** every level's certificate is valid, and the
   digest is the same on every run and every platform.
2. **Given** a maker that never yields a valid candidate for level k, **Then** generation stops at level k with the
   attempts used and the rejection reasons.

### User Story 2 - Every level ships with a checkable witness (Priority: P1)

Each level has a witness. A witness is a canonical, versioned file that holds:

- the level's identity, seed, band and index;
- its solution, shortest length and states explored;
- its counterexamples;
- its variety hash.

Decoding a witness re-certifies the level. A test helper compares the stored witness files byte for byte with freshly
generated ones, and rewrites them only when explicitly asked.

**Independent Test**:

- The witnesses of the reference catalog decode and re-certify.
- A witness whose solution has one move changed is refused on decode.
- The helper reports a byte difference and rewrites a file only in rewrite mode.

### User Story 3 - Counterexamples prove the puzzle is not trivial (Priority: P1)

For each level, a set of named alterations is applied, and every one must break it. Examples of alterations:

- dropping the last move;
- swapping two moves;
- changing one parameter of the start;
- removing a constraint.

Each alteration must make the solution fail, or make certification fail. This proves the level is not trivial and its
constraints matter. A level with an alteration that does not break it is reported, naming the alteration.

**Independent Test**:

- On the reference catalog, every level breaks under all of its alterations.
- A deliberately weak level, where a constraint does not matter, is reported with that alteration's name.

### User Story 4 - Difficulty rises across the progression (Priority: P2)

Across bands, the mean shortest solution length never decreases, and the band means rise from the first band to the
last. Within the whole sequence, the existing neighbour rule holds. Every band has exactly its planned count.

**Independent Test**:

- The reference catalog passes.
- Three altered catalogs are each refused with their issue: one with a band out of order, one with a jump above the
  rule, and one with a missing level.

### User Story 5 - Each level has seeded visual variety (Priority: P2)

Each level gets visual parameters derived from its seed: a palette index and a few named values in declared ranges.
They are hashed with the existing parameter hash, so that neighbouring levels look different and a replayed level
looks the same.

**Independent Test**:

- Over the reference catalog, all values lie in their ranges.
- Adjacent levels never share a palette.
- Each band uses at least 3 distinct palettes.
- A replay gives the same hash.

### Edge Cases

- **Uncertifiable candidates:** a maker that returns a candidate the validator cannot certify within the budget
  (`unproven`) counts it as a rejection and never ships it.
- **Duplicates:** a candidate equal to an earlier level, by identity, is rejected as a duplicate.
- **Malformed witnesses:** a witness with an unknown schema version, an identity that does not match its content, or a
  solution that does not replay is refused with a typed error.
- **Alterations that cannot apply:** an alteration that cannot be applied to a level (for example, "swap two moves" on
  a one-move solution) is reported as not applicable. It is never counted as broken.
- **Visual-variety values:** an empty palette list, a range with lower bound above upper bound, or a non-finite bound
  is refused.
- **Accessibility:** visual variety never carries game information. Colour-independent clues stay with R03-F08.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F07-001**: A level pipeline MUST generate a catalog from a manifest (bands, counts, seeds per level) and a
  candidate maker that receives the previous level. It MUST certify every candidate and return the catalog plus a
  count of rejections per reason.
- **FR-R03F07-002**: Generation MUST be deterministic. The same manifest and maker give byte-identical levels and the
  same catalog digest on every platform.
- **FR-R03F07-003**: Each level MUST have a witness in a canonical, versioned format with identity, the level itself
  (canonical JSON), seed, band, index, solution, shortest length, states explored, counterexamples and variety hash.
- **FR-R03F07-004**: Decoding a witness MUST re-certify its level and refuse any mismatch with a typed error.
- **FR-R03F07-005**: A test helper MUST compare stored witness files with generated ones byte for byte, report every
  difference, and write files only in an explicit rewrite mode.
- **FR-R03F07-006**: An alteration proof MUST apply each named alteration to a level and report any alteration that
  does not break it. Broken means the altered level's certificate differs from the original's in verdict or shortest
  length (clarification 3). The standard alterations are `dropLast` and `replaceFirst`, plus game alterations by name,
  with at least 3 applicable alterations per level. An alteration that does not apply is reported as not applicable.
- **FR-R03F07-007**: A progression proof MUST check four things:
  - every band has its planned count;
  - band mean shortest lengths do not decrease, and the last band's mean is above the first band's;
  - the existing neighbour rule holds across the whole sequence;
  - band order follows the manifest.
- **FR-R03F07-008**: Visual variety MUST derive a palette index and named values in declared ranges from each level's
  seed and hash them with `ParameterHash`. Adjacent levels MUST differ in palette, and each band MUST use at least 3
  palettes when at least 3 exist.
- **FR-R03F07-009**: Every input MUST be validated, and invalid input refused with a typed error and reason code
  (`r3-f07.*`). Invalid input covers an empty manifest, a band with 0 levels, more than 1,000 levels, attempts outside
  1…10,000, an invalid variety range and a malformed witness.
- **FR-R03F07-010**: The existing R02-F23 and R02-F24 types MUST keep their behaviour; new code builds on them.
- **FR-R03F07-011**: An audit document MUST map the four families' state models to the pipeline (how each family is
  made discrete), name the reused types, and record the reference results.
- **FR-R03F07-012**:
  - Every new public declaration MUST be documented with range, cost and determinism, and be in the API baseline.
  - The API check MUST show only added lines.
  - The reference regression MUST pass in two chunks.

### Input schema (proposals)

- **Manifest:** `id`, `seed` (64-bit), and `bands`. Each band has a `name`, a `count` (≥ 1), the `attempts` allowed per
  level (1…10,000), a fairness budget and a uniqueness promise. Level seeds are derived from the catalog seed and the
  level index.
- **Witness:** `schema` (1), `rulesID`, `identity`, `level` (the level's canonical JSON, research D3), `seed`, `band`,
  `index`, `solution`, `shortest`, `explored`, `counterexamples` (names with their outcomes) and `varietyHash`.
- **Variety specification:** `scope`, `palettes` (at least 1 id) and `ranges` (each a name with a closed range, finite,
  lower ≤ upper).

Impossible states, each refused:

- a witness whose identity differs from its content;
- a level shipped with an invalid certificate;
- a catalog whose band counts differ from its manifest;
- a variety value outside its range.

### Key Entities

- **Manifest**: id, seed, bands.
- **Generation report**: levels, attempts and rejections per reason, per level.
- **Witness**: the fields of the input schema.
- **Alteration outcome**: name, plus `broken`, `notBroken` or `notApplicable`.
- **Progression report**: band means and issues.
- **Variety**: palette index, values, hash.

## Success Criteria *(mandatory)*

- **SC-R03F07-001**: The reference catalog (5 bands × 4 levels) generates with 20 of 20 levels certified. The digest
  is equal on 2 runs and equal on the host and both simulator runtimes.
- **SC-R03F07-002**: 20 of 20 witnesses decode and re-certify. Each of at least 4 corrupted witnesses (changed move,
  changed identity, unknown schema, wrong shortest) is refused.
- **SC-R03F07-003**: Alterations:
  - Each reference level breaks under 100% of its applicable alterations, with at least 3 per level.
  - 1 weak level is reported with the alteration that does not break it.
- **SC-R03F07-004**: The progression proof passes on the reference catalog and refuses each of 3 altered catalogs with
  its issue.
- **SC-R03F07-005**: Visual variety:
  - 100% of variety values lie in range.
  - 0 adjacent levels share a palette.
  - Each of 5 bands uses at least 3 palettes.
  - A replay gives equal hashes.
- **SC-R03F07-006**: The witness helper reports 1 difference for 1 altered file and writes 0 files outside rewrite
  mode.
- **SC-R03F07-007**: At least 8 invalid-input cases each throw their typed error with an `r3-f07.*` code.
- **SC-R03F07-008**:
  - The API check shows only added lines and 0 undocumented declarations.
  - The reference regression passes 7 of 7.
  - The audit names 4 of 4 families.

## Replay, invalid actions, UI and limits

- **Replay strategy:** levels, witnesses, digests and variety hashes are pure functions of the manifest, the seeds and
  the maker. Cross-platform replay is proven by equal digests on the host and both simulators. No wall-clock time,
  randomness without a seed, or floating-point state enters a level's identity.
- **Invalid action:** an invalid manifest, witness or variety specification is refused with a typed error before any
  generation. A failed level stops generation with its report, and no partial catalog is returned.
- **UI behaviour:** none. The pipeline is developer-facing, and games show their own level screens.
- **Limits:**
  - At most 1,000 levels per catalog.
  - At most 10,000 attempts per level.
  - Certification is bounded by each level's `FairnessBudget` node budget.
  - The reference catalog generates in under 10 s on the host. This is measured, not asserted on CI.

## Counterexamples (real cases the feature must catch)

1. **A dead constraint.** A Chromatic logic level has a unique-neighbour constraint that never binds, so the level is
   solvable even when the constraint is removed. The "remove constraint" alteration does not break it, and the level
   is reported.
2. **A stale witness.** A witness file is edited by hand so that its solution has one move swapped, and its identity
   no longer matches. Decoding re-certifies the level and refuses the file. The byte comparison also reports it.
3. **An easy band after a harder one.** A Wave mathematics catalog's fourth band has a lower mean shortest length than
   its third band. The neighbour rule can still pass across the band boundary. The progression proof refuses the
   catalog with "band 4 below band 3".

## Rejection as a duplicate

The feature is closed as reuse if the audit shows that the existing builder and checker already cover chained
generation, witnesses, alterations, band progression and visual variety. In that case only the audit and the adapters
are added. The feature never adds a second puzzle contract, a second validator or a second digest.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge each run with their skills.
- The host tests and the simulator package tests (the reference digest on both runtimes) pass with run-check evidence.
- The API check and the reference regression in two chunks pass.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/LevelPipeline.swift`: manifest, chained generation, report.
- `Packages/VisualCore/Sources/VisualCoreSimulation/LevelWitness.swift`: witness format, encode and decode with
  re-certification.
- `Packages/VisualCore/Sources/VisualCoreSimulation/LevelProofs.swift`: alteration proof and progression proof.
- `Packages/VisualCore/Sources/VisualCoreSimulation/LevelVariety.swift`: seeded visual variety with `ParameterHash`
  (clarification 1).
- `Packages/VisualCore/Sources/VisualCoreTestSupport/WitnessFiles.swift`: the byte-compare and rewrite helper.
- Tests in `VisualCoreSimulationTests` and `VisualCoreTestSupportTests`, with a reference puzzle defined in the tests.
- `docs/architecture/generation-audit-round3.md`.

## Assumptions

- Round 3 rules use discrete, quantized states (catalog `design.state_model`), so breadth-first certification
  applies. Continuous values enter only through quantization.
- Drawn level frames belong to each game's own gate. This feature provides parameters, not frames.
- Round 2 games keep their own content files; migrating them is not in scope.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` (specify prompt).
  - `docs/catalog/experience-catalog.json` (families, state models).
  - Auto-Creator.md section 13 (disposition).
  - Features 223 and 224 (prior completions).
