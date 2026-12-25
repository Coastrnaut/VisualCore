// WavefrontWeaverCurriculum — feature R03-G18-03 T-R03G1803-007, 010, 019 (agent B) (FR-R03G1803-001, -003, -010 …
// -012; SC-R03G1803-001, -004, -007; spec Q1 … Q9 and the clarify session; research D10 … D13; data-model.md;
// contracts/curriculum.md). The curriculum of Wavefront Weaver: the teaching ideas, the source roles, the recipes
// (authored and generated levels are both built from a recipe by `WavefrontWeaverCompiler`), the five band shapes,
// the manifest (id, seed, shapes, 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored
// JSON resource. Tests: T-R03G1803-006, 009, 013, 014, 018 (`WavefrontWeaverCurriculumTests`). Modelled on Photon
// Orchard's curriculum (R03-G17-03).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`, `CurriculumText.isSlug`); then the shared `CurriculumManifestCheck` with 5 bands and 2 authored
// recipes per band: exactly 5 shapes (`manifest("shapes")`), exactly 10 authored recipes (`manifest("authored")`); per
// shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32 characters; sizes non-empty, each 3
// sides 1 … 4 holding 2 … 64 cells; wavelengths non-empty, each one of 2, 3, 4, 6, 12; patterns non-empty, each 1 … 4
// roles and not all beacons; rocks within 0 … 16; targets within 1 … 8; forbidden within 0 … 8; mostTargets
// targets.upper … 8; mostForbidden forbidden.upper … 8; walk within 1 … 60; moves within 1 … 12 with moves.upper ≤
// walk.upper; slack 0 … 10; attempts 1 … 10,000 (ranges through `CurriculumText.isWithin`; `ideas` take any value).
// Each is a single-field test with no earlier test implying it, so a shape valid but for one field reports that field.
// Per authored recipe, in order (`recipe(index:reason:)`): a start equal to the hidden placement ("start"; checked
// before the build, which would otherwise refuse it first as `startSolved`); the level at the start through
// `WavefrontWeaverCompiler.level(from:id:budget:)` with id "ww-key" and budget 60 (reason the refused field's reason
// code, for example "r3-g18.cells" or "r3-g18.startSolved"); a hidden placement that is no board of that level
// (`WavefrontWeaverPuzzle(level:).isBoard(_:)`: its length, cells, phase range, anchors and locks) or that
// `WavefrontWeaverField.physicalJudge` does not weave ("target", one reason for both); slack 0 … 10 ("slack"); an idea
// ("idea", before the note); a note of 1 … 80 characters ("note"). Whether an authored level is fair (no twin, a
// settled probe with 0 repair rounds, a certificate, a contrast, a verifying witness, its ideas taught, no repeated
// key) is the compiler's authored check (`compileBand` refuses the whole band with `recipe(index:reason:)`).
//
// Stored form (schema 1, spec Q8): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `attempt`, `authored`, `band`, `contrast` ({move, reason}: the move as a row,
// the reason the judgement's `canonicalText`; required, W6), `idea` and `note` (absent when nil), `index`, `level` (the
// level's own canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`,
// `moves` (rows ["s<k>", "move", axis 0 … 5] or ["s<k>", "turn", +1 or −1], the source id of
// `WavefrontWeaverField.sourceID`), `palette`, `repairs`, `slot`, `solutionCount`, `target` ({"cells": rows [x, y, z],
// "phases": […]}), `tier`, `variety` (JSON numbers), `work` (the witness's searchWork + states) and `world`. No
// certificate is stored. The digest (spec Q9) is `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line
// per entry) with the lines "<fingerprint> <moveCount> <target line>": the fingerprint of the stored level (id ww-NNN,
// the walked start, budget moves + slack) and the hidden placement's `WeaveState.line`.
//
// Decode order (`CurriculumDocument.decodeCatalog`; spec "Stored catalog refusals"): the document (unreadable bytes or
// no schema → `resource`; schema other than 1 → `schema(n)`; a missing or mistyped field, W6 a missing `contrast`
// included, or a seed that is not the canonical 16 hex digits → `resource`); then per entry, in order: (1) a level that
// `WavefrontWeaverLevel.decode` refuses (noncanonical bytes included), or a level id other than
// `CurriculumText.levelID(prefix: "ww", index:)` of the entry's index; (2) an unknown idea; (3) a move row that names
// no source (`WavefrontWeaverField.source(_:id:)`), a kind other than "move" or "turn", an axis outside 0 … 5 or a turn
// other than +1 or −1, W1 a "move" row of an anchored source or a "turn" row of a locked source; (4) a move count other
// than the rows' count, a target that is no board (`WavefrontWeaverPuzzle.isBoard`), W2 a target that `physicalJudge`
// does not weave; (5) W3 a target with a legal pair swap (two movable sources both tunable or of equal phase; any legal
// swap keeps every arrival, so no node set is computed); (6) a contrast whose row fails check 3, that is no legal move
// at the target (`WavefrontWeaverField.applied`), whose reason is not the `canonicalText` of `physicalJudge` after the
// move, or W4 that is not the target's first listed move (`WavefrontWeaverPuzzle.moves(in:)`); (7) a slot outside
// 0 ..< 20, a negative attempt or repair count, W5 a repair count above 8, a solution count other than 1; (8) a witness
// that `WavefrontWeaverReplay.verify` refuses (a budget below the moves; a level marked `certifiedImpossible`); (9) a
// world other than index / 10 + 1 or a tier other than the world → `resource`. Then over the catalog: an entry count
// other than 100, an entry whose index is not its position or whose band is not index / 20, an entry whose `authored`
// is not (index mod 20 < 2), or whose idea and note are not present exactly when authored → `resource`; last, a stored
// digest that differs from the recomputed one → `digest`. Integers and fixed strings only; no clock, no random source.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order (band index 0 … 4): `tune`, `slide` 0;
/// `rock`, `detour` 1; `shadow`, `duet` 2; `depth`, `beacon` 3; `trio`, `stride` 4.
///
/// Range: the ten cases. Stored as the raw value. Cost: O(1). Deterministic.
public enum WeaveIdea: String, Sendable, Codable, CaseIterable {
    /// A witness turn (a phase dial turned).
    case tune
    /// A witness move (a source stepped one cell).
    case slide
    /// A rock.
    case rock
    /// A source whose witness steps ("move" rows; turns not counted) exceed the taxicab distance from its start cell
    /// to its hidden cell.
    case detour
    /// A forbidden cell.
    case shadow
    /// 2 or more sources that are not beacons.
    case duet
    /// A lattice of 2 or more layers (size z ≥ 2).
    case depth
    /// A beacon (a source both anchored and locked).
    case beacon
    /// 3 or more sources.
    case trio
    /// A wavelength below 12.
    case stride
}

