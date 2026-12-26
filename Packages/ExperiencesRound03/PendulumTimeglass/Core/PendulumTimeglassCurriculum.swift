// PendulumTimeglassCurriculum — feature R03-G19-03 T-R03G1903-007, 010, 019 (agent B) (FR-R03G1903-001, -003, -010
// … -012; SC-R03G1903-001, -004, -007; spec Q1 … Q9 and the clarify session; research D10 … D13; data-model.md;
// contracts/curriculum.md). The curriculum of Pendulum Timeglass: the teaching ideas, the pendulum roles, the recipes
// (authored and generated levels are both built from a recipe by `PendulumTimeglassCompiler`), the five band shapes,
// the manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored
// JSON resource. Tests: T-R03G1903-006, 009, 013, 014, 018 (`PendulumTimeglassCurriculumTests`). Modelled on
// Wavefront Weaver's curriculum (R03-G18-03) and Photon Orchard's (R03-G17-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; patterns non-empty, each
// 1 … 4 roles with at least one free; loops non-empty, each 2 … 8; amplitudes within 1 … 4; overlap within 0 … 2;
// margin within 0 … 4; ticks within 1 … 120 with its lower bound at least the largest loop; before within 0 … 4 with
// its upper bound at most ticks.lowerBound; after within 0 … 4 with ticks.upperBound + after.upperBound ≤ 120;
// mostLocked 0 … 3; walk within 1 … 40; moves within 1 … 12 with moves.upper ≤ walk.upper; slack 0 … 10; attempts
// 1 … 10,000 (ranges through `CurriculumText.isWithin`; `ideas` take any value). Each is a single-field test with no
// earlier test implying it (the ticks, before, after and moves tests also read already checked fields), so a shape
// valid but for one field reports that field. Per authored recipe, in order (`recipe(index:reason:)`): a start equal
// to the hidden schedule ("start"; checked before the build, which would otherwise refuse it first as
// `startSolved`); the level at the start through `PendulumTimeglassCompiler.level(from:id:budget:)` with id "pt-key"
// and budget 40 (reason the refused rule's reason code, for example "r3-g19.width" or "r3-g19.startSolved"); a hidden
// schedule that is no board of that level (`PendulumTimeglassPuzzle(level:).isBoard(_:)`: its slot count, sorted
// distinct indices of pendulums and the locked pendulums' holds) or that `PendulumTimeglassRun.physicalJudge` does not
// synchronize ("target", one reason for both); slack 0 … 10 ("slack"); an idea ("idea", before the note); a note of
// 1 … 80 characters ("note"). Whether an authored level is fair (a settled probe with 0 repair rounds, a certificate,
// a contrast, a verifying witness, its ideas taught, no repeated key) is the compiler's authored check
// (`compileBand` refuses the whole band with `recipe(index:reason:)`).
//
// Stored form (schema 1, spec Q8): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason}: the move as a row,
// the reason the judgement's `canonicalText`; required, P6), `idea` and `note` (absent when nil), `index`, `level` (the
// level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`,
// `moves` (rows ["p<k>", slot], the pendulum id of `PendulumTimeglassRun.pendulumID`), `palette`, `repairs`, `slot`,
// `solutionCount`, `target` (the hidden schedule's synthesized encoding {"holds": [[…], …]}), `tier`, `variety` (JSON
// numbers), `work` (the witness's visited search nodes) and `world`. No certificate is stored. The digest (spec Q9) is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines "<fingerprint>
// <moveCount> <target line>": the fingerprint of the stored level (id pt-NNN, the walked start, budget moves + slack)
// and the hidden schedule's `TimeglassSchedule.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`; spec "Stored catalog refusals" D1 … D17): the document (D1
// unreadable bytes or no schema → `resource`; D2 a schema other than 1 → `schema(n)`; D3 a missing or mistyped field,
// P6 a missing `contrast` included, or D4 a seed that is not the canonical 16 hex digits → `resource`); then per entry,
// in order: (D5) a level that `PendulumTimeglassLevel.decode` refuses after the stored object is re-encoded with
// `CanonicalJSON` (noncanonical bytes included), or a level id other than `CurriculumText.levelID(prefix: "pt",
// index:)` of the entry's index; (D6) an unknown idea; (D7) a move row that names no pendulum
// (`PendulumTimeglassRun.pendulum(_:id:)`) or a slot outside 0 ..< loop, P1 a row of a locked pendulum; (D8) a move
// count other than the rows' count, a target that is no board (`PendulumTimeglassPuzzle.isBoard`), P2 a target that
// `physicalJudge` does not synchronize; (D9) P3 rows other than exactly the toggles of
// `PendulumTimeglassRun.moves(level, start)` whose entry differs between the start and the target, in that order;
// (D10) a contrast whose row fails D7,
// that `PendulumTimeglassRun.applied` refuses, whose reason is not the `canonicalText` of `physicalJudge` after the
// toggle (a synchronized one included), or P4 that is not the target's first listed toggle
// (`PendulumTimeglassPuzzle.moves(in:)`); (D11) a slot outside 0 ..< 20, a negative attempt or repair count, P5 a
// repair count above 8, a solution count other than 1; (D12) a witness that `PendulumTimeglassReplay.verify` refuses (a
// budget below the moves; a level marked `certifiedImpossible`); (D13) a world other than index / 10 + 1 or a tier
// other than the world → `resource`. Then over the catalog (`checkPositions`): (D14) an entry count other than 100,
// (D15) an entry whose index is not its position or whose band is not index / 20, (D16) an entry whose `authored` is
// not (index mod 20 < 2), or whose idea and note are not present exactly when authored → `resource`; last (D17) a
// stored digest that differs from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random
// source.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (band index 0 … 4): `hold`, `release`
/// 0; `lock`, `dodge` 1; `duet`, `window` 2; `trio`, `reach` 3; `quartet`, `cycle` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum TimeglassIdea: String, Sendable, Codable, CaseIterable {
    /// A witness toggle that adds a hold.
    case hold
    /// A witness toggle that removes a hold.
    case release
    /// A locked pendulum.
    case lock
    /// A start whose physical judgement is a contact.
    case dodge
    /// 2 or more free pendulums.
    case duet
    /// A target window of 2 or more ticks.
    case window
    /// 3 or more pendulums.
    case trio
    /// An amplitude of 3 or more.
    case reach
    /// 4 pendulums.
    case quartet
    /// A loop of 5 or more slots.
    case cycle
}

