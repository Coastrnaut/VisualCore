// TimeLockLabyrinthCurriculum — feature R03-G20-03 T-R03G2003-014, 017, 028 (agent B) (FR-R03G2003-001, -003, -009
// … -012; SC-R03G2003-001, -004, -007; spec Q1 … Q12, "Band shapes", "Ideas", "Input schema", "Stored catalog
// refusals"; research D2, D3; data-model.md; contracts/curriculum.md). The curriculum of Time-Lock Labyrinth: the
// teaching ideas, the gate roles, the recipes (authored and generated levels are both built from a recipe by
// `TimeLockLabyrinthCompiler`), the five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the
// compiled catalog of 100 entries, its digest and its stored JSON resource. Tests: T-R03G2003-013, 016, 027
// (`TimeLockLabyrinthCurriculumTests`). Modelled on Pendulum Timeglass's curriculum (R03-G19-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; patterns non-empty,
// each 1 … 6 roles with at least one free; loops non-empty, each 2 … 8; columns within 2 … 12 (a straight band's
// route is a whole row, so also columns.lowerBound ≥ longest pattern + 1); rows within 2 … 12; route nil for a
// straight band, for a bent band within 2 … 32 with route.upperBound ≤ columns.upperBound · rows.upperBound and
// route.lowerBound ≥ longest pattern + 1 (gates sit on route indices 1 … n − 1); sentinels within 1 … 3;
// mostSentinels within sentinels.upperBound … 3; amplitudes within 1 … 4; hold within 0 … 6; walk within 1 … 40;
// moves within 1 … 12 with moves.upperBound ≤ walk.upperBound; slack 0 … 10; mostLocked 0 … 5; attempts 1 … 10,000
// (ranges through `CurriculumText.isWithin`; `ideas` take any value). Each is a single-field test with no earlier
// test implying it (columns and route also read the checked patterns, mostSentinels the checked sentinels, moves the
// checked walk), so a shape valid but for one field reports that field. Per authored recipe, in order
// (`recipe(index:reason:)`): a start equal to the hidden patterns ("start"; the hidden timeline of
// `TimeLockLabyrinthCompiler.hiddenTimeline(_:)`, checked before the build, which would otherwise refuse it first as
// `startSolved`); the level at the start through `TimeLockLabyrinthCompiler.level(from:id:budget:)` with id "tl-key"
// and budget 40 (reason the refused rule's reason code, for example "r3-g20.route" or "r3-g20.startSolved"); hidden
// patterns that do not exist, are no board of that level (`TimeLockLabyrinthPuzzle(level:).isBoard(_:)`) or that
// `TimeLockLabyrinthRun.physicalJudge` does not let escape ("target", one reason for all three); slack 0 … 10
// ("slack"); an idea ("idea", before the note); a note of 1 … 80 characters ("note"). Whether an authored level is
// fair (a settled probe with 0 repair rounds, a certificate, a contrast, a verifying witness, its ideas taught, no
// repeated key) is the compiler's authored check (`compileBand` refuses the whole band with
// `recipe(index:reason:)`, for example "ambiguous").
//
// Stored form (schema 1, spec Q8): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason}: the move as a row,
// the reason the judgement's `canonicalText`; required, P6), `idea` and `note` (absent when nil), `index`, `level` (the
// level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`,
// `moves` (rows ["g<k>", slot], the gate id of `TimeLockLabyrinthRun.gateID`), `palette`, `repairs`, `slot`,
// `solutionCount`, `target` (the hidden patterns' synthesized encoding {"gates": [[…], …]}), `tier`, `variety` (JSON
// numbers), `work` (the witness's solver work) and `world`. No certificate is stored. The digest (spec Q9) is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines "<fingerprint>
// <moveCount> <target line>": the fingerprint of the stored level (id tl-NNN, the walked start, budget moves + slack)
// and the hidden patterns' `LabyrinthPatterns.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`; spec "Stored catalog refusals" D1 … D17 with P1 … P6): the
// document (D1 unreadable bytes or no schema → `resource`; D2 a schema other than 1 → `schema(n)`; D3 a missing or
// mistyped field, P6 a missing `contrast` included, or D4 a seed that is not the canonical 16 hex digits →
// `resource`); then per entry, in order: (D5) a level that `TimeLockLabyrinthLevel.decode` refuses after the stored
// object is re-encoded with `CanonicalJSON` (noncanonical bytes included), or a level id other than
// `CurriculumText.levelID(prefix: "tl", index:)` of the entry's index; (D6) an unknown idea; (D7) a move row that
// names no gate (`TimeLockLabyrinthRun.gate(_:id:)`) or a slot outside 0 ..< loop, P1 a row of a locked gate; (D8) a
// move count other than the rows' count, a target that is no board (`TimeLockLabyrinthPuzzle.isBoard`), P2 a target
// that `physicalJudge` does not let escape; (D9) P3 rows other than exactly the toggles of
// `TimeLockLabyrinthRun.moves(level, start)` whose slot differs between the start and the target, in that order;
// (D10) a contrast whose row fails D7, that `TimeLockLabyrinthRun.applied` refuses, whose toggled target escapes,
// whose reason is not the `canonicalText` of `physicalJudge` after the toggle, or P4 that is not the target's first
// listed toggle (`TimeLockLabyrinthPuzzle.moves(in:)`); (D11) a slot outside 0 ..< 20, a negative attempt or repair
// count, P5 a repair count above `TimeLockLabyrinthCompiler.maxRepairs` (8), a solution count other than 1; (D12) a
// witness that `TimeLockLabyrinthReplay.verify` refuses (a budget below the moves; a level marked
// `certifiedImpossible`); (D13) a world other than index / 10 + 1 or a tier other than the world → `resource`. Then
// over the catalog (`checkPositions`): (D14) an entry count other than 100, (D15) an entry whose index is not its
// position or whose band is not index / 20, (D16) an entry whose `authored` is not (index mod 20 < 2), or whose idea
// and note are not present exactly when authored → `resource`; last (D17) a stored digest that differs from the
// recomputed one → `digest`. Integers and fixed strings only; no clock, no random source; sets serve membership only.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (band index 0 … 4): `wait`, `open` 0;
/// `lock`, `vigil` 1; `relay`, `crossfire` 2; `bend`, `reach` 3; `trio`, `cycle` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum LabyrinthIdea: String, Sendable, Codable, CaseIterable {
    /// A witness toggle that closes a slot (an open start slot that the target closes).
    case wait
    /// A witness toggle that opens a slot (a closed start slot that the target opens).
    case open
    /// A locked gate.
    case lock
    /// A hold of 2 or more ticks.
    case vigil
    /// 2 or more free gates.
    case relay
    /// 2 or more sentinels.
    case crossfire
    /// A route that spans 2 or more rows and 2 or more columns.
    case bend
    /// A sentinel amplitude of 3 or more.
    case reach
    /// 3 sentinels.
    case trio
    /// A loop of 5 or more slots.
    case cycle
}