/// The role of a source in a band pattern (spec Q2 step 1): whether it may move (not anchored) and whether its phase
/// dial may turn (not locked).
///
/// Range: the four cases, stored as the letters "g", "d", "f", "b". Cost: O(1). Deterministic.
public enum WeaveRole: String, Sendable, Codable, CaseIterable {
    /// Movable, locked: steps through the lattice with a fixed phase.
    case glider = "g"
    /// Anchored, tunable: stays on its cell and turns its phase dial.
    case dial = "d"
    /// Movable and tunable.
    case free = "f"
    /// Anchored and locked: never moves or turns.
    case beacon = "b"

    /// Whether a source of this role is anchored (never moves): dial and beacon. Cost: O(1).
    public var isAnchored: Bool {
        self == .dial || self == .beacon
    }

    /// Whether a source of this role is locked (its phase never turns): glider and beacon. Cost: O(1).
    public var isLocked: Bool {
        self == .glider || self == .beacon
    }
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (spec Q2, Q3).
///
/// Ranges: `size` 3 sides 1 … 4 holding 2 … 64 cells; cells as [x, y, z] inside the lattice; `wavelength` 2, 3, 4, 6
/// or 12; `anchored` and `locked` sorted source indices; `target` the hidden placement and `start` the level's start,
/// each one cell and one phase 0 … 11 per source (anchored sources on one cell in both, locked sources at one phase in
/// both); `slack` 0 … 10; `note` 1 … 80 characters. Checked by
/// ``WeaveCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer when
/// the compiler builds a level. Cost: O(1) to create. Deterministic.
public struct WeaveRecipe: Sendable, Equatable {
    /// The lattice sides [x, y, z], each 1 … 4, 2 … 64 cells.
    public let size: [Int]
    /// The wavelength in cells: 2, 3, 4, 6 or 12.
    public let wavelength: Int
    /// The anchored sources (never move), sorted ascending.
    public let anchored: [Int]
    /// The locked sources (their phase never turns), sorted ascending.
    public let locked: [Int]
    /// The rock cells [x, y, z].
    public let rockCells: [[Int]]
    /// The target cells [x, y, z], each a node of the hidden placement.
    public let targetCells: [[Int]]
    /// The forbidden cells [x, y, z], none a node of the hidden placement.
    public let forbiddenCells: [[Int]]
    /// The hidden placement: one cell and one phase per source, the level's only weaving placement.
    public let target: WeaveState
    /// The level's start: its sources' cells and phases (a draft carries start = target until the walk).
    public let start: WeaveState
    /// The extra moves of the budget: budget = moves + slack (at most 60), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: WeaveIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1). Deterministic.
    public init(size: [Int], wavelength: Int, anchored: [Int], locked: [Int], rockCells: [[Int]],
                targetCells: [[Int]], forbiddenCells: [[Int]], target: WeaveState, start: WeaveState, slack: Int,
                idea: WeaveIdea? = nil, note: String? = nil) {
        self.size = size
        self.wavelength = wavelength
        self.anchored = anchored
        self.locked = locked
        self.rockCells = rockCells
        self.targetCells = targetCells
        self.forbiddenCells = forbiddenCells
        self.target = target
        self.start = start
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", Q2).
///
/// Ranges (checked by the manifest in this order): see the file header. Cost: O(1) to create. Deterministic.
public struct WeaveBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The lattice sizes a draft draws from: non-empty, each 3 sides 1 … 4 holding 2 … 64 cells.
    public let sizes: [[Int]]
    /// The wavelengths a draft draws from: non-empty, each one of 2, 3, 4, 6, 12.
    public let wavelengths: [Int]
    /// The role patterns a draft draws from (one role per source, in source order): non-empty, each 1 … 4 roles, not
    /// all beacons.
    public let patterns: [[WeaveRole]]
    /// The rock count range, within 0 … 16.
    public let rocks: ClosedRange<Int>
    /// The drawn target count range, within 1 … 8.
    public let targets: ClosedRange<Int>
    /// The drawn forbidden-cell count range, within 0 … 8.
    public let forbidden: ClosedRange<Int>
    /// The most targets after the repair, `targets.upperBound` … 8.
    public let mostTargets: Int
    /// The most forbidden cells after the repair, `forbidden.upperBound` … 8.
    public let mostForbidden: Int
    /// The walk length range of the start, within 1 … 60.
    public let walk: ClosedRange<Int>
    /// The move range of generated levels (the solver's fewest moves), within 1 … 12, its upper bound at most
    /// `walk.upperBound`.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The ideas the band's generated levels may use.
    public let ideas: Set<WeaveIdea>
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(|ideas| + |sizes| + |patterns|).
    /// Deterministic.
    public init(name: String, sizes: [[Int]], wavelengths: [Int], patterns: [[WeaveRole]], rocks: ClosedRange<Int>,
                targets: ClosedRange<Int>, forbidden: ClosedRange<Int>, mostTargets: Int, mostForbidden: Int,
                walk: ClosedRange<Int>, moves: ClosedRange<Int>, slack: Int, ideas: Set<WeaveIdea>, attempts: Int) {
        self.name = name
        self.sizes = sizes
        self.wavelengths = wavelengths
        self.patterns = patterns
        self.rocks = rocks
        self.targets = targets
        self.forbidden = forbidden
        self.mostTargets = mostTargets
        self.mostForbidden = mostForbidden
        self.walk = walk
        self.moves = moves
        self.slack = slack
        self.ideas = ideas
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g18.curriculum`.
///
/// Range: the seven cases. Cost: O(1). Deterministic.
public enum WeaveCurriculumError: ReasonCodedError, Sendable, Equatable {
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

    /// The stable reason code of every refusal: "r3-g18.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g18.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension WeaveCurriculumError: CurriculumFillFailure {}

/// The stored-catalog refusals of `CurriculumDocument.decodeCatalog`, carried by the existing `resource`,
/// `schema(_:)` and `digest` cases.
extension WeaveCurriculumError: CurriculumStoreFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
///
/// Range: only checked values (see the file header). Cost: O(1) to read. Deterministic.
public struct WeaveCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with and every duplicate fingerprint is taken at: "ww-key".
    static let keyID: String = "ww-key"
    /// The budget an authored recipe is checked with: 60 (`WavefrontWeaverLevel.maxBudget`).
    static let keyBudget: Int = WavefrontWeaverLevel.maxBudget
    /// The longest band name: 32 characters.
    static let maxNameLength: Int = 32
    /// The bounds of a lattice side: 1 … 4 (`WavefrontWeaverLevel.maxSide`).
    static let sideBounds: ClosedRange<Int> = 1...WavefrontWeaverLevel.maxSide
    /// The bounds of a lattice's cell count: 2 … 64 (`WavefrontWeaverLevel.minCells` … `maxCells`).
    static let cellBounds: ClosedRange<Int> = WavefrontWeaverLevel.minCells...WavefrontWeaverLevel.maxCells
    /// The wavelengths a level allows: 2, 3, 4, 6, 12 (`WavefrontWeaverLevel.wavelengths`).
    static let allowedWavelengths: [Int] = WavefrontWeaverLevel.wavelengths
    /// The bounds of a pattern's role count: 1 … 4 (`WavefrontWeaverLevel.maxSources`).
    static let patternBounds: ClosedRange<Int> = 1...WavefrontWeaverLevel.maxSources
    /// The bounds of a band's rock count: 0 … 16 (`WavefrontWeaverLevel.maxRocks`).
    static let rockBounds: ClosedRange<Int> = 0...WavefrontWeaverLevel.maxRocks
    /// The bounds of a band's target count: 1 … 8 (`WavefrontWeaverLevel.maxTargets`).
    static let targetBounds: ClosedRange<Int> = 1...WavefrontWeaverLevel.maxTargets
    /// The bounds of a band's forbidden-cell count: 0 … 8 (`WavefrontWeaverLevel.maxForbidden`).
    static let forbiddenBounds: ClosedRange<Int> = 0...WavefrontWeaverLevel.maxForbidden
    /// The bounds of a band's walk length: 1 … 60 (`WavefrontWeaverLevel.maxBudget`).
    static let walkBounds: ClosedRange<Int> = 1...WavefrontWeaverLevel.maxBudget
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
    public let shapes: [WeaveBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [WeaveRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Range: any values; seeds 0 … `UInt64.max` are all valid. Cost: O(shapes + recipes · level checks), each a
    /// level build, one board check and one judgement. Deterministic.
    /// - Throws: the first ``WeaveCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [WeaveBandShape],
                authored: [WeaveRecipe]) throws(WeaveCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: WeaveCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// Whether `size` is a level size: 3 sides 1 … 4 holding 2 … 64 cells.
    static func isLevelSize(_ size: [Int]) -> Bool {
        guard size.count == 3 else { return false }
        var cells: Int = 1
        for side in size {
            guard sideBounds.contains(side) else { return false }
            cells *= side
        }
        return cellBounds.contains(cells)
    }

    /// Whether `pattern` is a role pattern: 1 … 4 roles, not all beacons.
    static func isPattern(_ pattern: [WeaveRole]) -> Bool {
        guard patternBounds.contains(pattern.count) else { return false }
        for role in pattern where role != .beacon { return true }
        return false
    }

    /// The first out-of-range field of `shape` in the order of the file header, or nil. Each test reads one field (the
    /// move test also reads the already checked walk bound), so a shape that is valid but for one field reports that
    /// field.
    static func shapeProblem(_ shape: WeaveBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > maxNameLength { return "name" }
        if shape.sizes.isEmpty { return "sizes" }
        for size in shape.sizes where !isLevelSize(size) { return "sizes" }
        if shape.wavelengths.isEmpty { return "wavelengths" }
        for wavelength in shape.wavelengths where !allowedWavelengths.contains(wavelength) { return "wavelengths" }
        if shape.patterns.isEmpty { return "patterns" }
        for pattern in shape.patterns where !isPattern(pattern) { return "patterns" }
        if !CurriculumText.isWithin(shape.rocks, rockBounds) { return "rocks" }
        if !CurriculumText.isWithin(shape.targets, targetBounds) { return "targets" }
        if !CurriculumText.isWithin(shape.forbidden, forbiddenBounds) { return "forbidden" }
        if shape.mostTargets < shape.targets.upperBound || shape.mostTargets > targetBounds.upperBound {
            return "mostTargets"
        }
        if shape.mostForbidden < shape.forbidden.upperBound || shape.mostForbidden > forbiddenBounds.upperBound {
            return "mostForbidden"
        }
        if !CurriculumText.isWithin(shape.walk, walkBounds) { return "walk" }
        if !CurriculumText.isWithin(shape.moves, moveBounds) || shape.moves.upperBound > shape.walk.upperBound {
            return "moves"
        }
        if !slackBounds.contains(shape.slack) { return "slack" }
        if !attemptBounds.contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe in the order of the file header, or nil.
    static func recipeProblem(_ recipe: WeaveRecipe) -> String? {
        if recipe.start == recipe.target { return "start" }
        let level: WavefrontWeaverLevel
        do throws(WavefrontWeaverError) {
            level = try WavefrontWeaverCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        guard WavefrontWeaverPuzzle(level: level).isBoard(recipe.target),
              WavefrontWeaverField.physicalJudge(level, recipe.target) == .woven else {
            return "target"
        }
        if !slackBounds.contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension WeaveCurriculumManifest {
    /// The standard seed: 0x0000_48bc_147b_ed29, the archive's first-row seed `48bc147bed29` read as a UInt64 (spec
    /// Q6).
    static let standardSeed: UInt64 = 0x0000_48bc_147b_ed29

    /// The standard curriculum: id "wavefront-weaver", seed ``standardSeed``, the band table of the spec (2,000
    /// attempts per generated level) and the 10 authored teaching recipes (`standardAuthored`, in
    /// `WavefrontWeaverCurriculum+Authored.swift`).
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests
    /// prove it valid). Cost: the manifest checks once (10 level builds). Deterministic.
    public static let standard: WeaveCurriculumManifest = {
        do {
            return try WeaveCurriculumManifest(id: "wavefront-weaver", seed: standardSeed, shapes: standardShapes,
                                               authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The ideas each band's generated levels may use, cumulative (spec band table, column "Allowed"): band index 0
    /// `tune`, `slide`; 1 adds `rock`, `detour`; 2 `shadow`, `duet`; 3 `depth`, `beacon`; 4 `trio`, `stride`.
    static let standardIdeas: [Set<WeaveIdea>] = {
        var added: [[WeaveIdea]] = []
        added.append([.tune, .slide])
        added.append([.rock, .detour])
        added.append([.shadow, .duet])
        added.append([.depth, .beacon])
        added.append([.trio, .stride])
        var result: [Set<WeaveIdea>] = []
        var current: Set<WeaveIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The role pattern of `letters` ("g" glider, "d" dial, "f" free, "b" beacon, in source order); a letter of no role
    /// is a programming error. Cost: O(letters).
    static func pattern(_ letters: String) -> [WeaveRole] {
        var roles: [WeaveRole] = []
        for letter in letters {
            guard let role = WeaveRole(rawValue: String(letter)) else {
                preconditionFailure("\(letter) names no role")
            }
            roles.append(role)
        }
        return roles
    }

    /// The role patterns of `list` (each a string of role letters), in order. Cost: O(total letters).
    static func patterns(_ list: [String]) -> [[WeaveRole]] {
        var result: [[WeaveRole]] = []
        for letters in list { result.append(pattern(letters)) }
        return result
    }

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (the planning probe may only narrow
    /// them, never above 10,000 attempts): first-ripple, stepping-stones, two-voices, deep-water, full-chorus.
    static let standardShapes: [WeaveBandShape] = {
        var shapes: [WeaveBandShape] = []
        let rippleSizes: [[Int]] = [[3, 3, 1], [4, 3, 1], [4, 4, 1]]
        shapes.append(WeaveBandShape(
            name: "first-ripple", sizes: rippleSizes, wavelengths: [12], patterns: patterns(["d", "g", "f"]),
            rocks: 0...0, targets: 1...2, forbidden: 0...0, mostTargets: 4, mostForbidden: 0, walk: 1...3,
            moves: 1...2, slack: 4, ideas: standardIdeas[0], attempts: 2_000))
        let steppingSizes: [[Int]] = [[4, 3, 1], [4, 4, 1]]
        shapes.append(WeaveBandShape(
            name: "stepping-stones", sizes: steppingSizes, wavelengths: [12], patterns: patterns(["g", "f"]),
            rocks: 1...3, targets: 1...3, forbidden: 0...0, mostTargets: 6, mostForbidden: 0, walk: 2...5,
            moves: 2...4, slack: 4, ideas: standardIdeas[1], attempts: 2_000))
        let voicesSizes: [[Int]] = [[4, 3, 1], [4, 4, 1]]
        shapes.append(WeaveBandShape(
            name: "two-voices", sizes: voicesSizes, wavelengths: [12], patterns: patterns(["gd", "dg", "gg", "g"]),
            rocks: 0...2, targets: 1...3, forbidden: 0...1, mostTargets: 6, mostForbidden: 4, walk: 3...6,
            moves: 3...5, slack: 3, ideas: standardIdeas[2], attempts: 2_000))
        let deepSizes: [[Int]] = [[3, 3, 2], [4, 3, 2], [4, 4, 2], [3, 3, 3]]
        shapes.append(WeaveBandShape(
            name: "deep-water", sizes: deepSizes, wavelengths: [12],
            patterns: patterns(["gd", "dg", "gb", "bg", "gg", "g"]),
            rocks: 0...2, targets: 1...3, forbidden: 0...2, mostTargets: 7, mostForbidden: 5, walk: 5...9,
            moves: 5...7, slack: 3, ideas: standardIdeas[3], attempts: 2_000))
        let chorusSizes: [[Int]] = [[4, 4, 2], [4, 3, 3], [4, 4, 3]]
        shapes.append(WeaveBandShape(
            name: "full-chorus", sizes: chorusSizes, wavelengths: [4, 6, 12],
            patterns: patterns(["gdb", "dgb", "gbd", "gdd", "dgd", "ggb"]),
            rocks: 0...3, targets: 2...4, forbidden: 0...2, mostTargets: 8, mostForbidden: 6, walk: 7...12,
            moves: 7...10, slack: 2, ideas: standardIdeas[4], attempts: 2_000))
        return shapes
    }()
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its hidden placement, fewest-move witness, contrast, teaching tag
/// and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`,
/// `moveCount ≤ level.budget`, `band == index / 20`, `world == index / 10 + 1` and `tier == world`; a generated
/// entry's `slot` is its filler position 2 … 19 in its band and `attempt` its accepted attempt; an authored entry's
/// `slot` is its position 0 or 1 and `attempt` 0. Cost: O(1) to create. Deterministic.
public struct WeaveCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "ww-" and index + 1 in three digits).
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
    /// The checked level (its sources' cells and phases are the start).
    public let level: WavefrontWeaverLevel
    /// The hidden placement: the one weaving placement, every source's cell and phase.
    public let target: WeaveState
    /// The moves from the start to the target in the solver's order.
    public let moves: [WeaveMove]
    /// The fewest move count, `moves.count`.
    public let moveCount: Int
    /// The number of weaving placements in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The solver's work for this level: enumeration nodes plus discovered states.
    public let work: Int
    /// The repair rounds the level's construction made, 0 … 8 (0 for authored levels).
    public let repairs: Int
    /// The target's first listed move, after which the contour does not weave, and the judgement it earns (required:
    /// acceptance refuses a witness without one).
    public let contrast: WeaveContrast
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: WeaveIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1). Deterministic.
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: WavefrontWeaverLevel, target: WeaveState, moves: [WeaveMove], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: WeaveContrast, idea: WeaveIdea?,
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
public struct WavefrontWeaverCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "WavefrontWeaverCurriculum" with extension "json".
    public static let resourceName: String = "WavefrontWeaverCurriculum"
    /// The level id prefix: "ww" (ids ww-001 … ww-100).
    static let idPrefix: String = "ww"
    /// The most repair rounds a stored entry may carry: 8 (W5).
    static let maxRepairs: Int = 8

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [WeaveCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1). Deterministic.
    public init(id: String, seed: UInt64, entries: [WeaveCurriculumEntry], rejections: [String: Int]) {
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
        index / WeaveCurriculumManifest.perBand
    }