/// The role of a pendulum in a band pattern (spec Q2 step 1): free (the player toggles its holds) or locked (its holds
/// are level data).
///
/// Range: the two cases, stored as the letters "f" and "l". Cost: O(1). Deterministic.
public enum TimeglassRole: String, Sendable, Codable, CaseIterable {
    /// Free: its holds are the player's to toggle.
    case free = "f"
    /// Locked: its holds are fixed level data.
    case locked = "l"

    /// Whether a pendulum of this role is locked. Cost: O(1). Deterministic.
    public var isLocked: Bool {
        self == .locked
    }
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (spec Q2, Q3).
///
/// Ranges: `width` 2 … 24; 1 … 4 pendulums given by five equal-length lists in index order (pivot, amplitude 1 … 4,
/// start offset −A … A, start direction ±1, mark on its own track); `loop` 2 … 8; `window` [first, last] with the
/// level's horizon `last` (at most 120); `locked` sorted pendulum indices, never every pendulum; `hidden` the hidden
/// (synchronizing) schedule and `start` the level's start holds, each `loop` slots, a locked pendulum held in the same
/// slots in both; `slack` 0 … 10; `note` 1 … 80 characters. Checked by
/// ``TimeglassCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer
/// when the compiler builds a level. Cost: O(1) to create. Deterministic.
public struct TimeglassRecipe: Sendable, Equatable {
    /// The line width: 2 … 24 positions.
    public let width: Int
    /// The pivot of every pendulum, in index order.
    public let pivots: [Int]
    /// The amplitude of every pendulum, 1 … 4.
    public let amplitudes: [Int]
    /// The start offset of every pendulum, −A … A.
    public let offsets: [Int]
    /// The start direction of every pendulum, +1 or −1.
    public let directions: [Int]
    /// The mark of every pendulum, on its own track.
    public let marks: [Int]
    /// The loop length: 2 … 8 slots.
    public let loop: Int
    /// The target window [first, last]; the level's horizon is `last`.
    public let window: [Int]
    /// The locked pendulums, sorted ascending, never every pendulum.
    public let locked: [Int]
    /// The hidden schedule: the level's only synchronizing schedule (a locked pendulum's holds are level data).
    public let hidden: TimeglassSchedule
    /// The level's start holds (a draft carries start = hidden until the walk).
    public let start: TimeglassSchedule
    /// The extra toggles of the budget: budget = moves + slack (at most 40), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: TimeglassIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1). Deterministic.
    public init(width: Int, pivots: [Int], amplitudes: [Int], offsets: [Int], directions: [Int], marks: [Int],
                loop: Int, window: [Int], locked: [Int], hidden: TimeglassSchedule, start: TimeglassSchedule,
                slack: Int, idea: TimeglassIdea? = nil, note: String? = nil) {
        self.width = width
        self.pivots = pivots
        self.amplitudes = amplitudes
        self.offsets = offsets
        self.directions = directions
        self.marks = marks
        self.loop = loop
        self.window = window
        self.locked = locked
        self.hidden = hidden
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", Q2).
///
/// Ranges (checked by the manifest in this order): see the file header. Cost: O(1) to create. Deterministic.
public struct TimeglassBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The role patterns a draft draws from (one role per pendulum, in index order): non-empty, each 1 … 4 roles with
    /// at least one free.
    public let patterns: [[TimeglassRole]]
    /// The loop lengths a draft draws from: non-empty, each 2 … 8.
    public let loops: [Int]
    /// The amplitude range of every pendulum, within 1 … 4.
    public let amplitudes: ClosedRange<Int>
    /// The overlap range of neighbouring tracks, within 0 … 2.
    public let overlap: ClosedRange<Int>
    /// The margin range at the line's ends, within 0 … 4.
    public let margin: ClosedRange<Int>
    /// The synchronizing tick range T, within 1 … 120, its lower bound at least the largest loop.
    public let ticks: ClosedRange<Int>
    /// The window widening before T, within 0 … 4, its upper bound at most `ticks.lowerBound`.
    public let before: ClosedRange<Int>
    /// The window widening after T, within 0 … 4, with `ticks.upperBound + after.upperBound` ≤ 120.
    public let after: ClosedRange<Int>
    /// The most locked pendulums after the repair, 0 … 3.
    public let mostLocked: Int
    /// The walk length range of the start, within 1 … 40.
    public let walk: ClosedRange<Int>
    /// The move range of generated levels (the solver's fewest toggles), within 1 … 12, its upper bound at most
    /// `walk.upperBound`.
    public let moves: ClosedRange<Int>
    /// The extra toggles of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use.
    public let ideas: Set<TimeglassIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas| + |patterns| + |loops|).
    /// Deterministic.
    public init(name: String, patterns: [[TimeglassRole]], loops: [Int], amplitudes: ClosedRange<Int>,
                overlap: ClosedRange<Int>, margin: ClosedRange<Int>, ticks: ClosedRange<Int>,
                before: ClosedRange<Int>, after: ClosedRange<Int>, mostLocked: Int, walk: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, ideas: Set<TimeglassIdea>, attempts: Int) {
        self.name = name
        self.patterns = patterns
        self.loops = loops
        self.amplitudes = amplitudes
        self.overlap = overlap
        self.margin = margin
        self.ticks = ticks
        self.before = before
        self.after = after
        self.mostLocked = mostLocked
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g19.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum TimeglassCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (band index 0 … 4) and the field name that is out of range ("band" for a band outside the
    /// manifest, "position" for a slot outside a band's generated slots).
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

    /// The stable reason code of every refusal: "r3-g19.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g19.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension TimeglassCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension TimeglassCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct TimeglassCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with and every duplicate fingerprint is taken at: "pt-key".
    static let keyID: String = "pt-key"
    /// The budget an authored recipe is checked with: 40 (`PendulumTimeglassLevel.maxBudget`).
    static let keyBudget: Int = PendulumTimeglassLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a pattern's role count: 1 … 4 (`PendulumTimeglassLevel.maxPendulums`).
    static let patternBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxPendulums
    /// The bounds of a loop: 2 … 8 (`PendulumTimeglassLevel.minLoop` … `maxLoop`).
    static let loopBounds: ClosedRange<Int> = PendulumTimeglassLevel.minLoop...PendulumTimeglassLevel.maxLoop
    /// The bounds of an amplitude: 1 … 4 (`PendulumTimeglassLevel.maxAmplitude`).
    static let amplitudeBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxAmplitude
    /// The bounds of a band's track overlap: 0 … 2.
    static let overlapBounds: ClosedRange<Int> = 0...2
    /// The bounds of a band's margin: 0 … 4.
    static let marginBounds: ClosedRange<Int> = 0...4
    /// The bounds of a synchronizing tick: 1 … 120 (`PendulumTimeglassLevel.maxHorizon`).
    static let tickBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxHorizon
    /// The bounds of a window widening before or after T: 0 … 4.
    static let wideningBounds: ClosedRange<Int> = 0...4
    /// The bounds of a band's most locked pendulums: 0 … 3.
    static let lockedBounds: ClosedRange<Int> = 0...3
    /// The bounds of a band's walk length: 1 … 40 (`PendulumTimeglassLevel.maxBudget`).
    static let walkBounds: ClosedRange<Int> = 1...PendulumTimeglassLevel.maxBudget
    /// The bounds of a band's move range and of an authored level's moves: 1 … 12.
    static let moveBounds: ClosedRange<Int> = 1...12
    /// The bounds of a slack: 0 … 10.
    static let slackBounds: ClosedRange<Int> = 0...10
    /// The bounds of a band's attempts per level: 1 … 10,000.
    static let attemptBounds: ClosedRange<Int> = 1...10_000

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [TimeglassBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [TimeglassRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build, one board check and one physical judgement (at most 480 shuttle steps). Deterministic.
    /// - Throws: the first ``TimeglassCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [TimeglassBandShape],
                authored: [TimeglassRecipe]) throws(TimeglassCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: TimeglassCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// Whether `pattern` is a role pattern: 1 … 4 roles with at least one free.
    static func isPattern(_ pattern: [TimeglassRole]) -> Bool {
        guard patternBounds.contains(pattern.count) else { return false }
        for role in pattern where role == .free { return true }
        return false
    }

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Each test reads one field
    /// (ticks also reads the already checked loops, before and after the already checked ticks, moves the already
    /// checked walk), so a shape that is valid but for one field reports that field.
    static func shapeProblem(_ shape: TimeglassBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if shape.patterns.isEmpty { return "patterns" }
        for pattern in shape.patterns where !isPattern(pattern) { return "patterns" }
        if shape.loops.isEmpty { return "loops" }
        for loop in shape.loops where !loopBounds.contains(loop) { return "loops" }
        if !CurriculumText.isWithin(shape.amplitudes, amplitudeBounds) { return "amplitudes" }
        if !CurriculumText.isWithin(shape.overlap, overlapBounds) { return "overlap" }
        if !CurriculumText.isWithin(shape.margin, marginBounds) { return "margin" }
        let largestLoop: Int = shape.loops.max() ?? loopBounds.upperBound
        if !CurriculumText.isWithin(shape.ticks, tickBounds) || shape.ticks.lowerBound < largestLoop {
            return "ticks"
        }
        if !CurriculumText.isWithin(shape.before, wideningBounds) || shape.before.upperBound > shape.ticks.lowerBound {
            return "before"
        }
        if !CurriculumText.isWithin(shape.after, wideningBounds)
            || shape.ticks.upperBound + shape.after.upperBound > tickBounds.upperBound {
            return "after"
        }
        if !lockedBounds.contains(shape.mostLocked) { return "mostLocked" }
        if !CurriculumText.isWithin(shape.walk, walkBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) || shape.moves.upperBound > shape.walk.upperBound {
            return "moves"
        }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: TimeglassRecipe) -> String? {
        if recipe.start == recipe.hidden { return "start" }
        let level: PendulumTimeglassLevel
        do throws(PendulumTimeglassError) {
            level = try PendulumTimeglassCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        guard PendulumTimeglassPuzzle(level: level).isBoard(recipe.hidden) else { return "target" }
        guard case .synced = PendulumTimeglassRun.physicalJudge(level, recipe.hidden) else { return "target" }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension TimeglassCurriculumManifest {
    /// The standard seed: 0x0000_0a0f_b0d5_3eea, the archive's first-row seed `0a0fb0d53eea` read as a UInt64 (spec
    /// Q6).
    static let standardSeed: UInt64 = 0x0000_0a0f_b0d5_3eea

    /// The standard curriculum: id "pendulum-timeglass", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `PendulumTimeglassCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once (10 level builds and judgements). Deterministic.
    public static let standard: TimeglassCurriculumManifest = {
        do {
            return try TimeglassCurriculumManifest(id: "pendulum-timeglass", seed: standardSeed,
                                                   shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band index 0
    /// `hold`, `release`; 1 adds `lock`, `dodge`; 2 `duet`, `window`; 3 `trio`, `reach`; 4 `quartet`, `cycle`.
    static let standardIdeas: [Set<TimeglassIdea>] = {
        var added: [[TimeglassIdea]] = []
        added.append([.hold, .release])
        added.append([.lock, .dodge])
        added.append([.duet, .window])
        added.append([.trio, .reach])
        added.append([.quartet, .cycle])
        var result: [Set<TimeglassIdea>] = []
        var current: Set<TimeglassIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The role pattern of `letters` ("f" free, "l" locked, in pendulum order); a letter of no role is a programming
    /// error. Cost: O(letters).
    static func pattern(_ letters: String) -> [TimeglassRole] {
        var roles: [TimeglassRole] = []
        for letter in letters {
            guard let role = TimeglassRole(rawValue: String(letter)) else {
                preconditionFailure("\(letter) names no role")
            }
            roles.append(role)
        }
        return roles
    }

    /// The role patterns of `list` (each a string of role letters), in order. Cost: O(total letters).
    static func patterns(_ list: [String]) -> [[TimeglassRole]] {
        var result: [[TimeglassRole]] = []
        for letters in list { result.append(pattern(letters)) }
        return result
    }

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the lead may change the attempts after
    /// the `probe-full` check, never above 10,000; the ranges may only narrow): first-swing, held-neighbour, two-hands,
    /// three-shadows, full-timeglass (band index 2's `mostLocked` 0, clarify).
    static let standardShapes: [TimeglassBandShape] = {
        var shapes: [TimeglassBandShape] = []
        shapes.append(TimeglassBandShape(
            name: "first-swing", patterns: patterns(["f"]), loops: [2, 3], amplitudes: 1...2, overlap: 0...0,
            margin: 0...2, ticks: 3...10, before: 0...0, after: 0...0, mostLocked: 0, walk: 1...2, moves: 1...2,
            slack: 4, ideas: standardIdeas[0], attempts: 2_000))
        shapes.append(TimeglassBandShape(
            name: "held-neighbour", patterns: patterns(["fl", "lf"]), loops: [3, 4], amplitudes: 1...2,
            overlap: 1...2, margin: 0...1, ticks: 4...12, before: 0...0, after: 0...0, mostLocked: 1, walk: 2...4,
            moves: 2...4, slack: 4, ideas: standardIdeas[1], attempts: 2_000))
        shapes.append(TimeglassBandShape(
            name: "two-hands", patterns: patterns(["ff"]), loops: [3, 4], amplitudes: 1...2, overlap: 1...2,
            margin: 0...1, ticks: 4...10, before: 0...1, after: 0...1, mostLocked: 0, walk: 3...5, moves: 3...5,
            slack: 3, ideas: standardIdeas[2], attempts: 2_000))
        shapes.append(TimeglassBandShape(
            name: "three-shadows", patterns: patterns(["fff", "ffl", "flf", "lff"]), loops: [3, 4],
            amplitudes: 2...3, overlap: 1...2, margin: 0...1, ticks: 4...10, before: 0...1, after: 0...1,
            mostLocked: 2, walk: 4...7, moves: 4...7, slack: 3, ideas: standardIdeas[3], attempts: 2_000))
        shapes.append(TimeglassBandShape(
            name: "full-timeglass", patterns: patterns(["fff", "fffl", "fflf", "flff", "lfff"]), loops: [4, 5],
            amplitudes: 2...3, overlap: 1...2, margin: 0...1, ticks: 5...9, before: 0...1, after: 0...1,
            mostLocked: 2, walk: 6...9, moves: 6...9, slack: 2, ideas: standardIdeas[4], attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its hidden schedule, fewest-toggle witness, contrast, teaching tag
/// and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `band == index / 20`, `world == index / 10 + 1` and `tier == world`; a generated
/// entry's `slot` is its filler position 2 … 19 in its band and `attempt` its accepted attempt; an authored entry's
/// `slot` is its position 0 or 1 and `attempt` 0. Cost: O(1) to create. Deterministic.
public struct TimeglassCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "pt-" and index + 1 in three digits).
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
    /// The checked level (its start holds are the walked start).
    public let level: PendulumTimeglassLevel
    /// The hidden schedule: the one synchronizing schedule.
    public let target: TimeglassSchedule
    /// The toggles from the start to the target in the solver's order (free pendulum ascending, slot ascending).
    public let moves: [TimeglassToggle]
    /// The fewest toggle count, `moves.count`.
    public let moveCount: Int
    /// The number of synchronizing schedules in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's work for this level: its visited search nodes.
    public let work: Int
    /// The repair rounds the level's construction made, 0 … 8 (0 for authored levels).
    public let repairs: Int
    /// The target's first listed toggle, after which the bobs do not synchronize, and the judgement it earns
    /// (required: acceptance refuses a witness without one, P6).
    public let contrast: TimeglassContrast
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: TimeglassIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1). Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: PendulumTimeglassLevel, target: TimeglassSchedule, moves: [TimeglassToggle], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: TimeglassContrast, idea: TimeglassIdea?,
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
public struct PendulumTimeglassCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "PendulumTimeglassCurriculum" with extension "json".
    public static let resourceName: String = "PendulumTimeglassCurriculum"
    /// The level id prefix: "pt" (ids pt-001 … pt-100).
    static let idPrefix: String = "pt"
    /// The most repair rounds a stored entry may carry: 8 (P5).
    static let maxRepairs: Int = 8

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [TimeglassCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [TimeglassCurriculumEntry], rejections: [String: Int]) {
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
        index / TimeglassCurriculumManifest.perBand
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    static func isAuthored(_ index: Int) -> Bool {
        index % TimeglassCurriculumManifest.perBand < TimeglassCurriculumManifest.authoredPerBand
    }

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 2 0|0".
    static func digestLine(_ entry: TimeglassCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The witness stored in `entry`, as `PendulumTimeglassReplay.verify` takes it: target, moves, `changedEntries`
    /// the move count, solution count, work, the contrast; no certificate (the stored form keeps none) and
    /// `contradictsFlag` false.
    static func witness(_ entry: TimeglassCurriculumEntry) -> TimeglassWitness {
        TimeglassWitness(target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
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
    /// than pt-NNN, D6 an unknown idea, D7 a row that names no pendulum or slot, P1 a row of a locked pendulum, D8 a
    /// wrong move count, a target that is no board, P2 a target that does not synchronize, D9 P3 rows other than the
    /// start-to-target differences in run order, D10 a contrast row or reason, P4 a contrast that is not the target's
    /// first listed toggle, D11 a slot, attempt or repair count out of range (P5: above 8) or a solution count other
    /// than 1, D12 a witness that does not verify, D13 a wrong world or tier → `resource`; D14 … D16 the catalog
    /// positions → `resource`; D17 digest → `digest`.
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, two judgements, one move list and one
    /// witness verification (a replay through the puzzle and the play); no solve. Deterministic.
    /// - Throws: ``TimeglassCurriculumError/resource``, ``TimeglassCurriculumError/schema(_:)`` or
    ///   ``TimeglassCurriculumError/digest``.
    public static func decode(_ data: Data) throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: TimeglassCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(TimeglassCurriculumError)
                -> PendulumTimeglassCurriculum in
                var entries: [TimeglassCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                try PendulumTimeglassCurriculum.checkPositions(entries)
                return PendulumTimeglassCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                   rejections: document.rejections)
            },
            digest: { (catalog: PendulumTimeglassCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `PendulumTimeglassCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``TimeglassCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s
    ///   error.
    public static func load() throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(TimeglassCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The catalog-level checks after the entries (D14 … D16): exactly 5 × 20 entries, each at its own index, in band
    /// index / 20, authored exactly at index mod 20 < 2, with an idea and a note exactly when authored; else
    /// `resource`.
    static func checkPositions(_ entries: [TimeglassCurriculumEntry]) throws(TimeglassCurriculumError) {
        let expected: Int = TimeglassCurriculumManifest.bandCount * TimeglassCurriculumManifest.perBand
        guard entries.count == expected else { throw .resource }
        for position in 0..<entries.count {
            let entry: TimeglassCurriculumEntry = entries[position]
            guard entry.index == position, entry.band == band(of: position) else { throw .resource }
            let authored: Bool = isAuthored(position)
            guard entry.authored == authored else { throw .resource }
            guard (entry.idea != nil) == authored, (entry.note != nil) == authored else { throw .resource }
        }
    }

    // MARK: Stored text

    /// The toggle of a stored row on `level` (D7), or nil unless `pendulum` names a pendulum of the level
    /// (`PendulumTimeglassRun.pendulum(_:id:)`, the exact inverse of `pendulumID`), `slot` lies in 0 ..< loop and the
    /// pendulum is not locked (P1).
    static func toggle(pendulum: String, slot: Int, level: PendulumTimeglassLevel) -> TimeglassToggle? {
        guard let index = PendulumTimeglassRun.pendulum(level, id: pendulum) else { return nil }
        guard slot >= 0, slot < level.loop, !level.locked.contains(index) else { return nil }
        return TimeglassToggle(pendulum: index, slot: slot)
    }

    /// The toggles from `start` to `target` on `level` (D9, P3): the toggles of `PendulumTimeglassRun.moves(level,
    /// start)` whose entry (pendulum held in the slot or not) differs between the two schedules, in that order. A
    /// schedule shorter than the loop reads its missing slots as empty.
    static func differences(_ level: PendulumTimeglassLevel, from start: TimeglassSchedule,
                            to target: TimeglassSchedule) -> [TimeglassToggle] {
        var result: [TimeglassToggle] = []
        for toggle in PendulumTimeglassRun.moves(level, start) {
            let before: Bool = start.isHeld(toggle.pendulum, atTick: toggle.slot, loop: level.loop)
            let after: Bool = target.isHeld(toggle.pendulum, atTick: toggle.slot, loop: level.loop)
            if before != after { result.append(toggle) }
        }
        return result
    }

    /// The contrast of a stored toggle and reason at `target` (D10), or nil unless the toggle is a legal move at the
    /// target (`PendulumTimeglassRun.applied`), `reason` is the `canonicalText` of `physicalJudge` of the toggled
    /// schedule, which does not synchronize, and the toggle is the target's first listed toggle
    /// (`PendulumTimeglassPuzzle.moves(in:)`, P4).
    static func contrast(move: TimeglassToggle, reason: String, target: TimeglassSchedule,
                         level: PendulumTimeglassLevel) -> TimeglassContrast? {
        guard let moved = PendulumTimeglassRun.applied(level, target, move) else { return nil }
        let judgement: TimeglassJudgement = PendulumTimeglassRun.physicalJudge(level, moved)
        if case .synced = judgement { return nil }
        guard judgement.canonicalText == reason else { return nil }
        guard PendulumTimeglassPuzzle(level: level).moves(in: target).first == move else { return nil }
        return TimeglassContrast(move: move, reason: judgement)
    }

    // MARK: Stored form

    /// A stored move row: ["p<k>", slot] (a string and an integer; the values are checked against the level by
    /// ``value(level:)``, not at decode).
    struct StoredMove: Codable, Sendable, Equatable {
        /// The pendulum id, "p<k>".
        let pendulum: String
        /// The loop slot.
        let slot: Int

        /// The row of the given parts, unchecked.
        init(pendulum: String, slot: Int) {
            self.pendulum = pendulum
            self.slot = slot
        }

        /// The row of `toggle` on `level`; a pendulum without an id (never in a compiled entry) is stored as "".
        init(_ toggle: TimeglassToggle, level: PendulumTimeglassLevel) {
            pendulum = PendulumTimeglassRun.pendulumID(level, pendulum: toggle.pendulum) ?? ""
            slot = toggle.slot
        }

        /// Decodes the unkeyed row; a row with another length or kind of value throws.
        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            pendulum = try row.decode(String.self)
            slot = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath,
                                          debugDescription: "a move row has a pendulum id and a slot"))
            }
        }

        /// Encodes the unkeyed row [pendulum, slot].
        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(pendulum)
            try row.encode(slot)
        }

        /// The checked toggle on `level`, or nil (see ``PendulumTimeglassCurriculum/toggle(pendulum:slot:level:)``).
        func value(level: PendulumTimeglassLevel) -> TimeglassToggle? {
            PendulumTimeglassCurriculum.toggle(pendulum: pendulum, slot: slot, level: level)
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
    /// schedule's synthesized encoding {"holds": [[…], …]}.
    struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let slot: Int
        let attempt: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: TimeglassSchedule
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
        init(_ entry: TimeglassCurriculumEntry) {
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
        /// the target a board and synchronized (P2); (D9) the rows exactly the start-to-target differences (P3);
        /// (D10) the contrast (P4); (D11) the slot, attempt, repair (P5) and solution counts; (D12) the witness
        /// (`PendulumTimeglassReplay.verify`); (D13) the world and the tier.
        func entry() throws(TimeglassCurriculumError) -> TimeglassCurriculumEntry {
            // D5
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: PendulumTimeglassLevel
            do { decoded = try PendulumTimeglassLevel.decode(levelData) } catch { throw .resource }
            let id: String = CurriculumText.levelID(prefix: PendulumTimeglassCurriculum.idPrefix, index: index)
            guard decoded.id == id else { throw .resource }
            // D6
            var tag: TimeglassIdea? = nil
            if let idea {
                guard let known = TimeglassIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            // D7, P1
            var list: [TimeglassToggle] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let toggle = row.value(level: decoded) else { throw .resource }
                list.append(toggle)
            }
            // D8, P2
            guard moveCount == list.count else { throw .resource }
            guard PendulumTimeglassPuzzle(level: decoded).isBoard(target) else { throw .resource }
            guard case .synced = PendulumTimeglassRun.physicalJudge(decoded, target) else { throw .resource }
            // D9, P3
            let expected: [TimeglassToggle] = PendulumTimeglassCurriculum.differences(
                decoded, from: decoded.startSchedule, to: target)
            guard list == expected else { throw .resource }
            // D10, P4
            guard let move = contrast.move.value(level: decoded),
                  let breaking = PendulumTimeglassCurriculum.contrast(move: move, reason: contrast.reason,
                                                                      target: target, level: decoded) else {
                throw .resource
            }
            // D11, P5
            guard slot >= 0, slot < TimeglassCurriculumManifest.perBand, attempt >= 0, repairs >= 0,
                  repairs <= PendulumTimeglassCurriculum.maxRepairs else {
                throw .resource
            }
            guard solutionCount == 1 else { throw .resource }
            let entry: TimeglassCurriculumEntry = TimeglassCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: target, moves: list, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            // D12
            guard PendulumTimeglassReplay.verify(decoded, witness: PendulumTimeglassCurriculum.witness(entry)) else {
                throw .resource
            }
            // D13
            guard world == PendulumTimeglassCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
