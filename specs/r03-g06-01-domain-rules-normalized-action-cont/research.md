# Research: R03-G06-01 — Gradient Locksmith domain rules

No NEEDS CLARIFICATION remained after the clarification session of 2026-12-05. Each decision below was read against
committed code on 2026-12-05; the fixture and the three counterexamples were re-enumerated outside the repository
(every setting of the free wheels) and agree with the spec.

## D1 — The hue ring is reused as it is

- **Decision:** Every painted sector is a `HueStep`. A pin's demand is `inner.adding(δ)` (δ in 1 … 11, so
  `HueStep(wrapping:)` is never needed on load); the pin holds when the outer shown hue equals it. Hues decode through
  `HueStep`'s plain-integer coding, which refuses values outside 0 … 11. Glyphs and names come from `HueStep.glyph`
  (`HueGlyph`, `text`) and `HueStep.name`.
- **Rationale:** `VisualCoreMath/HueRing.swift` already holds the source's ring: `adding(_:)` reduces any `Int`
  transfer modulo 12 without overflow, `difference(to:)` gives the signed step in −5 … 6 for a pin's "needs six
  steps; now four" text. A δ of 11 wraps hue 0 to hue 11 through `adding`.
- **Alternatives:** a game-local modulo-12 helper (forbidden by FR-R03G0601-004).

## D2 — `CellGrid` addresses the lock face unchanged

- **Decision:** `level.grid` is `CellGrid(rows: W, columns: S)`: row = wheel (row 0 the core), column = spoke, cell =
  wheel · S + spoke. A spoke's radial line is `columnCells(p)` (core outward), a wheel's spokes `rowCells(w)`. The seam
  places are the south pairs of `pairs` (those with second = first + columns); in `pairs` they appear row-major, so
  filtered they come seam-major, then spoke: exactly the conflict order of decision "Reported reason". Seam s at spoke
  p is the pair (s · S + p, (s + 1) · S + p).
- **Rationale:** `CellGrid.pairs` lists each cell's east pair before its south pair, row by row; dropping the east
  pairs (same wheel, neighbouring spokes) leaves the radial pairs in the required order. The east pairs are never
  compared: two neighbouring sectors of one wheel differ by the painting rule, checked once on load. The angular wrap
  (sector S − 1 next to sector 0) is the modulo of the sector index in `shown`, never a grid neighbour, so no change to
  `CellGrid` is needed (W ≤ 6, S ≤ 12: at most 72 cells).
- **Alternatives:** a ring-shaped grid with wrap neighbours (a second neighbour rule in VisualCore for one game);
  game-local index arithmetic (forbidden by FR-R03G0601-005).

## D3 — `DriveTree` lifted into VisualCoreMath

- **Decision:** `public struct DriveTree: Sendable, Hashable` built by `init?(parents: [Int?], signs: [Int])`. It
  returns nil when the arrays differ in length, there are more than `maxNodes` (64) nodes, a parent is not in
  0 ..< index (so a parent always has a smaller index and no cycle can be written), a sign is not ±1, or a root has a
  sign other than +1. Members:
  - `root(of:)`: the node reached by following parents;
  - `depth(of:)`: the number of links to the root (0 for a root);
  - `sign(of:)`: the product of the link signs from the node to its root (+1 for a root);
  - `followers(of:)`: every node whose parent chain passes through the node, the node itself excluded, ascending;
  - `turned(_ offsets:, node:, by t:, moduli:)`: a copy of `offsets` with the node moved by t and each follower f by
    sign(f) · sign(node) · t, each reduced into 0 ..< moduli[f] (moduli ≥ 1, one per node; counts are preconditions).
- **Rationale:** sign(f) · sign(node) is f's sign relative to the node, because each sign is ±1 and the chain from f
  to the root passes through the node. Additions modulo a ring size commute, so the order of propagation never
  matters (spec decision "Wheel kinds"). Depth and sign are O(depth); `turned` is O(nodes · depth). For the lock,
  `parents[w]` is the driver of a geared wheel and nil for fixed and free wheels; `signs[w]` is σ for a geared wheel
  and +1 otherwise. A turned free wheel is a root, so its followers move by their own sign times t.