    /// Whether catalog index `index` holds an authored level: index mod 20 < 2. Cost: O(1).
    static func isAuthored(_ index: Int) -> Bool {
        index % WeaveCurriculumManifest.perBand < WeaveCurriculumManifest.authoredPerBand
    }

    /// The digest line of `entry` (without its LF), for example "<fingerprint> 1 0,0,0p10".
    static func digestLine(_ entry: WeaveCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
    }

    /// The witness stored in `entry`, as `WavefrontWeaverReplay.verify` takes it: target, moves, solution count,
    /// `searchWork` the stored work, `states` 0 (so its `work` is the stored work), the contrast; no certificate (the
    /// stored form keeps none) and `contradictsFlag` false.
    static func witness(_ entry: WeaveCurriculumEntry) -> WeaveWitness {
        WeaveWitness(target: entry.target, moves: entry.moves, solutionCount: entry.solutionCount,
                     searchWork: entry.work, states: 0, contrast: entry.contrast, certificate: nil,
                     contradictsFlag: false)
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

    /// Decodes and checks a stored catalog through `CurriculumDocument.decodeCatalog`. Order: the shared document
    /// (unreadable → `resource`; schema → `schema(n)`; malformed fields, a missing contrast (W6) or a noncanonical
    /// seed → `resource`); per entry (1) a refused level or a level id other than ww-NNN, (2) an unknown idea, (3) a
    /// row that names no source, kind, axis or turn, or moves an anchored or turns a locked source (W1), (4) a wrong
    /// move count, a target that is no board or that does not weave (W2), (5) a target with a legal pair swap (W3),
    /// (6) a contrast row, a contrast reason other than the judgement after the move, or a contrast that is not the
    /// target's first listed move (W4), (7) a slot, attempt or repair count out of range (W5: above 8) or a solution
    /// count other than 1, (8) a witness that does not verify, (9) a wrong world or tier → `resource`; an entry count
    /// other than 100, an index other than the position, a band other than index / 20, an `authored` flag other than
    /// index mod 20 < 2 or idea and note not present exactly when authored → `resource`; digest → `digest` (see the
    /// file header).
    ///
    /// Range: any bytes. Cost: O(size) plus, per entry, one level decode, two judgements, two move lists and one
    /// witness verification (a replay through the puzzle and the play); no solve. Deterministic.
    /// - Throws: ``WeaveCurriculumError/resource``, ``WeaveCurriculumError/schema(_:)`` or
    ///   ``WeaveCurriculumError/digest``.
    public static func decode(_ data: Data) throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum {
        try CurriculumDocument<StoredEntry>.decodeCatalog(
            data, schema: schema, as: WeaveCurriculumError.self,
            build: { (document: CurriculumDocument<StoredEntry>) throws(WeaveCurriculumError)
                -> WavefrontWeaverCurriculum in
                var entries: [WeaveCurriculumEntry] = []
                entries.reserveCapacity(document.entries.count)
                for stored in document.entries { entries.append(try stored.entry()) }
                try WavefrontWeaverCurriculum.checkPositions(entries)
                return WavefrontWeaverCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                 rejections: document.rejections)
            },
            digest: { (catalog: WavefrontWeaverCurriculum) -> String in catalog.digest })
    }

