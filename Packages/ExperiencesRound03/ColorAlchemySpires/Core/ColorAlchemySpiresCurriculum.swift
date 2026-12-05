// ColorAlchemySpiresCurriculum — feature R03-G05-03 T-R03G0503-013 (agent C) (FR-R03G0503-001 … 003, 008 … 012;
// SC-R03G0503-004, 005, 007; clarifications 1 … 5; research D4, D5, D7, D9; contracts/curriculum.md). The curriculum
// of Color Alchemy Spires: the teaching ideas, the recipes (authored and generated levels are both built from a recipe
// by `ColorAlchemySpiresCompiler`), the five band shapes, the manifest (id, seed, shapes, 10 authored recipes), the
// compiled catalog of 100 entries, its digest and its stored JSON resource.
//
// Manifest ranges (checked in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64
// characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 authored recipes
// (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
// characters, rows 2 … 6, columns 2 … 6, heights 1 … 3, kinds 1 … 6, beams within 1 … 12, rocks within
// 0 … cells − 1, fixed within 0 … cells − 1 with rocks.upperBound + fixed.upperBound below the cell count rows ·
// columns ("fixed"), spare within 0 … 1, moves within 1 … 30, slack 0 … 10, attempts 1 … 10,000 (ranges through
// `CurriculumText.isWithin`); per authored recipe, in order (`recipe(index:reason:)`): the level initializer's checks
// through `ColorAlchemySpiresCompiler.level(from:id:budget:)` with id "cas-key" and budget 50 (reason the refused
// field's reason code, e.g. "r3-g05.beam"; "r3-g05.start" when the start already solves), the target a board of the
// level that the judge solves (`ColorAlchemySpiresPuzzle.isSolved`: one stack per cell, rocks empty, fixed spires as
// stored, heights and kinds in range, the tray not overdrawn; reason "target"), the start equal to the level's start
// stacks and other than the target ("start"), slack 0 … 10, an idea, and a note of 1 … 80 characters. Whether an
// authored level is fair (one solving stacking, a certificate, a contrast, a verifying witness) is the compiler's
// acceptance check (`compileBand` refuses the whole band with `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, research D5): `JSONEncoder` with `.sortedKeys`, no whitespace, plus one LF; keys `digest`,
// `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits, so no JSON reader rounds it). An entry
// holds `band`, `changedPlinths`, `contrast` ({move, reason}: the move as below and the judge's reason text
// `hue.<beam>` or `conflict.<first>-<second>.<height>`; absent when nil), `idea` (absent when nil), `index`, `level`
// (the level's own canonical JSON object, so its fingerprint survives a round trip), `moveCount`, `moves`, `note`
// (absent when nil), `palette`, `solvingStackings`, `target` (every cell's stack as an array of kinds, bottom first)
// and `variety` (JSON numbers). A move is `[cell, kind]` for a place and `[cell, -1]` for a lift. The digest is
// `CurriculumText.catalogDigest` (SHA-256 hex of "<id>\n" then one line per entry) with the lines
// "<fingerprint> <moveCount> <target>", the target as its cells in row-major order joined by ";" with each stack's
// kinds bottom to top joined by "," (`CurriculumText.joined`; an empty stack is empty text; spec clarification 4).
// Decode order: unreadable JSON or no schema → `resource`; schema other than 1 → `schema(n)`; a missing or mistyped
// field, a seed that is not the canonical 16 hex digits, a level the level decoder refuses, an unknown idea, a move
// that is not [cell, kind ≥ −1], a reason text that does not parse, a move count other than the moves' count →
// `resource`; a stored digest that differs from the recomputed one → `digest`. Integers and fixed strings only; no
// clock, no random source. Modelled on Harmonic Archipelago's curriculum (R03-G04-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order: band 1 `oneBeam`, `liftFirst`; band 2
/// `crossing`, `rock`; band 3 `fixedSpire`, `scarceTray`; band 4 `stacking`, `deepStack`; band 5 `wideBoard`.
///
/// `practice` tags an authored level that repeats its band's idea with a harder start. Stored as the raw value.
/// Cost: O(1). Deterministic.
public enum SpireIdea: String, Sendable, Codable, CaseIterable {
    /// One beam turned by the discs it crosses (every level uses it).
    case oneBeam
    /// The witness lifts a disc (a wrong disc comes off first).
    case liftFirst
    /// A plinth on a row beam and a column beam of the same height.
    case crossing
    /// A rock on a beam's line.
    case rock
    /// A fixed spire.
    case fixedSpire
    /// A tray kind with no disc left at the target.
    case scarceTray
    /// A beam at height 1 (the second layer).
    case stacking
    /// A target plinth stack of 2 discs under beams at both heights.
    case deepStack
    /// A board of 4 rows and 4 columns.
    case wideBoard
    /// An authored level that practises its band's idea with a harder start.
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D7).
///
/// `kinds` holds rows · columns cell kinds in row-major order; `target` is the hidden solving stacking (fixed spires'
/// stacks as stored, rocks empty); `start` is the plinths' start (rocks and fixed spires as in the target). The level
/// gets plinths with their start stacks, rocks and fixed spires with their target stacks. Checked by
/// ``SpireCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level initializer when
/// the compiler builds it. Cost: O(1) to create. Deterministic.
public struct SpireRecipe: Sendable, Equatable {
    /// The row count, 2 … 6 (row 0 north).
    public let rows: Int
    /// The column count, 2 … 6.
    public let columns: Int
    /// The height count, 1 … 3.
    public let heights: Int
    /// Every cell's kind, rows · columns entries in row-major order.
    public let kinds: [SpireCellKind]
    /// The hidden solving stacking: fixed spires' stacks as stored, rocks empty.
    public let target: SpireStacks
    /// The start stacking: plinths' start stacks; rocks and fixed spires as in the target.
    public let start: SpireStacks
    /// The tray: 1 … 6 kinds, transfers strictly ascending, counts 1 … 9.
    public let tray: [DiscKind]
    /// The beams, 1 … 12, each target the arrival of the target's trace.
    public let beams: [SpireBeam]
    /// The extra moves of the budget: budget = min(50, moves + slack), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: SpireIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(rows: Int, columns: Int, heights: Int, kinds: [SpireCellKind], target: SpireStacks,
                start: SpireStacks, tray: [DiscKind], beams: [SpireBeam], slack: Int, idea: SpireIdea?,
                note: String?) {
        self.rows = rows
        self.columns = columns
        self.heights = heights
        self.kinds = kinds
        self.target = target
        self.start = start
        self.tray = tray
        self.beams = beams
        self.slack = slack
        self.idea = idea
        self.note = note
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", research D2, D6).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct SpireBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The row count of every level, 2 … 6.
    public let rows: Int
    /// The column count of every level, 2 … 6.
    public let columns: Int
    /// The height count of every level, 1 … 3.
    public let heights: Int
    /// The tray kind count of every level, 1 … 6.
    public let kinds: Int
    /// The beam count, within 1 … 12.
    public let beams: ClosedRange<Int>
    /// Whether beams run along rows only (no column beams).
    public let rowsOnly: Bool
    /// The rock count, within 0 … cells − 1.
    public let rocks: ClosedRange<Int>
    /// The fixed spire count, within 0 … cells − 1 (rocks.upperBound + fixed.upperBound below the cell count).
    public let fixed: ClosedRange<Int>
    /// The spare discs per kind above the target's use, within 0 … 1.
    public let spare: ClosedRange<Int>
    /// The move range of generated levels, within 1 … 30.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, rows: Int, columns: Int, heights: Int, kinds: Int, beams: ClosedRange<Int>,
                rowsOnly: Bool, rocks: ClosedRange<Int>, fixed: ClosedRange<Int>, spare: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.rows = rows
        self.columns = columns
        self.heights = heights
        self.kinds = kinds
        self.beams = beams
        self.rowsOnly = rowsOnly
        self.rocks = rocks
        self.fixed = fixed
        self.spare = spare
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g05.curriculum`.
public enum SpireCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (0-based band) and the field name that is out of range.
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

    /// The stable reason code of every refusal: "r3-g05.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g05.curriculum" }
}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct SpireCurriculumManifest: Sendable, Equatable {
    /// Levels per band: 20.
    public static let perBand: Int = 20
    /// Authored levels at the start of each band: 2.
    public static let authoredPerBand: Int = 2
    /// The number of bands: 5.
    public static let bandCount: Int = 5
    /// The longest teaching note: 80 characters.
    public static let maxNoteLength: Int = 80
    /// The id an authored recipe is checked with: "cas-key".
    static let keyID: String = "cas-key"
    /// The budget an authored recipe is checked with: 50.
    static let keyBudget: Int = 50

    /// The catalog id, a lowercase slug.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [SpireBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [SpireRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks), each a level build and one judgement. Deterministic.
    /// - Throws: the first ``SpireCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [SpireBandShape],
                authored: [SpireRecipe]) throws(SpireCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: ColorAlchemySpiresLevel.maxIDLength) else {
            throw .manifest("id")
        }
        guard shapes.count == Self.bandCount else { throw .manifest("shapes") }
        guard authored.count == Self.bandCount * Self.authoredPerBand else { throw .manifest("authored") }
        for band in 0..<shapes.count {
            if let reason = Self.shapeProblem(shapes[band]) { throw .shape(band: band, reason: reason) }
        }
        for index in 0..<authored.count {
            if let reason = Self.recipeProblem(authored[index]) { throw .recipe(index: index, reason: reason) }
        }
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape`, or nil.
    private static func shapeProblem(_ shape: SpireBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !ColorAlchemySpiresLevel.rowRange.contains(shape.rows) { return "rows" }
        if !ColorAlchemySpiresLevel.columnRange.contains(shape.columns) { return "columns" }
        if !ColorAlchemySpiresLevel.heightRange.contains(shape.heights) { return "heights" }
        if !ColorAlchemySpiresLevel.kindRange.contains(shape.kinds) { return "kinds" }
        if !CurriculumText.isWithin(shape.beams, ColorAlchemySpiresLevel.beamRange) { return "beams" }
        let cells: Int = shape.rows * shape.columns
        if !CurriculumText.isWithin(shape.rocks, 0...(cells - 1)) { return "rocks" }
        if !CurriculumText.isWithin(shape.fixed, 0...(cells - 1))
            || shape.rocks.upperBound + shape.fixed.upperBound >= cells {
            return "fixed"
        }
        if !CurriculumText.isWithin(shape.spare, 0...1) { return "spare" }
        if !CurriculumText.isWithin(shape.moves, 1...30) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe, or nil.
    private static func recipeProblem(_ recipe: SpireRecipe) -> String? {
        let level: ColorAlchemySpiresLevel
        do throws(ColorAlchemySpiresError) {
            level = try ColorAlchemySpiresCompiler.level(from: recipe, id: keyID, budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        if !ColorAlchemySpiresPuzzle(level: level).isSolved(recipe.target) { return "target" }
        if recipe.start != level.startStacks || recipe.start == recipe.target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension SpireCurriculumManifest {
    /// The standard curriculum: id "color-alchemy-spires", seed 0x4341_5350_4952_4553 ("CASPIRES"), the band table of
    /// spec clarification 2 (after the planning probe of research D6) and the 10 authored teaching recipes of
    /// research D7.
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid). Deterministic.
    public static let standard: SpireCurriculumManifest = {
        do {
            return try SpireCurriculumManifest(id: "color-alchemy-spires", seed: 0x4341_5350_4952_4553,
                                               shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of the spec table (bands 4 and 5 narrowed to 2 kinds, band 5 to 3 … 4 rocks and a tight
    /// tray by the probe of T-R03G0503-002), 400 attempts per generated level.
    static let standardShapes: [SpireBandShape] = [
        SpireBandShape(name: "one-beam", rows: 2, columns: 3, heights: 1, kinds: 2, beams: 1...2, rowsOnly: true,
                       rocks: 0...0, fixed: 0...0, spare: 1...1, moves: 1...3, slack: 4, attempts: 400),
        SpireBandShape(name: "crossing", rows: 3, columns: 3, heights: 1, kinds: 3, beams: 3...4, rowsOnly: false,
                       rocks: 1...2, fixed: 0...0, spare: 1...1, moves: 2...5, slack: 3, attempts: 400),
        SpireBandShape(name: "fixed-spire", rows: 3, columns: 4, heights: 1, kinds: 3, beams: 4...5, rowsOnly: false,
                       rocks: 1...2, fixed: 1...2, spare: 0...1, moves: 3...7, slack: 3, attempts: 400),
        SpireBandShape(name: "stacking", rows: 3, columns: 4, heights: 2, kinds: 2, beams: 4...6, rowsOnly: false,
                       rocks: 1...2, fixed: 1...2, spare: 0...1, moves: 4...9, slack: 2, attempts: 400),
        SpireBandShape(name: "wide-board", rows: 4, columns: 4, heights: 2, kinds: 2, beams: 5...8, rowsOnly: false,
                       rocks: 3...4, fixed: 1...2, spare: 0...0, moves: 5...11, slack: 2, attempts: 400),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D7).
    ///
    /// Boards are written as rows of cell tokens: "R" a rock, "." an empty plinth, letters a plinth's discs bottom to
    /// top (A, B, C are tray kinds 0, 1, 2), "F:" and letters a fixed spire. Each recipe has exactly one solving
    /// stacking in the whole space (every plinth any stack of 0 … heights discs within the tray counts); the argument
    /// is written above each recipe in the words "row r needs +d" (the row beam's target minus its source and its
    /// fixed spires' transfers, mod 12) and "≠X" (a neighbour at that height already holds X). The arguments were
    /// cross-checked by an exhaustive enumeration while drafting; the compiler's acceptance (solver count 1 and a
    /// certificate re-checked by `ColorAlchemySpiresReplay.verifyCertificate`) is the proof. Moves 1, 2 | 2, 3 | 4, 4 |
    /// 6, 7 | 6, 11; slack the band's slack. Bands 1–2 and the fixed-spire level leave a disc of every kind in the
    /// tray (no `scarceTray` before band 3); bands 1–3 use one height; only band 5 is 4 × 4.
    static let standardAuthored: [SpireRecipe] = [
        // Authored 0 (oneBeam): A = 4, B = 5, tray 4 A, 3 B. Row 0 needs +2: of {0, 4, 5} three discs reach 2 (mod
        // 12) only as 5 + 4 + 5 = 14, and two B never sit side by side, so B A B. Row 1 needs +8: only 4 + 4 + 0,
        // so A . A. Columns hold B/A, A/., B/A: no conflict. Start: the middle A missing (1 place, no lift).
        recipe(rows: ["B A B", "A . A"], start: ["B . B", "A . A"], transfers: [4, 5], counts: [4, 3],
               beams: [row(0, 7, 9), row(1, 11, 7)], slack: 4, idea: .oneBeam,
               note: "Each disc turns the beam it sits under; place one disc so both beams arrive."),
        // Authored 1 (liftFirst): A = 4, B = 7, tray 3 A, 4 B. Row 0 needs +3: of {0, 4, 7} only 4 + 7 + 4 = 15, so
        // A B A (two A never adjacent). Row 1 needs +2: only 7 + 7 + 0 = 14, so B . B. Start: an A in the middle of
        // row 0 (lift it, place B: 2 moves).
        recipe(rows: ["A B A", "B . B"], start: ["A A A", "B . B"], transfers: [4, 7], counts: [3, 4],
               beams: [row(0, 11, 2), row(1, 5, 7)], slack: 4, idea: .liftFirst,
               note: "A wrong disc must come off first: lift it, then place the right one."),
        // Authored 2 (crossing): A = 2, B = 3, C = 5, tray 4 A, 3 B, 1 C; no rock. Row 0 needs +6 (sums stay below
        // 12 with one C): 3 + 3 + 0 (B . B) or 2 + 2 + 2 (A A A, adjacent) → B . B. Row 1 needs +4: only 2 + 2 + 0 →
        // A . A. Row 2 needs +2: one A, and only the middle is not under an A of row 1. Column 0 (+5 = 3 + 2) crosses
        // rows 0 and 1 at (0,0) and (1,0). Start: a B at (1,1) and a C at (2,0) to lift (2 moves).
        recipe(rows: ["B . B", "A . A", ". A ."], start: ["B . B", "A B A", "C A ."], transfers: [2, 3, 5],
               counts: [4, 3, 1], beams: [row(0, 1, 7), row(1, 5, 9), row(2, 7, 9), column(0, 9, 2)], slack: 3,
               idea: .crossing,
               note: "A row beam and a column beam can read the same spire; satisfy both at once."),
        // Authored 3 (rock): A = 2, B = 3, C = 11, tray 1 A, 3 B, 2 C; rock at (2,0). Row 0 needs +3: 3 + 0 + 0 (the
        // only other sum, 2 + 2 + 11, needs two A) → one B. Row 1 needs +11: one C. Row 2 (two plinths past the
        // rock) needs +3: one B. Column 1 needs +5: of its possible B, C, B only all three (3 + 11 + 3 = 17), so
        // every disc sits in column 1. Start: an A at (1,0) to lift, the two B to place (3 moves).
        recipe(rows: [". B .", ". C .", "R B ."], start: [". . .", "A C .", "R . ."], transfers: [2, 3, 11],
               counts: [1, 3, 2], beams: [row(0, 2, 5), row(1, 9, 8), row(2, 0, 3), column(1, 1, 6)], slack: 3,
               idea: .rock,
               note: "Rocks hold no disc and never turn a beam; the light passes over them unchanged."),
        // Authored 4 (fixedSpire): A = 3, B = 7, C = 9, tray 1 A, 3 B, 3 C (one of each left). Row 0 needs +9 past
        // its fixed C: 9 + 0 + 0, 7 + 7 + 7 or 3 + 9 + 9; (0,0) and (0,2) touch the fixed C (≠C), so B B B would
        // put two B side by side and 3 + 9 + 9 has no room → C at (0,3). Row 1 likewise: (1,1) and (1,3) touch the
        // fixed C → C at (1,0). Row 2 (rocks at (2,0), (2,2)) needs +2: only 7 + 7 → B at (2,1) and (2,3). Start:
        // B at (0,0) and (0,2) to lift, C at (0,3) and B at (2,3) to place (4 moves).
        recipe(rows: [". F:C . C", "C . F:C .", "R B R B"], start: ["B F:C B .", "C . F:C .", "R B R ."],
               transfers: [3, 7, 9], counts: [1, 3, 3],
               beams: [row(0, 11, 5), row(1, 3, 9), row(2, 1, 3), column(0, 7, 4), column(3, 11, 3)], slack: 3,
               idea: .fixedSpire,
               note: "Fixed spires cannot move, and no neighbour may hold their disc at their height."),
        // Authored 5 (scarceTray): A = 2, B = 3, C = 8, tray 2 A, 2 B, 1 C: every disc is used. Row 0 needs +6: 3 + 3
        // (8 + 8 + 2 needs two C) → B . B. Row 1 needs +4: 2 + 2 (8 + 8 needs two C) → A . A. Row 2 needs +8 past
        // its fixed C and A: one C, and (2,1) touches the fixed C → C at (2,2). Start: C and A in row 1 to swap and
        // lift, the C of row 2 to place (4 moves).
        recipe(rows: ["B . B R", "A . A R", "F:C . C F:A"], start: ["B . B R", "C A A R", "F:C . . F:A"],
               transfers: [2, 3, 8], counts: [2, 2, 1],
               beams: [row(0, 1, 7), row(1, 4, 8), row(2, 4, 10), column(0, 8, 9), column(2, 4, 5)], slack: 3,
               idea: .scarceTray, note: "Every disc in the tray is needed: there is none to spare."),
        // Authored 6 (stacking): A = 3, B = 4, tray 5 A, 5 B (tight). Row 1 at height 1 needs +3 past the fixed top
        // B: (1,2) must hold a top A (≠B beside the fixed top), so a bottom too, ≠A beside the fixed bottom A → B A;
        // no beam at height 0 reads it (no deepStack). Rows 0 and 2 need +2 at height 0: of k A and m B with
        // k + m ≤ 4 only 2 A + 2 B (3 + 3 + 4 + 4 = 14), alternating; (0,1) and (2,1) sit by the fixed bottom A → A B
        // A B. That uses all 10 discs, so no other disc fits. Start: (1,2) holds a lone A, (0,3) is empty, (2,0) a B
        // (6 moves).
        recipe(rows: ["A B A B", "R F:AB BA R", "A B A B"], start: ["A B A .", "R F:AB A R", "B B A B"],
               transfers: [3, 4], counts: [5, 5], beams: [row(0, 3, 5), row(2, 6, 8), row(1, 1, 8, height: 1)],
               slack: 2, idea: .stacking,
               note: "A beam at the second height reads only the top disc of each spire."),
        // Authored 7 (deepStack): A = 1, B = 4, tray 6 A, 5 B (tight). Row 1 at height 0 needs +2 past the fixed B:
        // both plinths touch the fixed bottom B (≠B), so A and A; at height 1 needs +8 past the fixed top A: both ≠A,
        // so B and B → (1,0) = (1,2) = A B, read by beams at both heights. Row 0 needs +10: only 2 A + 2 B (k + m ≤
        // 4), alternating, (0,0) above a bottom A → B A B A. Row 2 (rock at (2,0)) needs +6: only 2 A + 1 B, B not
        // under the A of (1,2) → A B A. All 11 discs are used. Start: (1,0) a lone B, (1,2) a lone A, (0,3) empty,
        // (2,2) an A (7 moves).
        recipe(rows: ["B A B A", "AB F:BA AB R", "R A B A"], start: ["B A B .", "B F:BA A R", "R A A A"],
               transfers: [1, 4], counts: [6, 5],
               beams: [row(0, 0, 10), row(1, 2, 8), row(2, 7, 1), row(1, 9, 6, height: 1)], slack: 2,
               idea: .deepStack,
               note: "One spire, two beams: its bottom disc feeds one, its top disc the other."),
        // Authored 8 (wideBoard): A = 3, B = 7, tray 6 A, 8 B (tight). Row 1: (1,2) ≠A beside the fixed bottom A and
        // ≠B beside the fixed top B; height 0 needs +10 = 7 + 3 → B then A; height 1 needs +10 → A then B, so (1,2) =
        // B A and (1,3) = A B. Row 0 needs +8: only 2 A + 2 B (3 + 3 + 7 + 7 = 20), alternating, (0,1) above the
        // fixed A → A B A B. Row 2 needs +5: only 1 A + 2 B; A only at (2,0) (the others sit under an A) → A B R B.
        // Row 3 needs +5: B A B with (3,1) under the B of (2,1) taking the A. All 14 discs are used. Start: 6 moves.
        recipe(rows: ["A B A B", "R F:AB BA AB", "A B R B", "B A B R"],
               start: ["A B . B", "R F:AB B AB", "B . R B", "B . B R"], transfers: [3, 7], counts: [6, 8],
               beams: [row(0, 5, 1), row(1, 8, 9), row(2, 1, 6), row(3, 10, 3), row(1, 4, 9, height: 1)], slack: 2,
               idea: .wideBoard,
               note: "Four rows of four: settle each row beam and let the neighbours place the rest."),
        // Authored 9 (practice, wideBoard): A = 2, B = 9, tray 6 A, 5 B (tight). Row 1: (1,1) ≠B beside the fixed
        // bottom B and ≠A beside the fixed top A; both heights need +11 = 2 + 9 → (1,0) = B A, (1,1) = A B. Row 0
        // needs +8: only 1 A + 2 B (2 + 9 + 9 = 20), B not side by side → B A B past the rock. Row 2 needs +1: only
        // 2 A + 1 B; (2,0) and (2,2) sit under a bottom B → A R A B. Row 3 needs +2 past the fixed B: (3,1) ≠B, (3,2)
        // ≠A (under A) → A at (3,1); column 2 (+1 = 2 + 9 + 2) crosses row 0. All 11 discs are used. Start: wrong
        // bottoms at (1,0), (0,2) and (2,0) to lift; 11 moves.
        recipe(rows: ["R B A B", "BA AB F:BA R", "A R A B", "F:B A . R"],
               start: ["R B B B", "A . F:BA R", "B R A .", "F:B . . R"], transfers: [2, 9], counts: [6, 5],
               beams: [row(0, 6, 2), row(1, 0, 8), row(2, 3, 4), row(3, 8, 7), column(2, 1, 2),
                       row(1, 10, 11, height: 1)],
               slack: 2, idea: .practice,
               note: "The wide board again, with more wrong discs to lift before the beams agree."),
    ]

    /// A row beam along row `index` at `height` from hue `source` to hue `target` (both 0 … 11).
    private static func row(_ index: Int, _ source: Int, _ target: Int, height: Int = 0) -> SpireBeam {
        SpireBeam(axis: .row, index: index, height: height, source: HueStep(wrapping: source),
                  target: HueStep(wrapping: target))
    }

    /// A column beam down column `index` at `height` from hue `source` to hue `target` (both 0 … 11).
    private static func column(_ index: Int, _ source: Int, _ target: Int, height: Int = 0) -> SpireBeam {
        SpireBeam(axis: .column, index: index, height: height, source: HueStep(wrapping: source),
                  target: HueStep(wrapping: target))
    }

    /// One board token: "R" a rock, "." an empty plinth, letters a plinth's discs, "F:" and letters a fixed spire.
    private static func cell(_ token: Substring) -> (kind: SpireCellKind, stack: [Int]) {
        if token == "R" { return (.rock, []) }
        if token == "." { return (.plinth, []) }
        var kind: SpireCellKind = .plinth
        var letters: Substring = token
        if token.hasPrefix("F:") {
            kind = .fixed
            letters = token.dropFirst(2)
        }
        var stack: [Int] = []
        for scalar in letters.unicodeScalars {
            guard scalar.value >= 0x41 && scalar.value <= 0x46 else {
                preconditionFailure("an authored board token is R, ., letters A … F or F: and letters")
            }
            stack.append(Int(scalar.value) - 0x41)
        }
        return (kind, stack)
    }

    /// The cells of a board written as rows of space-separated tokens, row-major.
    private static func cells(_ rows: [String]) -> [(kind: SpireCellKind, stack: [Int])] {
        var result: [(kind: SpireCellKind, stack: [Int])] = []
        for line in rows {
            for token in line.split(separator: " ") { result.append(cell(token)) }
        }
        return result
    }

    /// An authored recipe: `rows` is the target board, `start` the start board (its rocks and fixed spires must match
    /// the target's), heights the tallest stack written (1 or 2), `transfers` and `counts` the tray.
    private static func recipe(rows: [String], start: [String], transfers: [Int], counts: [Int],
                               beams: [SpireBeam], slack: Int, idea: SpireIdea, note: String) -> SpireRecipe {
        let target: [(kind: SpireCellKind, stack: [Int])] = cells(rows)
        let begin: [(kind: SpireCellKind, stack: [Int])] = cells(start)
        precondition(target.count == begin.count, "an authored start board has the target's size")
        var kinds: [SpireCellKind] = []
        var targetStacks: [[Int]] = []
        var startStacks: [[Int]] = []
        var heights: Int = 1
        for index in 0..<target.count {
            precondition(target[index].kind == begin[index].kind, "an authored start keeps the target's cell kinds")
            kinds.append(target[index].kind)
            targetStacks.append(target[index].stack)
            startStacks.append(begin[index].stack)
            heights = max(heights, target[index].stack.count, begin[index].stack.count)
        }
        var tray: [DiscKind] = []
        for index in 0..<min(transfers.count, counts.count) {
            tray.append(DiscKind(transfer: transfers[index], count: counts[index]))
        }
        let columns: Int = rows.first?.split(separator: " ").count ?? 0
        return SpireRecipe(rows: rows.count, columns: columns, heights: heights, kinds: kinds,
                           target: SpireStacks(cells: targetStacks), start: SpireStacks(cells: startStacks),
                           tray: tray, beams: beams, slack: slack, idea: idea, note: note)
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its least-move witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solvingStackings == 1`, the witness verifies on
/// `level` and `moveCount ≤ level.budget`. Cost: O(1) to create. Deterministic.
public struct SpireCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "cas-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: ColorAlchemySpiresLevel
    /// The solving stacking (rocks empty, fixed spires as stored).
    public let target: SpireStacks
    /// The lifts and places from the start to the target (the solver's order: every lift, then every place).
    public let moves: [SpireMove]
    /// The least move distance, `moves.count`.
    public let moveCount: Int
    /// The number of plinths whose target stack differs from the start.
    public let changedPlinths: Int
    /// The number of solving stackings in the whole space (1 for every catalog level).
    public let solvingStackings: Int
    /// The puzzle move from the target that breaks the solution and the judge's reason.
    public let contrast: SpireContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: SpireIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: ColorAlchemySpiresLevel, target: SpireStacks, moves: [SpireMove],
                moveCount: Int, changedPlinths: Int, solvingStackings: Int, contrast: SpireContrast?,
                idea: SpireIdea?, note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.moves = moves
        self.moveCount = moveCount
        self.changedPlinths = changedPlinths
        self.solvingStackings = solvingStackings
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct SpireCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "ColorAlchemySpiresCurriculum" with extension "json".
    public static let resourceName: String = "ColorAlchemySpiresCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [SpireCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [SpireCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <target>"
    /// (spec clarification 4; see the file header): 64 lowercase hex characters.
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        var lines: [String] = []
        lines.reserveCapacity(entries.count)
        for entry in entries { lines.append(Self.digestLine(entry)) }
        return CurriculumText.catalogDigest(id: id, lines: lines)
    }

    /// The digest line of `entry` (without its LF).
    static func digestLine(_ entry: SpireCurriculumEntry) -> String {
        var stacks: [String] = []
        stacks.reserveCapacity(entry.target.cells.count)
        for stack in entry.target.cells { stacks.append(CurriculumText.joined(stack)) }
        return entry.level.fingerprint + " " + String(entry.moveCount) + " " + stacks.joined(separator: ";")
    }

    /// The stored form: JSON with sorted keys and no whitespace, then one LF (see the file header).
    ///
    /// Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: StoredCurriculum = StoredCurriculum(
            schema: Self.schema, id: id, seed: CurriculumText.seedHex(seed), entries: stored, rejections: rejections,
            digest: digest)
        var data: Data
        do {
            data = try ColorAlchemySpiresLevel.encoder.encode(document)
        } catch {
            preconditionFailure("a catalog always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// Decodes and checks a stored catalog. Order: unreadable JSON → `resource`; schema → `schema(n)`; malformed
    /// fields or levels → `resource`; digest → `digest` (see the file header).
    ///
    /// Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``SpireCurriculumError/resource``, ``SpireCurriculumError/schema(_:)`` or
    ///   ``SpireCurriculumError/digest``.
    public static func decode(_ data: Data) throws(SpireCurriculumError) -> SpireCurriculum {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .resource }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let document: StoredCurriculum
        do { document = try JSONDecoder().decode(StoredCurriculum.self, from: data) } catch { throw .resource }
        guard let seed = CurriculumText.seed(hex: document.seed),
              CurriculumText.seedHex(seed) == document.seed else { throw .resource }
        var entries: [SpireCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: SpireCurriculum = SpireCurriculum(id: document.id, seed: seed, entries: entries,
                                                       rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `ColorAlchemySpiresCurriculum.json` of the module.
    ///
    /// Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``. Deterministic for a given resource.
    /// - Throws: ``SpireCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(SpireCurriculumError) -> SpireCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(SpireCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    /// The reason of a stored reason text `hue.<beam>` or `conflict.<first>-<second>.<height>`, or nil when it does
    /// not parse (the inverse of the judgement digest's reason text for a non-nil reason). Canonical decimals only.
    static func reason(text: String) -> SpireBlock? {
        let parts: [Substring] = text.split(separator: ".", omittingEmptySubsequences: false)
        if parts.count == 2, parts[0] == "hue", let beam = CurriculumText.canonicalInteger(parts[1]) {
            return .wrongHue(beam: beam)
        }
        guard parts.count == 3, parts[0] == "conflict", let height = CurriculumText.canonicalInteger(parts[2]) else {
            return nil
        }
        let cells: [Substring] = parts[1].split(separator: "-", omittingEmptySubsequences: false)
        guard cells.count == 2, let first = CurriculumText.canonicalInteger(cells[0]),
              let second = CurriculumText.canonicalInteger(cells[1]) else { return nil }
        return .conflict(SpireConflict(pair: CellPair(first: first, second: second), height: height))
    }

    /// The stored reason text of `reason`: `hue.<beam>` or `conflict.<first>-<second>.<height>`.
    static func reasonText(_ reason: SpireBlock) -> String {
        switch reason {
        case .wrongHue(let beam):
            return "hue.\(beam)"
        case .conflict(let conflict):
            return "conflict.\(conflict.pair.first)-\(conflict.pair.second).\(conflict.height)"
        }
    }

    /// The stored row of a move: `[cell, kind]` for a place, `[cell, -1]` for a lift.
    static func moveRow(_ move: SpireMove) -> [Int] {
        switch move {
        case .place(let cell, let kind): return [cell, kind]
        case .lift(let cell): return [cell, -1]
        }
    }

    /// The move of a stored row, or nil when it is not `[cell, kind]` with kind ≥ −1.
    static func move(row: [Int]) -> SpireMove? {
        guard row.count == 2, row[1] >= -1 else { return nil }
        return row[1] == -1 ? .lift(cell: row[0]) : .place(cell: row[0], kind: row[1])
    }

    // MARK: Stored form

    /// The schema alone, read first.
    private struct Probe: Decodable {
        let schema: Int
    }

    /// The stored catalog.
    private struct StoredCurriculum: Codable {
        let schema: Int
        let id: String
        let seed: String
        let entries: [StoredEntry]
        let rejections: [String: Int]
        let digest: String
    }

    /// The stored contrast: the move row and the judge's reason text.
    private struct StoredContrast: Codable {
        let move: [Int]
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable {
        let index: Int
        let band: Int
        let level: StoredJSONValue
        let target: [[Int]]
        let moves: [[Int]]
        let moveCount: Int
        let changedPlinths: Int
        let solvingStackings: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: SpireCurriculumEntry) {
            index = entry.index
            band = entry.band
            do {
                level = try JSONDecoder().decode(StoredJSONValue.self, from: entry.level.canonicalData())
            } catch {
                preconditionFailure("a level's own JSON always reads back: \(error)")
            }
            target = entry.target.cells
            var rows: [[Int]] = []
            for move in entry.moves { rows.append(SpireCurriculum.moveRow(move)) }
            moves = rows
            moveCount = entry.moveCount
            changedPlinths = entry.changedPlinths
            solvingStackings = entry.solvingStackings
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(move: SpireCurriculum.moveRow(contrast.move),
                                               reason: SpireCurriculum.reasonText(contrast.reason))
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder.
        func entry() throws(SpireCurriculumError) -> SpireCurriculumEntry {
            var levelData: Data
            do { levelData = try ColorAlchemySpiresLevel.encoder.encode(level) } catch { throw .resource }
            levelData.append(0x0A)
            let decoded: ColorAlchemySpiresLevel
            do { decoded = try ColorAlchemySpiresLevel.decode(levelData) } catch { throw .resource }
            var list: [SpireMove] = []
            for row in moves {
                guard let move = SpireCurriculum.move(row: row) else { throw .resource }
                list.append(move)
            }
            guard moveCount == list.count else { throw .resource }
            var breaking: SpireContrast? = nil
            if let contrast {
                guard let move = SpireCurriculum.move(row: contrast.move),
                      let reason = SpireCurriculum.reason(text: contrast.reason) else { throw .resource }
                breaking = SpireContrast(move: move, reason: reason)
            }
            var tag: SpireIdea? = nil
            if let idea {
                guard let known = SpireIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return SpireCurriculumEntry(
                index: index, band: band, level: decoded, target: SpireStacks(cells: target), moves: list,
                moveCount: moveCount, changedPlinths: changedPlinths, solvingStackings: solvingStackings,
                contrast: breaking, idea: tag, note: note, palette: palette, variety: variety)
        }
    }
}