- **Alternatives:** a game-local gear walk (a second copy of Moonlit Mechanism's lines, against the reuse ruling);
  arbitrary graphs with a cycle check (the clarified rule "drivers nearer the core" makes them unnecessary).

## D4 — Moonlit Mechanism adopts `DriveTree`, every pin unchanged

- **Decision:** `MoonlitMechanismTrain.distance(_:_:)`, `direction(_:_:)` and `turned(_:phases:by:)` keep their
  signatures and become forwarders to `DriveTree(parents: gears.map(\.parent), signs: …)` with sign −1 on every
  non-root link and +1 on the root: `distance` → `depth(of:)`, `direction` → `sign(of:)` (the product of depth links
  of −1 is +1 at even depth and −1 at odd depth, the current rule), and `turned` keeps its loop over every gear,
  setting gear i to `mod(phases[i] + tree.sign(of: i) · turns, teeth[i])`. `gcd`, `mod`, `alignmentError` and the rest
  of the file are untouched.
- **Rationale:** `MoonlitMechanismLevel.init` refuses a driver (gear 0) with a parent and any other gear without a
  parent in 0 ..< index, so gear 0 is the only root and every gear follows it; the generator draws each parent from
  0 ..< gear. The tree therefore always builds (2 … 5 gears ≤ 64), and the loop moves every gear exactly as today
  (equivalently `turned(phases, node: 0, by: turns, moduli: teeth)`). The current walk would loop forever on a
  parent cycle; the forwarders make a malformed array a defined precondition failure instead, which no committed caller
  reaches. `MoonlitMechanismMechanicsTests` already compare `direction` and `turned` with tooth-by-tooth walks, so the
  existing tests are the adoption's proof; no test changes.
- **Alternatives:** leaving the copy in place (two chain walks in the repository).

## D5 — `RingTurns` gives wheel distances

- **Decision:** the fewest turns between two offsets of a wheel is `RingTurns.distance(from:to:count: S)` and its
  plan of ±1 turns `RingTurns.plan(from:to:count:)` (+1 on a tie). They serve the text description and the later
  hints and solver bounds; the kernel's judgement does not need them.
- **Rationale:** both are committed (lifted at R03-G04-02), O(1), exact for any `Int` and documented with the tie rule.
- **Alternatives:** a local min(d, S − d) (forbidden by FR-R03G0601-005).

## D6 — `PuzzleRules` conformance

- **Decision:** `GradientLocksmithPuzzle: PuzzleRules` with `rulesID` `r03-g06-gradient-locksmith`, `State =
  LockOffsets` (every wheel's offset, wheel 0 always 0; clarification 5) and `Move = LockMove(wheel:direction:)`.
  `moves(in:)` lists, for each free wheel in wheel order, `+1` then `−1`, independent of the state. `apply` returns nil
  only for a wheel that is not free (or an offsets array of the wrong length, or a direction other than ±1); otherwise
  it is `GradientLocksmithLock.turned`. `isSolved` is the win predicate. The move budget is not part of the state.
- **Rationale:** `PuzzleRules` asks for `moves(in:)` "always in the same order", `apply(_:to:) -> State?` and
  `isSolved(_:)`. `PuzzleValidator.certify` with uniqueness `.goal` needs exactly one solved state; the fixture's
  3-move witness has three orderings (and counterexample 3 two directions), so `.solution` (one shortest path) does
  not fit and `.goal` is the promise used. Paintings are aperiodic, so equal-looking settings are equal states and
  the state count is at most S^(free wheels) ≤ 12⁵ = 248,832, inside `FairnessBudget.maxNodes` (1,000,000).
- **Alternatives:** storing only free offsets (rejected at clarify); moves for geared wheels (they have no handle).

## D7 — Prefix judgement for `ProductSearch`

- **Decision:** the search variables are the free wheels in wheel order, each with domain size S, the value being the
  wheel's absolute offset. A prefix of j values fixes the free wheels f₀ … f_{j−1}; let k be the index of the next
  free wheel minus 1 (W − 1 when all are set). Every wheel ≤ k is then known: fixed wheels at 0, free wheels from the
  prefix, and a geared wheel g at start_g + sign(g) · (offset_root − start_root) mod S, because its driver has a
  smaller index and its root is a free wheel ≤ k. `GradientLocksmithLock.firstViolation(level, offsets,
  throughWheel: k)` checks only the pins and seam places between wheels 0 … k (the first unmet pin in pin order, else
  the first conflict in seam-major, then spoke order) and returns a `LockViolation` whose `constraint` is a stable
  integer: pin i is i, seam place (s, p) is pins.count + s · S + p. That integer is the `violated` result of
  `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`, and `RefutationChecker.verify` re-judges it.
- **Rationale:** `ProductSearch` passes `prefix: [Int]` and expects `Int?`; with drivers always nearer the core
  (clarification 1) a prefix's judgement never depends on wheels outside it, so a dead end is exact and the finished
  search with count 0 is an impossibility certificate (counterexample 2: all four offsets of wheel 1 are refuted on
  seam 0 before wheel 2 is set, so its 16 settings are covered by four dead ends).
- **Alternatives:** judging only full settings (no pruning; the refutation would list all 16 settings).

## D8 — Readout hash and judgement digest

- **Decision:** the readout hash is `StableHash.sha256Hex` of one byte per shown hue (raw value 0 … 11): spokes in
  order 0 … S − 1, and for each spoke the wheels core outward (the grid's `columnCells`). The judgement digest walks
  every board reachable from the start offsets by puzzle moves, breadth-first in move order, each new board once, and
  hashes one LF-terminated line per board in visiting order: `<offsets>|<pins>|<conflicts>|<reason>` (offsets comma-
  separated; each pin `<inner>.<outer>.<0|1>` comma-separated; conflicts `<seam>.<spoke>` joined by ";"; the reason
  `pin.<seam>.<spoke>`, `conflict.<seam>.<spoke>` or `-`). It is nil as soon as more than 4,096 boards are reached.
- **Rationale:** the same shape as Color Alchemy Spires' trace hash and digest (`ColorAlchemySpiresField.traceHash`,
  `judgementDigest`, `digestLimit` 4,096), so the platforms are compared with bounded work. The fixture reaches 16
  boards; `StableHash.sha256Hex` takes `[UInt8]`, so the text is passed as `Array(text.utf8)`.

## D9 — Canonical encoding and fingerprint

- **Decision:** the stored form is `JSONEncoder` with `.sortedKeys` (no whitespace) plus one LF. Level keys:
  `budget`, `certifiedImpossible`, `hold`, `id`, `pins`, `schema`, `sectors`, `wheels`. A wheel is {`hues`, `kind`,
  `start`} plus `driver` and `sign` only for a geared wheel; a pin is {`delta`, `seam`, `spoke`}. Kinds are their raw
  names (`fixed`, `free`, `geared`); hues are plain integers. The fingerprint is `StableHash.sha256Hex` of exactly
  those bytes (`Array(canonicalData())`). Decode accepts only bytes equal to the re-encoding of the decoded level.
- **Rationale:** Color Alchemy Spires' `canonicalData()` and `fingerprint` (integers, booleans and ASCII strings only)
  are identical on every platform; absent keys for non-geared wheels make "a driver or sign on a wheel that is not
  geared" a decode-time refusal.

## D10 — Typed errors with reason codes

- **Decision:** `GradientLocksmithError: ReasonCodedError, Sendable, Equatable`, one case per field, thrown with
  typed throws in the validation order of plan §Fail-closed. `reasonCode` is "r3-g06." plus the field: `schema`,
  `id`, `sectors`, `wheels`, `wheel`, `core`, `free`, `drive`, `pin`, `fixed`, `budget`, `hold`, `start`, `encoding`.
- **Rationale:** `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`) has one member, `reasonCode`,
  which the later `PuzzleExperienceCore` reports unchanged. Color Alchemy Spires' level error predates the protocol and
  only matches its shape ("r3-g05.<field>"); this kernel conforms from the start (FR-R03G0601-003).