    /// Loads and checks the bundled catalog `WavefrontWeaverCurriculum.json` of the module.
    ///
    /// Range: the bundled resource. Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``.
    /// Deterministic for a given resource.
    /// - Throws: ``WeaveCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(WeaveCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The catalog-level checks after the entries: exactly 5 × 20 entries, each at its own index, in band
    /// index / 20, authored exactly at index mod 20 < 2, with an idea and a note exactly when authored; else
    /// `resource`.
    static func checkPositions(_ entries: [WeaveCurriculumEntry]) throws(WeaveCurriculumError) {
        let expected: Int = WeaveCurriculumManifest.bandCount * WeaveCurriculumManifest.perBand
        guard entries.count == expected else { throw .resource }
        for position in 0..<entries.count {
            let entry: WeaveCurriculumEntry = entries[position]
            guard entry.index == position, entry.band == band(of: position) else { throw .resource }
            let authored: Bool = isAuthored(position)
            guard entry.authored == authored else { throw .resource }
            guard (entry.idea != nil) == authored, (entry.note != nil) == authored else { throw .resource }
        }
    }

    // MARK: Stored text

    /// The move of a stored row on `level` (decode check 3), or nil unless `source` names a source of the level
    /// (`WavefrontWeaverField.source(_:id:)`, the exact inverse of `sourceID`) and either `kind` is "move", `value` an
    /// axis 0 … 5 and the source not anchored, or `kind` is "turn", `value` +1 or −1 and the source not locked (W1).
    static func move(source: String, kind: String, value: Int, level: WavefrontWeaverLevel) -> WeaveMove? {
        guard let index = WavefrontWeaverField.source(level, id: source) else { return nil }
        switch kind {
        case "move":
            guard let axis = LatticeAxis(rawValue: value), !level.anchored.contains(index) else { return nil }
            return .move(source: index, axis: axis)
        case "turn":
            guard let turn = DialTurn(control: index, direction: value), !level.locked.contains(index) else {
                return nil
            }
            return .turn(turn)
        default:
            return nil
        }
    }