/// The role of a gate in a band's role pattern (spec Q2 step 1): free (the player toggles its slots) or locked (its
/// pattern is level data).
///
/// Range: the two cases, stored as the letters "f" and "l". Cost: O(1). Deterministic.
public enum LabyrinthRole: String, Sendable, Codable, CaseIterable {
    /// Free: its slots are the player's to toggle, "f".
    case free = "f"
    /// Locked: its pattern is fixed level data, "l".
    case locked = "l"

    /// Whether a gate of this role is locked. Cost: O(1). Deterministic.
    public var isLocked: Bool {
        self == .locked
    }
}

/// The recipe of a level: everything but its id, budget and horizon, which the compiler sets (spec Q2, Q3). The hidden
/// patterns and the horizon are derived from the geometry (the hidden timeline, fact 1), never stored.
///
/// Ranges (the R03-G20-01 level ranges): `columns` and `rows` 2 … 12; `route` 2 … 32 distinct neighbouring cells
/// (row-major cell indices, entry first, exit last); `gateIndices` 1 … 6 sorted distinct route indices in 1 … n − 1;
/// `loop` 2 … 8; `locked` sorted gate indices, never every gate; 1 … 3 sentinels given by five equal-length lists in
/// index order (pivot cell, axis 0 or 1, amplitude 1 … 4, start offset −A … A, start direction ±1); `hold` 0 … 6;
/// `start` one pattern of `loop` values 0 or 1 per gate, a locked gate's the stored one; `slack` 0 … 10; `note`
/// 1 … 80 characters. Checked by ``LabyrinthCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes
/// and by the level initializer when the compiler builds a level. Cost: O(1) to create. Deterministic.
public struct LabyrinthRecipe: Sendable, Equatable {
    /// The grid's columns: 2 … 12.
    public let columns: Int
    /// The grid's rows: 2 … 12.
    public let rows: Int
    /// The route cells (row-major indices of the grid), entry first, exit last: 2 … 32 cells.
    public let route: [Int]
    /// The gates' route indices, ascending, each 1 … route.count − 1: 1 … 6 gates.
    public let gateIndices: [Int]
    /// The loop length: 2 … 8 slots.
    public let loop: Int
    /// The locked gates, ascending gate indices, never every gate; their patterns are the start's (level data).
    public let locked: [Int]
    /// The pivot cell of every sentinel, in index order.
    public let sentinelPivots: [Int]
    /// The axis of every sentinel: 0 along a row, 1 along a column.
    public let sentinelAxes: [Int]
    /// The amplitude of every sentinel: 1 … 4.
    public let sentinelAmplitudes: [Int]
    /// The start offset of every sentinel: −A … A.
    public let sentinelOffsets: [Int]
    /// The start direction of every sentinel: +1 or −1, inward at an end.
    public let sentinelDirections: [Int]
    /// The ticks the traveler holds the exit: 0 … 6.
    public let hold: Int
    /// The start patterns of every gate (a draft carries the hidden patterns until the walk).
    public let start: LabyrinthPatterns
    /// The extra toggles of the budget: budget = moves + slack (at most 40), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: LabyrinthIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1). Deterministic.
    public init(columns: Int, rows: Int, route: [Int], gateIndices: [Int], loop: Int, locked: [Int],
                sentinelPivots: [Int], sentinelAxes: [Int], sentinelAmplitudes: [Int], sentinelOffsets: [Int],
                sentinelDirections: [Int], hold: Int, start: LabyrinthPatterns, slack: Int, idea: LabyrinthIdea? = nil,
                note: String? = nil) {
        self.columns = columns
        self.rows = rows
        self.route = route
        self.gateIndices = gateIndices
        self.loop = loop
        self.locked = locked
        self.sentinelPivots = sentinelPivots
        self.sentinelAxes = sentinelAxes
        self.sentinelAmplitudes = sentinelAmplitudes
        self.sentinelOffsets = sentinelOffsets
        self.sentinelDirections = sentinelDirections
        self.hold = hold
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", Q2).
///
/// Ranges (checked by the manifest in this order): see the file header. Cost: O(1) to create. Deterministic.
public struct LabyrinthBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The role patterns a draft draws from (one role per gate, in route order): non-empty, each 1 … 6 roles with at
    /// least one free.
    public let patterns: [[LabyrinthRole]]
    /// The loop lengths a draft draws from: non-empty, each 2 … 8.
    public let loops: [Int]
    /// The column range of the grid, within 2 … 12.
    public let columns: ClosedRange<Int>
    /// The row range of the grid, within 2 … 12.
    public let rows: ClosedRange<Int>
    /// Whether the route winds (a drawn walk over the grid) rather than taking one whole row west to east.
    public let bent: Bool
    /// The route length range of a bent band, within 2 … 32; nil for a straight band (its length is the columns).
    public let route: ClosedRange<Int>?
    /// The drawn sentinel count range, within 1 … 3.
    public let sentinels: ClosedRange<Int>
    /// The most sentinels after catcher repairs: `sentinels.upperBound` … 3.
    public let mostSentinels: Int
    /// The amplitude range of every sentinel, within 1 … 4.
    public let amplitudes: ClosedRange<Int>
    /// The hold range, within 0 … 6.
    public let hold: ClosedRange<Int>
    /// The walk length range of the start, within 1 … 40.
    public let walk: ClosedRange<Int>
    /// The move range of generated levels (the witness's toggle count), within 1 … 12, its upper bound at most
    /// `walk.upperBound`.
    public let moves: ClosedRange<Int>
    /// The extra toggles of each level's budget, 0 … 10.
    public let slack: Int
    /// The most locked gates after lock repairs, 0 … 5.
    public let mostLocked: Int
    /// The ideas the band's generated levels may use (membership only).
    public let ideas: Set<LabyrinthIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas| + |patterns| + |loops|).
    /// Deterministic.
    public init(name: String, patterns: [[LabyrinthRole]], loops: [Int], columns: ClosedRange<Int>,
                rows: ClosedRange<Int>, bent: Bool, route: ClosedRange<Int>?, sentinels: ClosedRange<Int>,
                mostSentinels: Int, amplitudes: ClosedRange<Int>, hold: ClosedRange<Int>, walk: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, mostLocked: Int, ideas: Set<LabyrinthIdea>, attempts: Int) {
        self.name = name
        self.patterns = patterns
        self.loops = loops
        self.columns = columns
        self.rows = rows
        self.bent = bent
        self.route = route
        self.sentinels = sentinels
        self.mostSentinels = mostSentinels
        self.amplitudes = amplitudes
        self.hold = hold
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.mostLocked = mostLocked
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g20.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum LabyrinthCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index 0 … 4) and the field name that is out of range (the compiler also uses "band" for a
    /// band outside the manifest and "position" for a slot outside a band's generated slots).
    case shape(band: Int, reason: String)
    /// An authored recipe (0-based index in `authored`) and the field or check that refused it.
    case recipe(index: Int, reason: String)
    /// A generated level (0-based catalog index) found no accepted candidate within its band's attempts; the
    /// rejection counts of that level by reason (`["duplicate": 1]` for a geometry key repeated across bands).
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    /// A stored catalog with another schema (the value found).
    case schema(Int)
    /// A stored catalog whose digest differs from the digest of its entries.
    case digest
    /// A missing, unreadable or malformed stored catalog.
    case resource

    /// The stable reason code of every refusal: "r3-g20.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g20.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension LabyrinthCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension LabyrinthCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct LabyrinthCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The longest manifest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The id an authored recipe is checked with and every duplicate fingerprint is taken at: "tl-key".
    static let keyID: String = "tl-key"
    /// The budget an authored recipe is checked with: 40 (`TimeLockLabyrinthLevel.maxBudget`).
    static let keyBudget: Int = TimeLockLabyrinthLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a pattern's role count: 1 … 6 (`TimeLockLabyrinthLevel.maxGates`).
    static let patternBounds: ClosedRange<Int> = 1...TimeLockLabyrinthLevel.maxGates
    /// The bounds of a loop: 2 … 8 (`TimeLockLabyrinthLevel.minLoop` … `maxLoop`).
    static let loopBounds: ClosedRange<Int> = TimeLockLabyrinthLevel.minLoop...TimeLockLabyrinthLevel.maxLoop
    /// The bounds of a grid side: 2 … 12 (`TimeLockLabyrinthLevel.minSide` … `maxSide`).
    static let sideBounds: ClosedRange<Int> = TimeLockLabyrinthLevel.minSide...TimeLockLabyrinthLevel.maxSide
    /// The bounds of a bent route's length: 2 … 32 (`TimeLockLabyrinthLevel.minRoute` … `maxRoute`).
    static let routeBounds: ClosedRange<Int> = TimeLockLabyrinthLevel.minRoute...TimeLockLabyrinthLevel.maxRoute
    /// The bounds of a sentinel count: 1 … 3 (`TimeLockLabyrinthLevel.maxSentinels`).
    static let sentinelBounds: ClosedRange<Int> = 1...TimeLockLabyrinthLevel.maxSentinels
    /// The bounds of an amplitude: 1 … 4 (`TimeLockLabyrinthLevel.maxAmplitude`).
    static let amplitudeBounds: ClosedRange<Int> = 1...TimeLockLabyrinthLevel.maxAmplitude
    /// The bounds of a hold: 0 … 6 (`TimeLockLabyrinthLevel.maxHold`).
    static let holdBounds: ClosedRange<Int> = 0...TimeLockLabyrinthLevel.maxHold
    /// The bounds of a band's walk length: 1 … 40 (`TimeLockLabyrinthLevel.maxBudget`).
    static let walkBounds: ClosedRange<Int> = 1...TimeLockLabyrinthLevel.maxBudget
    /// The bounds of a band's move range: 1 … 12.
    static let moveBounds: ClosedRange<Int> = 1...12
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a band's most locked gates: 0 … 5 (never all 6 gates).
    static let lockedBounds: ClosedRange<Int> = 0...5
    /// The bounds of a band's attempts per level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [LabyrinthBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [LabyrinthRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// hidden timeline (at most 120 ticks), a level build, one board check and one physical judgement (at most 120
    /// traveler moves and 360 sentinel steps). Deterministic.
    /// - Throws: the first ``LabyrinthCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [LabyrinthBandShape],
                authored: [LabyrinthRecipe]) throws(LabyrinthCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: LabyrinthCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// Whether `pattern` is a role pattern: 1 … 6 roles with at least one free.
    static func isPattern(_ pattern: [LabyrinthRole]) -> Bool {
        guard patternBounds.contains(pattern.count) else { return false }
        for role in pattern where role == .free { return true }
        return false
    }

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Each test reads one field
    /// (columns and route also read the already checked patterns, mostSentinels the already checked sentinels, moves
    /// the already checked walk), so a shape that is valid but for one field reports that field.
    static func shapeProblem(_ shape: LabyrinthBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if shape.patterns.isEmpty { return "patterns" }
        for pattern in shape.patterns where !isPattern(pattern) { return "patterns" }
        if shape.loops.isEmpty { return "loops" }
        for loop in shape.loops where !loopBounds.contains(loop) { return "loops" }
        var longest: Int = 0
        for pattern in shape.patterns { longest = max(longest, pattern.count) }
        if !CurriculumText.isWithin(shape.columns, sideBounds) { return "columns" }
        if !shape.bent && shape.columns.lowerBound < longest + 1 { return "columns" }
        if !CurriculumText.isWithin(shape.rows, sideBounds) { return "rows" }
        if let problem = routeProblem(shape, longest: longest) { return problem }
        if !CurriculumText.isWithin(shape.sentinels, sentinelBounds) { return "sentinels" }
        if shape.mostSentinels < shape.sentinels.upperBound || shape.mostSentinels > sentinelBounds.upperBound {
            return "mostSentinels"
        }
        if !CurriculumText.isWithin(shape.amplitudes, amplitudeBounds) { return "amplitudes" }
        if !CurriculumText.isWithin(shape.hold, holdBounds) { return "hold" }
        if !CurriculumText.isWithin(shape.walk, walkBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) || shape.moves.upperBound > shape.walk.upperBound {
            return "moves"
        }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !lockedBounds.contains(shape.mostLocked) { return "mostLocked" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// "route" when the route field of `shape` is out of range (see the file header; `longest` is the longest
    /// checked pattern), else nil: a straight band has no route range; a bent band's lies within 2 … 32, its upper
    /// bound at most the largest grid's cells and its lower bound leaving a route index 1 … n − 1 for every gate.
    static func routeProblem(_ shape: LabyrinthBandShape, longest: Int) -> String? {
        guard shape.bent else { return shape.route == nil ? nil : "route" }
        guard let route = shape.route, CurriculumText.isWithin(route, routeBounds) else { return "route" }
        if route.upperBound > shape.columns.upperBound * shape.rows.upperBound { return "route" }
        if route.lowerBound < longest + 1 { return "route" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: LabyrinthRecipe) -> String? {
        let hidden: LabyrinthPatterns? = TimeLockLabyrinthCompiler.hiddenTimeline(recipe)?.patterns
        if let hidden, recipe.start == hidden { return "start" }
        let level: TimeLockLabyrinthLevel
        do throws(TimeLockLabyrinthError) {
            level = try TimeLockLabyrinthCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        guard let hidden, TimeLockLabyrinthPuzzle(level: level).isBoard(hidden) else { return "target" }
        guard case .escaped = TimeLockLabyrinthRun.physicalJudge(level, hidden) else { return "target" }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension LabyrinthCurriculumManifest {
    /// The standard seed: 0x0000_ab1b_4f9f_3fee, the archive's first-row seed `ab1b4f9f3fee` read as a UInt64 (spec
    /// Q6). Never changed after the digest pin.
    static let standardSeed: UInt64 = 0x0000_ab1b_4f9f_3fee

    /// The standard curriculum: id "time-lock-labyrinth", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `TimeLockLabyrinthCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once (10 hidden timelines, level builds and judgements).
    /// Deterministic.
    public static let standard: LabyrinthCurriculumManifest = {
        do {
            return try LabyrinthCurriculumManifest(id: "time-lock-labyrinth", seed: standardSeed,
                                                   shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band index 0
    /// `wait`, `open`; 1 adds `lock`, `vigil`; 2 `relay`, `crossfire`; 3 `bend`, `reach`; 4 `trio`, `cycle`.
    static let standardIdeas: [Set<LabyrinthIdea>] = {
        var added: [[LabyrinthIdea]] = []
        added.append([.wait, .open])
        added.append([.lock, .vigil])
        added.append([.relay, .crossfire])
        added.append([.bend, .reach])
        added.append([.trio, .cycle])
        var result: [Set<LabyrinthIdea>] = []
        var current: Set<LabyrinthIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The role pattern of `letters` ("f" free, "l" locked, in route order); a letter of no role is a programming
    /// error. Cost: O(letters).
    static func pattern(_ letters: String) -> [LabyrinthRole] {
        var roles: [LabyrinthRole] = []
        for letter in letters {
            guard let role = LabyrinthRole(rawValue: String(letter)) else {
                preconditionFailure("\(letter) names no role")
            }
            roles.append(role)
        }
        return roles
    }

    /// The role patterns of `list` (each a string of role letters), in order. Cost: O(total letters).
    static func patterns(_ list: [String]) -> [[LabyrinthRole]] {
        var result: [[LabyrinthRole]] = []
        for letters in list { result.append(pattern(letters)) }
        return result
    }

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the lead may change the attempts after
    /// the `probe-full` check, never above 10,000; the ranges may only narrow): first-gate, locked-door, two-gates,
    /// winding-hall, full-labyrinth.
    static let standardShapes: [LabyrinthBandShape] = {
        var shapes: [LabyrinthBandShape] = []
        shapes.append(LabyrinthBandShape(
            name: "first-gate", patterns: patterns(["f"]), loops: [2, 3], columns: 4...7, rows: 3...4, bent: false,
            route: nil, sentinels: 1...1, mostSentinels: 1, amplitudes: 1...2, hold: 0...1, walk: 1...2, moves: 1...2,
            slack: 4, mostLocked: 0, ideas: standardIdeas[0], attempts: 2_000))
        shapes.append(LabyrinthBandShape(
            name: "locked-door", patterns: patterns(["fl", "lf"]), loops: [3], columns: 5...8, rows: 3...5,
            bent: false, route: nil, sentinels: 1...1, mostSentinels: 1, amplitudes: 1...2, hold: 0...2, walk: 2...4,
            moves: 2...3, slack: 4, mostLocked: 1, ideas: standardIdeas[1], attempts: 2_000))
        shapes.append(LabyrinthBandShape(
            name: "two-gates", patterns: patterns(["ff"]), loops: [2, 3], columns: 6...9, rows: 3...5, bent: false,
            route: nil, sentinels: 1...1, mostSentinels: 2, amplitudes: 1...2, hold: 0...2, walk: 3...5, moves: 3...4,
            slack: 3, mostLocked: 0, ideas: standardIdeas[2], attempts: 2_000))
        shapes.append(LabyrinthBandShape(
            name: "winding-hall", patterns: patterns(["ff", "fff", "ffl", "flf", "lff"]), loops: [3, 4],
            columns: 5...7, rows: 4...6, bent: true, route: 8...14, sentinels: 1...2, mostSentinels: 2,
            amplitudes: 1...3, hold: 0...2, walk: 4...7, moves: 4...7, slack: 3, mostLocked: 1,
            ideas: standardIdeas[3], attempts: 2_000))
        shapes.append(LabyrinthBandShape(
            name: "full-labyrinth", patterns: patterns(["fff", "fffl", "fflf", "flff", "lfff"]), loops: [4, 5],
            columns: 6...8, rows: 5...7, bent: true, route: 10...16, sentinels: 1...2, mostSentinels: 3,
            amplitudes: 1...3, hold: 1...3, walk: 6...9, moves: 6...9, slack: 2, mostLocked: 1,
            ideas: standardIdeas[4], attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its hidden patterns, fewest-toggle witness, contrast, teaching tag
/// and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `band == index / 20`, `world == index / 10 + 1` and `tier == world`; a generated
/// entry's `slot` is its filler position 2 … 19 in its band and `attempt` its accepted attempt; an authored entry's
/// `slot` is its position 0 or 1 and `attempt` 0. Cost: O(1) to create. Deterministic.
public struct LabyrinthCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "tl-" and index + 1 in three digits).
    public let index: Int
    /// The band index, 0 … 4.
    public let band: Int
    /// The archive world, 1 … 10: index / 10 + 1.
    public let world: Int
    /// The complexity tier, equal to the world.
    public let tier: Int
    /// The generation position in the band, 0 … 19 (authored: its position 0 or 1).
    public let slot: Int
    /// The 0-based accepted attempt of the slot, 0 … attempts − 1 (authored: 0); equals the slot's rejections.
    public let attempt: Int
    /// Whether the level is one of the band's authored recipes.
    public let authored: Bool
    /// The checked level (its gate patterns are the walked start).
    public let level: TimeLockLabyrinthLevel
    /// The hidden patterns: the one escaping pattern set.
    public let target: LabyrinthPatterns
    /// The toggles from the start to the target in run order (free gate ascending, slot ascending).
    public let moves: [LabyrinthToggle]
    /// The fewest toggle count, `moves.count` (the Hamming distance from the start to the target).
    public let moveCount: Int
    /// The number of escaping pattern sets in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's work for this level.
    public let work: Int
    /// The repair rounds the level's construction made, 0 … 8 (0 for authored levels).
    public let repairs: Int
    /// The target's first listed toggle, after which the traveler does not escape, and the judgement it earns
    /// (required: acceptance refuses a witness without one, P6).
    public let contrast: LabyrinthContrast
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: LabyrinthIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner` (kept out of the digest).
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1). Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: TimeLockLabyrinthLevel, target: LabyrinthPatterns, moves: [LabyrinthToggle], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: LabyrinthContrast, idea: LabyrinthIdea?,
                note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.world = world
        self.tier = tier
        self.slot = slot
        self.attempt = attempt
        self.authored = authored
        self.level = level
        self.target = target
        self.moves = moves
        self.moveCount = moveCount
        self.solutionCount = solutionCount
        self.work = work
        self.repairs = repairs
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
///
/// Range: any values (``decode(_:)`` and the compiler produce checked ones). Cost: O(1) to create. Deterministic.
public struct TimeLockLabyrinthCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "TimeLockLabyrinthCurriculum" with extension "json".
    public static let resourceName: String = "TimeLockLabyrinthCurriculum"
    /// The level id prefix: "tl" (ids tl-001 … tl-100).
    static let idPrefix: String = "tl"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [LabyrinthCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation (stored with sorted keys).
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [LabyrinthCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target
    /// line>" (spec Q9; see the file header): 64 lowercase hex characters.
    ///
    /// Range: any catalog (an empty one hashes its id alone). Deterministic on every platform.
    /// Cost: O(entries · level size).
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The world of catalog index `index`: index / 10 + 1. Cost: O(1).
    static func world(of index: Int) -> Int {
        index / 10 + 1
    }

    /// The band index of catalog index `index`: index / 20. Cost: O(1).
    static func band(of index: Int) -> Int {
        index / LabyrinthCurriculumManifest.perBand
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    static func isAuthored(_ index: Int) -> Bool {
        index % LabyrinthCurriculumManifest.perBand < LabyrinthCurriculumManifest.authoredPerBand
    }

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 2 010".
    static func digestLine(_ entry: LabyrinthCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The witness stored in `entry`, as `TimeLockLabyrinthReplay.verify` takes it: target, moves, `changedEntries`
    /// the move count, solution count, work, the contrast; no certificate (the stored form keeps none) and
    /// `contradictsFlag` false.
    static func witness(_ entry: LabyrinthCurriculumEntry) -> LabyrinthWitness {
        LabyrinthWitness(target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                         solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                         certificate: nil, contradictsFlag: false)
    }

    /// The stored form: a `CurriculumDocument` of schema 1 encoded by `CanonicalJSON.encoder` (sorted keys, no
    /// whitespace), then one LF (see the file header).
    ///
    /// Range: any catalog. Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// Decodes and checks a stored catalog through `CurriculumDocument.decodeCatalog`, in the order D1 … D17 of the
    /// file header: the shared document (D1 unreadable → `resource`; D2 schema → `schema(n)`; D3 malformed fields, P6
    /// a missing contrast, D4 a noncanonical seed → `resource`); per entry D5 a refused level or a level id other
    /// than tl-NNN, D6 an unknown idea, D7 a row that names no gate or slot, P1 a row of a locked gate, D8 a wrong
    /// move count, a target that is no board, P2 a target that does not escape, D9 P3 rows other than the
    /// start-to-target differences in run order, D10 a contrast row or reason, P4 a contrast that is not the target's
    /// first listed toggle, D11 a slot, attempt or repair count out of range (P5: above
    /// `TimeLockLabyrinthCompiler.maxRepairs`) or a solution count other than 1, D12 a witness that does not verify,
    /// D13 a wrong world or tier → `resource`; D14 … D16 the catalog positions → `resource`; D17 digest → `digest`.
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, two judgements, one move list and one
    /// witness verification (a replay through the puzzle and the play); no solve. Deterministic.
    /// - Throws: ``LabyrinthCurriculumError/resource``, ``LabyrinthCurriculumError/schema(_:)`` or
    ///   ``LabyrinthCurriculumError/digest``.
    public static func decode(_ data: Data) throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: LabyrinthCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(LabyrinthCurriculumError)
                -> TimeLockLabyrinthCurriculum in
                var entries: [LabyrinthCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                try TimeLockLabyrinthCurriculum.checkPositions(entries)
                return TimeLockLabyrinthCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                   rejections: document.rejections)
            },
            digest: { (catalog: TimeLockLabyrinthCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `TimeLockLabyrinthCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``LabyrinthCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(LabyrinthCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The catalog-level checks after the entries (D14 … D16): exactly 5 × 20 entries, each at its own index, in band
    /// index / 20, authored exactly at index mod 20 < 2, with an idea and a note exactly when authored; else
    /// `resource`.
    static func checkPositions(_ entries: [LabyrinthCurriculumEntry]) throws(LabyrinthCurriculumError) {
        let expected: Int = LabyrinthCurriculumManifest.bandCount * LabyrinthCurriculumManifest.perBand
        guard entries.count == expected else { throw .resource }
        for position in 0..<entries.count {
            let entry: LabyrinthCurriculumEntry = entries[position]
            guard entry.index == position, entry.band == band(of: position) else { throw .resource }
            let authored: Bool = isAuthored(position)
            guard entry.authored == authored else { throw .resource }
            guard (entry.idea != nil) == authored, (entry.note != nil) == authored else { throw .resource }
        }
    }

    // MARK: Stored text

    /// The toggle of a stored row on `level` (D7), or nil unless `gate` names a gate of the level
    /// (`TimeLockLabyrinthRun.gate(_:id:)`, the exact inverse of `gateID`), `slot` lies in 0 ..< loop and the gate is
    /// not locked (P1). Cost: O(id length + locked). Deterministic.
    static func toggle(gate: String, slot: Int, level: TimeLockLabyrinthLevel) -> LabyrinthToggle? {
        guard let index = TimeLockLabyrinthRun.gate(level, id: gate) else { return nil }
        guard slot >= 0, slot < level.loop, !level.locked.contains(index) else { return nil }
        return LabyrinthToggle(gate: index, slot: slot)
    }

    /// The toggles from `start` to `target` on `level` (D9, P3): the toggles of `TimeLockLabyrinthRun.moves(level,
    /// start)` whose slot (open or not) differs between the two pattern sets, in that order. A pattern shorter than
    /// the loop reads its missing slots as closed. Cost: O(free gates · loop). Deterministic.
    static func differences(_ level: TimeLockLabyrinthLevel, from start: LabyrinthPatterns,
                            to target: LabyrinthPatterns) -> [LabyrinthToggle] {
        var result: [LabyrinthToggle] = []
        for toggle in TimeLockLabyrinthRun.moves(level, start) {
            let before: Bool = start.isOpen(toggle.gate, atTick: toggle.slot, loop: level.loop)
            let after: Bool = target.isOpen(toggle.gate, atTick: toggle.slot, loop: level.loop)
            if before != after { result.append(toggle) }
        }
        return result
    }

    /// The contrast of a stored toggle and reason at `target` (D10), or nil unless the toggle is a legal move at the
    /// target (`TimeLockLabyrinthRun.applied`), the toggled patterns do not escape (`physicalJudge`), `reason` is that
    /// judgement's `canonicalText`, and the toggle is the target's first listed toggle
    /// (`TimeLockLabyrinthPuzzle.moves(in:)`, P4). Cost: one run. Deterministic.
    static func contrast(move: LabyrinthToggle, reason: String, target: LabyrinthPatterns,
                         level: TimeLockLabyrinthLevel) -> LabyrinthContrast? {
        guard let moved = TimeLockLabyrinthRun.applied(level, target, move) else { return nil }
        let judgement: LabyrinthJudgement = TimeLockLabyrinthRun.physicalJudge(level, moved)
        if case .escaped = judgement { return nil }
        guard judgement.canonicalText == reason else { return nil }
        guard TimeLockLabyrinthPuzzle(level: level).moves(in: target).first == move else { return nil }
        return LabyrinthContrast(move: move, reason: judgement)
    }

    // MARK: Stored form

    /// A stored move row: ["g<k>", slot] (a string and an integer; the values are checked against the level by
    /// ``value(level:)``, not at decode).
    struct StoredMove: Codable, Sendable, Equatable {
        /// The gate id, "g<k>".
        let gate: String
        /// The loop slot.
        let slot: Int

        /// The row of the given parts, unchecked.
        init(gate: String, slot: Int) {
            self.gate = gate
            self.slot = slot
        }

        /// The row of `toggle` on `level`; a gate without an id (never in a compiled entry) is stored as "".
        init(_ toggle: LabyrinthToggle, level: TimeLockLabyrinthLevel) {
            gate = TimeLockLabyrinthRun.gateID(level, gate: toggle.gate) ?? ""
            slot = toggle.slot
        }

        /// Decodes the unkeyed row; a row with another length or kind of value throws.
        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            gate = try row.decode(String.self)
            slot = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath,
                                          debugDescription: "a move row has a gate id and a slot"))
            }
        }

        /// Encodes the unkeyed row [gate, slot].
        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(gate)
            try row.encode(slot)
        }

        /// The checked toggle on `level`, or nil (see ``TimeLockLabyrinthCurriculum/toggle(gate:slot:level:)``).
        func value(level: TimeLockLabyrinthLevel) -> LabyrinthToggle? {
            TimeLockLabyrinthCurriculum.toggle(gate: gate, slot: slot, level: level)
        }
    }

    /// The stored contrast: the move row and the judgement's `canonicalText`.
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The move row.
        let move: StoredMove
        /// The judgement's `canonicalText`.
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object, `contrast` is required (P6), `target` the
    /// patterns' synthesized encoding {"gates": [[…], …]}.
    struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let slot: Int
        let attempt: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: LabyrinthPatterns
        let moves: [StoredMove]
        let moveCount: Int
        let solutionCount: Int
        let work: Int
        let repairs: Int
        let contrast: StoredContrast
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        /// The stored form of `entry`.
        init(_ entry: LabyrinthCurriculumEntry) {
            index = entry.index
            band = entry.band
            world = entry.world
            tier = entry.tier
            slot = entry.slot
            attempt = entry.attempt
            authored = entry.authored
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = entry.target
            var rows: [StoredMove] = []
            rows.reserveCapacity(entry.moves.count)
            for move in entry.moves { rows.append(StoredMove(move, level: entry.level)) }
            moves = rows
            moveCount = entry.moveCount
            solutionCount = entry.solutionCount
            work = entry.work
            repairs = entry.repairs
            contrast = StoredContrast(move: StoredMove(entry.contrast.move, level: entry.level),
                                      reason: entry.contrast.reason.canonicalText)
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking in the decode order of the file header: (D5) the level through its own decoder
        /// (its canonical bytes) and its id; (D6) the idea; (D7) the rows against the level (P1); (D8) the move count,
        /// the target a board that escapes (P2); (D9) the rows exactly the start-to-target differences (P3); (D10)
        /// the contrast (P4); (D11) the slot, attempt, repair (P5) and solution counts; (D12) the witness
        /// (`TimeLockLabyrinthReplay.verify`); (D13) the world and the tier.
        func entry() throws(LabyrinthCurriculumError) -> LabyrinthCurriculumEntry {
            // D5
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: TimeLockLabyrinthLevel
            do { decoded = try TimeLockLabyrinthLevel.decode(levelData) } catch { throw .resource }
            let id: String = CurriculumText.levelID(prefix: TimeLockLabyrinthCurriculum.idPrefix, index: index)
            guard decoded.id == id else { throw .resource }
            // D6
            var tag: LabyrinthIdea? = nil
            if let idea {
                guard let known = LabyrinthIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            // D7, P1
            var list: [LabyrinthToggle] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let toggle = row.value(level: decoded) else { throw .resource }
                list.append(toggle)
            }
            // D8, P2
            guard moveCount == list.count else { throw .resource }
            guard TimeLockLabyrinthPuzzle(level: decoded).isBoard(target) else { throw .resource }
            guard case .escaped = TimeLockLabyrinthRun.physicalJudge(decoded, target) else { throw .resource }
            // D9, P3
            let expected: [LabyrinthToggle] = TimeLockLabyrinthCurriculum.differences(
                decoded, from: decoded.startPatterns, to: target)
            guard list == expected else { throw .resource }
            // D10, P4
            guard let move = contrast.move.value(level: decoded),
                  let breaking = TimeLockLabyrinthCurriculum.contrast(move: move, reason: contrast.reason,
                                                                      target: target, level: decoded) else {
                throw .resource
            }
            // D11, P5
            guard slot >= 0, slot < LabyrinthCurriculumManifest.perBand, attempt >= 0, repairs >= 0,
                  repairs <= TimeLockLabyrinthCompiler.maxRepairs else {
                throw .resource
            }
            guard solutionCount == 1 else { throw .resource }
            let entry: LabyrinthCurriculumEntry = LabyrinthCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: target, moves: list, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            // D12
            guard TimeLockLabyrinthReplay.verify(decoded, witness: TimeLockLabyrinthCurriculum.witness(entry)) else {
                throw .resource
            }
            // D13
            guard world == TimeLockLabyrinthCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
