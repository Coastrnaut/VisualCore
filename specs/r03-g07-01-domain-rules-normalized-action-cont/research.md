# Research: R03-G07-01 — Bessel Fountain domain rules

Date: 2026-12-06. Every fact below was read in committed code or computed outside the repository on that date; the
tests written in this feature are the only evidence.

## D1 — The drum-mode table is a pinned integer table, lifted into VisualCoreMath

- **Decision:** `DrumModes` in `VisualCoreMath` holds D_R(n, k) = round(1,024 · J₀(j₀,ₙ k / R)) as 195 integer
  literals (R ∈ {8, 12, 16}, n ∈ 1 … 5), the zeros j₀,₁ … j₀,₅ as `Double` constants, the `DrumTerm` value and the
  signed superposition `profile(rings:terms:)`.
- **Rationale:** integer literals are identical on every platform; computing J₀ at run time would depend on libm. The
  owner ruling of 2026-12-03 puts any helper a second game would copy into VisualCore; later disc games of round three
  (Standing Wave Garden, Surface Sonata) are the likely second users, and the renderer of R03-G07-04 needs the same
  shapes and zeros.
- **Alternatives considered:** the table inside the game (a second disc game would copy it); a run-time series in
  `Double` (platform drift risk; the truth must be integer); a Q30 table like `HarmonicKernel` (needless precision for
  heights judged against windows of hundreds of units).
- **Values (computed 2026-12-06 with a power series to 10⁻¹⁸):** R = 8 rows are those of the spec's fixture table;
  R = 12 and 16 rows are pinned by the test from the same series. No entry lies within 10⁻⁶ of a rounding boundary.

## D2 — Nothing to adopt

- **Decision:** no existing file forwards to `DrumModes`.
- **Rationale:** a read-only search on 2026-12-06 found no Bessel function, J₀ zero or drum table in `Packages`.
  `StandingMode` is a string mode sin(π n k / M) and stays as it is (Harmonic Archipelago's pins unchanged).
- **Alternatives considered:** generalising `StandingMode` to carry a drum shape (it would change a committed public
  type and its coding for no second user).

## D3 — Prefix test for the shared product search

- **Decision:** variables are the adjustable slots in slot order; a variable's domain is its (mode, level) pairs,
  mode-major, then level −L … L. `firstViolation(level, assigned:)` takes one optional term per slot (fixed slots
  always known) and returns a crown, lid or pump violation only when no completion can avoid it; its integer
  `constraint` is crown i → i, lid l → crowns + l, pump → crowns + lids. `violates(level, assigned:, constraint:)` is
  the same test for one constraint, as `RefutationChecker.verify(_:violates:solves:)` needs.
- **Rationale:** `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` takes `violated: ([Int]) ->
  Int?` and requires soundness only; interval bounds per ring (known sum ± Σ L · peak of each unknown slot) are sound
  and exact on a full setting.
- **Alternatives considered:** judging only full settings (no pruning; still correct, but the uniqueness proofs of
  R03-G07-02 would visit every setting); per-ring constraint indices for lids (larger refutations for no gain).

## D4 — Canonical encoding

- **Decision:** the level's bytes are `CanonicalJSON.data(_:)` (lifted at R03-G06-01) and its fingerprint is
  `StableHash.sha256Hex` of exactly those bytes (FR-R03G0701-002); the play state's fingerprint is
  `CanonicalJSON.fingerprint(_:)` without `lastTick`; decoding accepts only bytes equal to the re-encoding; the id
  check is `CurriculumText.isSlug(_:maxLength: 64)` (corrected at analyze, A1).
- **Rationale:** the same rule as Gradient Locksmith; no second canonicaliser.

## D5 — Certification uniqueness

- **Decision:** `PuzzleUniqueness.goal` (exactly one rising setting reachable), not `.solution`.
- **Rationale:** steps on different slots commute, so the fixture's 3-move witness has several orderings; silent
  slots keep their mode (clarification 4), so `.goal` over settings is the honest promise.

## D6 — CI

- **Decision:** no workflow change.
- **Rationale:** ci.yml's "ExperiencesRound03 host tests" step runs `swift test --package-path
  Packages/ExperiencesRound03` unfiltered, so `BesselFountainCoreTests` runs as soon as Package.swift declares it; the
  VisualCore host job runs `VisualCoreMathTests`.

## D7 — Fixture and counterexamples

- **Decision:** the spec's values, enumerated independently on 2026-12-06: fixture 63 settings within the pump, one
  rising, witness 3 moves; counterexample 1 10 settings, one rising after 2 moves, greedy step blocked by lid 0 at
  ring 2; counterexample 2 13 settings, none rising; counterexample 3 75 settings, one rising, witness 4 moves, greedy
  fundamental blocked at ring 6.
- **Rationale:** the tests repeat each enumeration with plain loops, independent of the kernel.

## Round-three copy check

The earlier round-three kernels were read for helpers this kernel would copy. Gradient Locksmith's canonical
encoding already forwards to `CanonicalJSON`, its id check to `CurriculumText.isSlug`; its snapshot undo and
commit-only status shape are a pattern, not shared code (each game's state differs), as for Color Alchemy Spires. No
further lift is needed.