    /// Whether `target` has a legal pair swap on `level` (decode check 5, W3): two sources i < j, both movable (not
    /// anchored), both tunable (not locked) or of equal phase. Any such swap keeps every arrival list, so it is a
    /// second weaving placement; no node set is computed. A target shorter than the sources has none.
    static func hasLegalPairSwap(_ level: WavefrontWeaverLevel, target: WeaveState) -> Bool {
        let count: Int = min(level.sourceCells.count, target.phases.count)
        for i in 0..<count where !level.anchored.contains(i) {
            for j in (i + 1)..<count where !level.anchored.contains(j) {
                let tunable: Bool = !level.locked.contains(i) && !level.locked.contains(j)
                if tunable || target.phases[i] == target.phases[j] { return true }
            }
        }
        return false
    }

    /// The contrast of a stored move and reason at `target` (decode check 6), or nil unless the move is a legal move
    /// at the target (`WavefrontWeaverField.applied`), `reason` is the `canonicalText` of `physicalJudge` of the moved
    /// state, which does not weave, and the move is the target's first listed move (`WavefrontWeaverPuzzle.moves(in:)`,
    /// W4).
    static func contrast(move: WeaveMove, reason: String, target: WeaveState,
                         level: WavefrontWeaverLevel) -> WeaveContrast? {
        guard let moved = WavefrontWeaverField.applied(level, target, move) else { return nil }
        let judgement: WeaveJudgement = WavefrontWeaverField.physicalJudge(level, moved)
        guard judgement != .woven, judgement.canonicalText == reason else { return nil }
        guard WavefrontWeaverPuzzle(level: level).moves(in: target).first == move else { return nil }
        return WeaveContrast(move: move, reason: judgement)
    }

    // MARK: Stored form

    /// A stored move row: ["s<k>", "move", axis 0 … 5] or ["s<k>", "turn", +1 or −1] (two strings and an integer; the
    /// values are checked against the level by ``value(level:)``, not at decode).
    struct StoredMove: Codable, Sendable, Equatable {
        /// The source id, "s<k>".
        let source: String
        /// "move" or "turn".
        let kind: String
        /// The axis raw value of a "move" row, the direction of a "turn" row.
        let value: Int

        /// The row of the given parts, unchecked.
        init(source: String, kind: String, value: Int) {
            self.source = source
            self.kind = kind
            self.value = value
        }

        /// The row of `move` on `level`; a source without an id (never in a compiled entry) is stored as "".
        init(_ move: WeaveMove, level: WavefrontWeaverLevel) {
            switch move {
            case .move(let index, let axis):
                source = WavefrontWeaverField.sourceID(level, source: index) ?? ""
                kind = "move"
                value = axis.rawValue
            case .turn(let turn):
                source = WavefrontWeaverField.sourceID(level, source: turn.control) ?? ""
                kind = "turn"
                value = turn.direction
            }
        }

        /// Decodes the unkeyed row; a row with another length or kind of value throws.
        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            source = try row.decode(String.self)
            kind = try row.decode(String.self)
            value = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath,
                                          debugDescription: "a move row has a source id, a kind and a value"))
            }
        }

        /// Encodes the unkeyed row [source, kind, value].
        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(source)
            try row.encode(kind)
            try row.encode(value)
        }

        /// The checked move on `level`, or nil (see ``WavefrontWeaverCurriculum/move(source:kind:value:level:)``).
        func value(level: WavefrontWeaverLevel) -> WeaveMove? {
            WavefrontWeaverCurriculum.move(source: source, kind: kind, value: value, level: level)
        }
    }

    /// The stored contrast: the move row and the judgement's `canonicalText`.
    struct StoredContrast: Codable, Sendable, Equatable {
        /// The move row.
        let move: StoredMove
        /// The judgement's `canonicalText`.
        let reason: String
    }

    /// The stored hidden placement: {"cells": rows [x, y, z], "phases": […]}.
    struct StoredTarget: Codable, Sendable, Equatable {
        /// The cell of every source, [x, y, z].
        let cells: [[Int]]
        /// The phase of every source.
        let phases: [Int]

        /// The stored form of `state`.
        init(_ state: WeaveState) {
            var rows: [[Int]] = []
            rows.reserveCapacity(state.positions.count)
            for cell in state.positions { rows.append([cell.x, cell.y, cell.z]) }
            cells = rows
            phases = state.phases
        }

        /// The weave state (a row of another length reads as (−1, −1, −1), which no board holds).
        var state: WeaveState {
            var positions: [GridPoint] = []
            positions.reserveCapacity(cells.count)
            for cell in cells { positions.append(WavefrontWeaverLevel.point(cell)) }
            return WeaveState(positions: positions, phases: phases)
        }
    }

    /// The stored entry; `level` is the level's own canonical JSON object, `contrast` is required (W6).
    struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let world: Int
        let tier: Int
        let slot: Int
        let attempt: Int
        let authored: Bool
        let level: StoredJSONValue
        let target: StoredTarget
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
        init(_ entry: WeaveCurriculumEntry) {
            index = entry.index
            band = entry.band
            world = entry.world
            tier = entry.tier
            slot = entry.slot
            attempt = entry.attempt
            authored = entry.authored
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = StoredTarget(entry.target)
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

        /// The entry, re-checking in the decode order of the file header: (1) the level through its own decoder (its
        /// canonical bytes) and its id; (2) the idea; (3) the rows against the level (W1); (4) the move count, the
        /// target a board and woven (W2); (5) no legal pair swap (W3); (6) the contrast (W4); (7) the slot, attempt,
        /// repair (W5) and solution counts; (8) the witness (`WavefrontWeaverReplay.verify`); (9) the world and the
        /// tier.
        func entry() throws(WeaveCurriculumError) -> WeaveCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: WavefrontWeaverLevel
            do { decoded = try WavefrontWeaverLevel.decode(levelData) } catch { throw .resource }
            let id: String = CurriculumText.levelID(prefix: WavefrontWeaverCurriculum.idPrefix, index: index)
            guard decoded.id == id else { throw .resource }
            var tag: WeaveIdea? = nil
            if let idea {
                guard let known = WeaveIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            var list: [WeaveMove] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let move = row.value(level: decoded) else { throw .resource }
                list.append(move)
            }
            guard moveCount == list.count else { throw .resource }
            let hidden: WeaveState = target.state
            guard WavefrontWeaverPuzzle(level: decoded).isBoard(hidden) else { throw .resource }
            guard WavefrontWeaverField.physicalJudge(decoded, hidden) == .woven else { throw .resource }
            guard !WavefrontWeaverCurriculum.hasLegalPairSwap(decoded, target: hidden) else { throw .resource }
            guard let move = contrast.move.value(level: decoded),
                  let breaking = WavefrontWeaverCurriculum.contrast(move: move, reason: contrast.reason,
                                                                     target: hidden, level: decoded) else {
                throw .resource
            }
            guard slot >= 0, slot < WeaveCurriculumManifest.perBand, attempt >= 0, repairs >= 0,
                  repairs <= WavefrontWeaverCurriculum.maxRepairs else {
                throw .resource
            }
            guard solutionCount == 1 else { throw .resource }
            let entry: WeaveCurriculumEntry = WeaveCurriculumEntry(
                index: index, band: band, world: world, tier: tier, slot: slot, attempt: attempt,
                authored: authored, level: decoded, target: hidden, moves: list, moveCount: moveCount,
                solutionCount: solutionCount, work: work, repairs: repairs, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
            guard WavefrontWeaverReplay.verify(decoded, witness: WavefrontWeaverCurriculum.witness(entry)) else {
                throw .resource
            }
            guard world == WavefrontWeaverCurriculum.world(of: index), tier == world else { throw .resource }
            return entry
        }
    }
}
