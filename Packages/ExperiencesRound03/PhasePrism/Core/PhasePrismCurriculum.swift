// PhasePrismCurriculum — feature R03-G08-03 T-R03G0803-013 (agent C) (FR-R03G0803-001 … 003, 008 … 012;
// SC-R03G0803-004, 005, 007; clarifications 1 … 4 and the second-pass session; research D5, D7, D8;
// contracts/curriculum.md). The curriculum of Phase Prism: the teaching ideas, the recipes (authored and generated
// levels are both built from a recipe by `PhasePrismCompiler`), the five band shapes, the manifest (id, seed, shapes,
// 10 authored recipes), the compiled catalog of 100 entries, its digest and its stored JSON resource. Tests:
// T-R03G0803-012 (`PhasePrismCurriculumTests`).
//
// Manifest checks (in this order; the first bad value throws): id a lowercase slug [a-z0-9-] of 1 … 64 characters
// (`manifest("id")`); then the shared `CurriculumManifestCheck`: exactly 5 shapes (`manifest("shapes")`), exactly 10
// authored recipes (`manifest("authored")`); per shape, in band order (`shape(band:reason:)`, reason the field name):
// name 1 … 32 characters, lanes within 2 … 6, layers within 1 … 8, packets within 1 … 3, dials within 0 … 3 with
// dials.upper ≤ packets.upper ("dials"), dialSize within 2 … 4, adjustable within 1 … 8, fixed within 0 … 16, maxArm
// 0 or 3, beads within 1 … 8, traps within 0 … 12, moves within 1 … 32, slack 0 … 10, attempts 1 … 10,000 (ranges
// through `CurriculumText.isWithin`); per authored recipe, in order (`recipe(index:reason:)`): the level initializer's
// checks with id "pp-key" and budget 60 (reason the refused field's reason code, e.g. "r3-g08.arm"), the target a
// board of the level (`PhasePrismPuzzle.isBoard`) that the judgement solves ("target"), the start (every chamber's
// `phase`, every packet's `harmonic`) other than the target ("start"), slack 0 … 10, an idea, and a note of 1 … 80
// characters. Whether an authored level is fair (one solving setting, a certificate, a contrast, a verifying witness,
// its ideas taught) is the compiler's acceptance check (`compileBand` refuses the whole band with
// `recipe(index:reason:)` and the rejection key).
//
// Stored form (schema 1, research D5): the shared `CurriculumDocument` encoded with `CanonicalJSON.encoder`
// (`.sortedKeys`, no whitespace) plus one LF; keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16
// lowercase hex digits). An entry holds `band`, `changedVariables`, `contrast` ({move, reason}: the move as
// `[variable, direction]` with variable "chamber.<i>" or "harmonic.<p>", the play's control names, and the reason as
// the judgement's `canonicalText`; absent when nil), `idea` (absent when nil), `index`, `level` (the level's own
// canonical JSON object as a `StoredJSONValue`, so its fingerprint survives a round trip), `moveCount`, `moves` (rows
// `[variable, direction]`, direction ±1), `note` (absent when nil), `palette`, `solutionCount`, `target`
// ({harmonics, phases}) and `variety` (JSON numbers). The digest is `CurriculumText.catalogDigest` (SHA-256 hex of
// "<id>\n" then one line per entry) with the lines "<fingerprint> <moveCount> <phases> <harmonics>", the target's
// phases and harmonics each joined by "," (`CurriculumText.joined`, spec clarification 4). Decode order: the document
// (`CurriculumDocument.decoded`: unreadable JSON or no schema → `resource`; schema other than 1 → `schema(n)`; a
// missing or mistyped field or a seed that is not the canonical 16 hex digits → `resource`); then per entry a level
// that `PhasePrismLevel.decode` refuses (noncanonical included), an unknown idea, a move or contrast row that is not
// ["chamber.<i>" or "harmonic.<p>" with a canonical index, ±1], a reason text that does not parse as `beadDim` or
// `trapLit`, or a move count other than the moves' count → `resource`; a stored digest that differs from the
// recomputed one → `digest`. Integers and fixed strings only; no clock, no random source. Modelled on Bessel
// Fountain's curriculum (R03-G07-03).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A teaching idea of the curriculum (spec "Ideas"), introduced in this order: band 1 `beads`, `turnBack`; band 2
/// `trap`, `fixedChamber`; band 3 `harmonicDial`, `arm`; band 4 `twoPackets`, `sharedChamber`; band 5 `wideCrystal`.
///
/// `practice` tags an authored level that repeats its band's ideas with a harder start. Stored as the raw value.
/// Cost: O(1). Deterministic.
public enum PrismIdea: String, Sendable, Codable, CaseIterable {
    /// Light reaches beads at full intensity (every level uses it).
    case beads
    /// The witness turns a dial by −1.
    case turnBack
    /// At least one trap facet.
    case trap
    /// A chamber whose phase dial never turns.
    case fixedChamber
    /// A packet whose harmonic dial turns (more than one allowed harmonic).
    case harmonicDial
    /// A chamber with an arm other than 0.
    case arm
    /// Two or more packets.
    case twoPackets
    /// A chamber that receives light from two packets at the target.
    case sharedChamber
    /// Six lanes, seven or more layers, or three packets.
    case wideCrystal
    /// An authored level that practises its band's ideas with a harder start.
    case practice
}

/// The recipe of a level: everything but its id and budget, which the compiler sets (research D2, D7).
///
/// Ranges: `lanes` 2 … 6, `layers` 1 … 8, `chambers` with their start phases (the level rules of R03-G08-01),
/// `packets` with their start harmonics and beads, `traps` sorted by (layer, lane), `target` one phase per chamber
/// (a fixed chamber's equals its phase) and one harmonic per packet, `slack` 0 … 10, `note` 1 … 80 characters.
/// Checked by ``PrismCurriculumManifest/init(id:seed:shapes:authored:)`` for authored recipes and by the level
/// initializer when the compiler builds it. Cost: O(1) to create. Deterministic.
public struct PrismRecipe: Sendable, Equatable {
    /// The lane count, 2 … 6.
    public let lanes: Int
    /// The layer count, 1 … 8.
    public let layers: Int
    /// The chambers; each `phase` is the start of its dial (a fixed chamber's only phase).
    public let chambers: [PrismChamber]
    /// The packets; each `harmonic` is the start harmonic, beads included.
    public let packets: [PrismPacket]
    /// The trap facets, sorted by (layer, lane).
    public let traps: [PrismFacet]
    /// The hidden solving setting: every chamber's and packet's target value (fixed ones equal their start).
    public let target: PrismSetting
    /// The extra moves of the budget: budget = min(60, moves + slack), slack 0 … 10.
    public let slack: Int
    /// The idea an authored level teaches; nil for generated recipes.
    public let idea: PrismIdea?
    /// The one-line teaching note of an authored level (1 … 80 characters); nil for generated recipes.
    public let note: String?

    /// The recipe of the given values, unchecked. Cost: O(1).
    public init(lanes: Int, layers: Int, chambers: [PrismChamber], packets: [PrismPacket], traps: [PrismFacet],
                target: PrismSetting, slack: Int, idea: PrismIdea?, note: String?) {
        self.lanes = lanes
        self.layers = layers
        self.chambers = chambers
        self.packets = packets
        self.traps = traps
        self.target = target
        self.slack = slack
        self.idea = idea
        self.note = note
    }

    /// The start setting: every chamber's `phase` and every packet's `harmonic`. Cost: O(chambers + packets).
    /// Deterministic.
    public var start: PrismSetting {
        var phases: [Int] = []
        phases.reserveCapacity(chambers.count)
        for chamber in chambers { phases.append(chamber.phase) }
        var harmonics: [Int] = []
        harmonics.reserveCapacity(packets.count)
        for packet in packets { harmonics.append(packet.harmonic) }
        return PrismSetting(phases: phases, harmonics: harmonics)
    }
}

/// The shape of a difficulty band: what its generated levels may contain (spec "Band shapes", research D2, D6).
///
/// Ranges (checked by the manifest): see the file header. Cost: O(1) to create. Deterministic.
public struct PrismBandShape: Sendable, Equatable {
    /// The band's name, 1 … 32 characters.
    public let name: String
    /// The lane count range, within 2 … 6.
    public let lanes: ClosedRange<Int>
    /// The layer count range, within 1 … 8.
    public let layers: ClosedRange<Int>
    /// The packet count range, within 1 … 3.
    public let packets: ClosedRange<Int>
    /// The adjustable packet (harmonic dial) count range, within 0 … 3, its upper bound at most `packets.upperBound`.
    public let dials: ClosedRange<Int>
    /// The allowed-list size range of a harmonic dial, within 2 … 4.
    public let dialSize: ClosedRange<Int>
    /// The adjustable chamber count range, within 1 … 8.
    public let adjustable: ClosedRange<Int>
    /// The fixed chamber count range, within 0 … 16.
    public let fixed: ClosedRange<Int>
    /// The largest arm of any chamber: 0 or 3.
    public let maxArm: Int
    /// The bead count range per packet, within 1 … 8.
    public let beads: ClosedRange<Int>
    /// The trap count range, within 0 … 12.
    public let traps: ClosedRange<Int>
    /// The move range of generated levels, within 1 … 32.
    public let moves: ClosedRange<Int>
    /// The extra moves of each level's budget, 0 … 10.
    public let slack: Int
    /// The attempts per generated level, 1 … 10,000.
    public let attempts: Int

    /// The shape of the given values, unchecked (the manifest checks it). Cost: O(1).
    public init(name: String, lanes: ClosedRange<Int>, layers: ClosedRange<Int>, packets: ClosedRange<Int>,
                dials: ClosedRange<Int>, dialSize: ClosedRange<Int>, adjustable: ClosedRange<Int>,
                fixed: ClosedRange<Int>, maxArm: Int, beads: ClosedRange<Int>, traps: ClosedRange<Int>,
                moves: ClosedRange<Int>, slack: Int, attempts: Int) {
        self.name = name
        self.lanes = lanes
        self.layers = layers
        self.packets = packets
        self.dials = dials
        self.dialSize = dialSize
        self.adjustable = adjustable
        self.fixed = fixed
        self.maxArm = maxArm
        self.beads = beads
        self.traps = traps
        self.moves = moves
        self.slack = slack
        self.attempts = attempts
    }
}

/// Why a manifest, a compilation or a stored catalog was refused. Reason code `r3-g08.curriculum`.
public enum PrismCurriculumError: ReasonCodedError, Sendable, Equatable {
    /// The manifest itself: "id", "shapes" (not 5) or "authored" (not 10).
    case manifest(String)
    /// A band shape (0-based band) and the field name that is out of range ("band" for a band outside the manifest).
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

    /// The stable reason code of every refusal: "r3-g08.curriculum". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g08.curriculum" }
}

/// The manifest problems of `CurriculumManifestCheck` and the band-fill failures, carried by the existing `manifest`,
/// `shape`, `recipe` and `exhausted` cases.
extension PrismCurriculumError: CurriculumFillFailure {}

/// The curriculum manifest: id, seed, 5 band shapes and the 10 authored recipes (2 per band, band order).
public struct PrismCurriculumManifest: Sendable, Equatable {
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
    /// The id an authored recipe is checked with: "pp-key".
    static let keyID: String = "pp-key"
    /// The budget an authored recipe is checked with: 60.
    static let keyBudget: Int = 60

    /// The catalog id, a lowercase slug of 1 … 64 characters.
    public let id: String
    /// The seed every generated level derives from (any 64-bit value).
    public let seed: UInt64
    /// The 5 band shapes in band order.
    public let shapes: [PrismBandShape]
    /// The 10 authored recipes: `authored[2b]` and `authored[2b + 1]` open band b.
    public let authored: [PrismRecipe]

    /// A checked manifest (see the file header for the ranges and order).
    ///
    /// Cost: O(shapes + recipes · level checks), each a level build, one board check and one judgement.
    /// Deterministic.
    /// - Throws: the first ``PrismCurriculumError`` (`manifest`, `shape` or `recipe`) in the validation order.
    public init(id: String, seed: UInt64, shapes: [PrismBandShape],
                authored: [PrismRecipe]) throws(PrismCurriculumError) {
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else { throw .manifest("id") }
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: authored, bandCount: Self.bandCount, authoredPerBand: Self.authoredPerBand,
            as: PrismCurriculumError.self, shapeProblem: Self.shapeProblem, recipeProblem: Self.recipeProblem)
        self.id = id
        self.seed = seed
        self.shapes = shapes
        self.authored = authored
    }

    // MARK: Validation

    /// The first out-of-range field of `shape`, or nil.
    static func shapeProblem(_ shape: PrismBandShape) -> String? {
        if shape.name.isEmpty || shape.name.count > 32 { return "name" }
        if !CurriculumText.isWithin(shape.lanes, PhasePrismLevel.laneRange) { return "lanes" }
        if !CurriculumText.isWithin(shape.layers, PhasePrismLevel.layerRange) { return "layers" }
        if !CurriculumText.isWithin(shape.packets, PhasePrismLevel.packetRange) { return "packets" }
        if !CurriculumText.isWithin(shape.dials, 0...3) || shape.dials.upperBound > shape.packets.upperBound {
            return "dials"
        }
        if !CurriculumText.isWithin(shape.dialSize, 2...4) { return "dialSize" }
        if !CurriculumText.isWithin(shape.adjustable, 1...PhasePrismLevel.maxAdjustableChambers) {
            return "adjustable"
        }
        if !CurriculumText.isWithin(shape.fixed, 0...16) { return "fixed" }
        if shape.maxArm != 0 && shape.maxArm != 3 { return "maxArm" }
        if !CurriculumText.isWithin(shape.beads, PhasePrismLevel.beadRange) { return "beads" }
        if !CurriculumText.isWithin(shape.traps, 0...PhasePrismLevel.maxTraps) { return "traps" }
        if !CurriculumText.isWithin(shape.moves, 1...32) { return "moves" }
        if !(0...10).contains(shape.slack) { return "slack" }
        if !(1...10_000).contains(shape.attempts) { return "attempts" }
        return nil
    }

    /// The first refused part of an authored recipe, or nil.
    static func recipeProblem(_ recipe: PrismRecipe) -> String? {
        let level: PhasePrismLevel
        do throws(PhasePrismError) {
            level = try PhasePrismLevel(id: keyID, lanes: recipe.lanes, layers: recipe.layers,
                                        chambers: recipe.chambers, packets: recipe.packets, traps: recipe.traps,
                                        budget: keyBudget)
        } catch {
            return error.reasonCode
        }
        if !PhasePrismPuzzle(level: level).isBoard(recipe.target)
            || PhasePrismCrystal.judge(level, recipe.target) != .solved {
            return "target"
        }
        if level.startSetting == recipe.target { return "start" }
        if !(0...10).contains(recipe.slack) { return "slack" }
        if recipe.idea == nil { return "idea" }
        guard let note = recipe.note, !note.isEmpty, note.count <= maxNoteLength else { return "note" }
        return nil
    }
}

// MARK: - The standard manifest

extension PrismCurriculumManifest {
    /// The standard curriculum: id "phase-prism", seed 0x5048_5052_4953_4D31 ("PHPRISM1"), the band table of the
    /// spec (after the planning narrowing of research D6) and the 10 authored teaching recipes of research D7.
    ///
    /// Built once; a refusal would be a programming error (the manifest tests prove it valid). Deterministic.
    public static let standard: PrismCurriculumManifest = {
        do {
            return try PrismCurriculumManifest(id: "phase-prism", seed: 0x5048_5052_4953_4D31,
                                               shapes: standardShapes, authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of the spec table, 2,000 attempts per generated level (research D6: about 15 attempts per
    /// accepted band-5 level in the planning probe).
    static let standardShapes: [PrismBandShape] = [
        PrismBandShape(name: "first-light", lanes: 2...3, layers: 2...3, packets: 1...1, dials: 0...0,
                       dialSize: 2...2, adjustable: 1...2, fixed: 0...0, maxArm: 0, beads: 1...2, traps: 0...0,
                       moves: 1...2, slack: 4, attempts: 2_000),
        PrismBandShape(name: "traps", lanes: 3...4, layers: 3...4, packets: 1...1, dials: 0...0,
                       dialSize: 2...2, adjustable: 2...3, fixed: 0...2, maxArm: 0, beads: 1...3, traps: 1...2,
                       moves: 3...5, slack: 3, attempts: 2_000),
        PrismBandShape(name: "harmonics", lanes: 3...4, layers: 4...5, packets: 1...1, dials: 1...1,
                       dialSize: 2...3, adjustable: 2...4, fixed: 0...2, maxArm: 3, beads: 2...3, traps: 1...3,
                       moves: 3...7, slack: 3, attempts: 2_000),
        PrismBandShape(name: "two-packets", lanes: 4...5, layers: 5...6, packets: 2...2, dials: 0...1,
                       dialSize: 2...3, adjustable: 3...5, fixed: 1...3, maxArm: 3, beads: 2...3, traps: 2...4,
                       moves: 4...9, slack: 2, attempts: 2_000),
        PrismBandShape(name: "wide-crystals", lanes: 5...6, layers: 6...8, packets: 2...3, dials: 1...2,
                       dialSize: 2...4, adjustable: 4...5, fixed: 1...4, maxArm: 3, beads: 2...4, traps: 3...6,
                       moves: 5...12, slack: 2, attempts: 2_000),
    ]

    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D7).
    ///
    /// Rows: `chambers` hold `[lane, layer, arm, start phase, adjustable (1) or fixed (0)]` in (layer, lane) order,
    /// beads and `traps` `[layer, lane]`; `phases` and `harmonics` are the target. Each recipe lies within its band's
    /// shape and uses the band's slack. Moves 1, 2 | 3, 4 | 4, 5 | 6, 7 | 8, 10; setting spaces 4, 16 | 16, 16 |
    /// 32, 48 | 256, 192 | 768, 2,048. While drafting, each recipe was checked on a model of the committed light rule
    /// (an exhaustive enumeration found exactly one solving setting, the target, and a contrasting turn); the
    /// compiler's acceptance (solver count 1 and a certificate re-checked by `PhasePrismReplay.verifyCertificate`)
    /// is the proof. A harmonic dial is observable only through a chamber with an odd arm, so the band-3 opener uses
    /// arms already; its second level teaches arms on the adjustable chambers.
    static let standardAuthored: [PrismRecipe] = [
        // Authored 0 (beads): the packet enters lane 1; the one chamber must swap it (phase 2) onto the bead under
        // layer 2 on lane 0. Phases 0, 1 and 3 leave the bead dim. One +1 turn.
        recipe(lanes: 2, layers: 2, chambers: [[0, 1, 0, 1, 1]],
               packets: [packet(1, 1, [1], [[2, 0]])], traps: [],
               phases: [2], harmonics: [1], slack: 4, idea: .beads,
               note: "Turn the one chamber until it swaps the light onto the glowing bead."),
        // Authored 1 (turnBack): two swaps carry the light from lane 0 to the bead on lane 2 under layer 2. The second
        // chamber starts at 3, one turn past its swap: a −1 turn beats three +1 turns.
        recipe(lanes: 3, layers: 2, chambers: [[0, 1, 0, 1, 1], [1, 2, 0, 3, 1]],
               packets: [packet(0, 1, [1], [[2, 2]])], traps: [],
               phases: [2, 2], harmonics: [1], slack: 4, idea: .turnBack,
               note: "Dials turn both ways: one step back is shorter than three steps forward."),
        // Authored 2 (trap): without the trap on lane 1 under layer 2 four settings solve (the two chambers then act
        // only through their phase sum); the trap forces the light out to lane 0 and back. Turns +1, +1, +1.
        recipe(lanes: 3, layers: 3, chambers: [[0, 1, 0, 0, 1], [0, 3, 0, 1, 1]],
               packets: [packet(1, 1, [1], [[3, 1]])], traps: [[2, 1]],
               phases: [2, 2], harmonics: [1], slack: 3, idea: .trap,
               note: "A trap must stay dark: send the light around it and bring it back."),
        // Authored 3 (fixedChamber): the fixed chamber in layer 3 always splits (phase 3); the first chamber must
        // split the light (phase 1) so that the fixed one rejoins it on lane 1. Four turns.
        recipe(lanes: 3, layers: 3, chambers: [[0, 1, 0, 3, 1], [1, 2, 0, 2, 1], [0, 3, 0, 3, 0]],
               packets: [packet(1, 1, [1], [[3, 1]])], traps: [[1, 2], [2, 2]],
               phases: [1, 0, 3], harmonics: [1], slack: 3, idea: .fixedChamber,
               note: "This chamber never turns: set the others so its fixed split rejoins the light."),
        // Authored 4 (harmonicDial): harmonics 1 and 3 over two fixed armed chambers; the arm-2 chamber shows both
        // the same phase, the arm-3 chamber in layer 5 does not, and only harmonic 3 keeps the last bead lit. Turns
        // h +1, then three dial turns.
        recipe(lanes: 3, layers: 5,
               chambers: [[1, 1, 2, 2, 0], [0, 2, 0, 3, 1], [0, 4, 0, 2, 1], [0, 5, 3, 3, 0]],
               packets: [packet(1, 1, [1, 3], [[1, 1], [2, 1], [5, 1]])], traps: [[1, 0], [2, 2], [4, 0]],
               phases: [2, 0, 0, 3], harmonics: [3], slack: 3, idea: .harmonicDial,
               note: "Change the light's harmonic: every chamber with an arm shows it a new phase."),
        // Authored 5 (arm): the adjustable chamber in layer 5 has arm 3, so its seen phase is 3h + dial; the harmonic
        // (1, 2 or 4) and both dials must agree. Turns h +1, then two +1 turns on each adjustable chamber.
        recipe(lanes: 3, layers: 5, chambers: [[1, 2, 1, 0, 0], [1, 3, 0, 2, 1], [1, 5, 3, 0, 1]],
               packets: [packet(1, 1, [1, 2, 4], [[3, 2], [5, 2]])], traps: [[2, 1], [5, 1]],
               phases: [0, 0, 2], harmonics: [2], slack: 3, idea: .arm,
               note: "A longer arm multiplies the harmonic: read each chamber as harmonic times arm."),
        // Authored 6 (twoPackets): packets from lanes 0 and 4 on five lanes; no chamber joins their paths. Six turns.
        recipe(lanes: 5, layers: 6,
               chambers: [[0, 1, 0, 3, 1], [1, 2, 1, 0, 0], [1, 3, 0, 1, 1], [0, 4, 1, 2, 0], [3, 5, 0, 0, 1],
                          [0, 6, 3, 3, 1]],
               packets: [packet(0, 1, [1], [[4, 0], [5, 0], [6, 1]]), packet(4, 4, [4], [[4, 4], [6, 3]])],
               traps: [[4, 3], [5, 1], [5, 4]],
               phases: [1, 0, 3, 2, 2, 3], harmonics: [1, 4], slack: 2, idea: .twoPackets,
               note: "Two packets, two paths: light each one's beads and leave every trap dark."),
        // Authored 7 (sharedChamber): packets from lanes 2 and 1 meet in shared chambers; packet 0's harmonic dial
        // (1, 3 or 4) must suit both. Seven turns.
        recipe(lanes: 4, layers: 5,
               chambers: [[2, 1, 0, 0, 1], [0, 2, 2, 3, 1], [2, 2, 2, 2, 0], [0, 3, 3, 2, 0], [1, 4, 3, 0, 0],
                          [1, 5, 0, 3, 1]],
               packets: [packet(2, 3, [1, 3, 4], [[2, 2], [4, 2]]), packet(1, 1, [1], [[3, 1], [5, 1]])],
               traps: [[1, 2], [3, 0], [4, 0], [5, 0]],
               phases: [2, 1, 2, 2, 0, 1], harmonics: [4, 1], slack: 2, idea: .sharedChamber,
               note: "One chamber carries both packets: a phase that suits one must suit the other."),
        // Authored 8 (wideCrystal): six lanes, two packets, a harmonic dial of 1, 2 and 4. Eight turns, two of them
        // back.
        recipe(lanes: 6, layers: 6,
               chambers: [[1, 1, 2, 3, 1], [4, 1, 1, 0, 0], [1, 3, 3, 1, 1], [0, 4, 3, 1, 1], [0, 5, 2, 1, 0],
                          [1, 6, 2, 0, 1]],
               packets: [packet(4, 4, [1, 2, 4], [[1, 5], [6, 5]]), packet(1, 3, [3], [[1, 1], [3, 1], [4, 1]])],
               traps: [[1, 4], [2, 4], [4, 3], [5, 4], [6, 2], [6, 3]],
               phases: [2, 0, 3, 3, 1, 2], harmonics: [2, 3], slack: 2, idea: .wideCrystal,
               note: "Six lanes wide: follow each packet down the crystal before turning a dial."),
        // Authored 9 (practice, wideCrystal): three packets on five lanes, five adjustable chambers and four fixed
        // ones; the start lies ten turns from the target.
        recipe(lanes: 5, layers: 6,
               chambers: [[0, 1, 3, 2, 1], [2, 1, 1, 1, 0], [1, 2, 0, 2, 0], [3, 2, 0, 0, 1], [1, 3, 1, 0, 0],
                          [2, 4, 0, 2, 1], [0, 5, 0, 0, 1], [0, 6, 3, 0, 0], [3, 6, 0, 3, 1]],
               packets: [packet(0, 2, [2, 4], [[2, 0], [5, 1], [6, 1]]), packet(4, 4, [4], [[5, 3], [6, 3]]),
                         packet(3, 1, [1], [[1, 2], [2, 1]])],
               traps: [[1, 1], [1, 3], [2, 2], [4, 4], [5, 4]],
               phases: [0, 1, 2, 2, 0, 0, 2, 0, 0], harmonics: [4, 4, 1], slack: 2, idea: .practice,
               note: "Three packets and a far start: plan every dial before the first turn."),
    ]

    /// An authored recipe; `chambers` rows are `[lane, layer, arm, phase, adjustable]` (adjustable 1, fixed 0) and
    /// `traps` rows `[layer, lane]`; `phases` and `harmonics` are the target.
    private static func recipe(lanes: Int, layers: Int, chambers: [[Int]], packets: [PrismPacket], traps: [[Int]],
                               phases: [Int], harmonics: [Int], slack: Int, idea: PrismIdea,
                               note: String) -> PrismRecipe {
        var chamberList: [PrismChamber] = []
        for row in chambers {
            precondition(row.count == 5, "an authored chamber row is [lane, layer, arm, phase, adjustable]")
            chamberList.append(PrismChamber(lane: row[0], layer: row[1], arm: row[2], phase: row[3],
                                            adjustable: row[4] == 1))
        }
        return PrismRecipe(lanes: lanes, layers: layers, chambers: chamberList, packets: packets,
                           traps: facets(traps), target: PrismSetting(phases: phases, harmonics: harmonics),
                           slack: slack, idea: idea, note: note)
    }

    /// An authored packet from lane `source` at start `harmonic` over `allowed` with beads `[layer, lane]`.
    private static func packet(_ source: Int, _ harmonic: Int, _ allowed: [Int], _ beads: [[Int]]) -> PrismPacket {
        PrismPacket(source: source, harmonic: harmonic, allowed: allowed, beads: facets(beads))
    }

    /// The facets of `[layer, lane]` rows.
    private static func facets(_ rows: [[Int]]) -> [PrismFacet] {
        var list: [PrismFacet] = []
        for row in rows {
            precondition(row.count == 2, "an authored facet row is [layer, lane]")
            list.append(PrismFacet(layer: row[0], lane: row[1]))
        }
        return list
    }
}

// MARK: - Catalog

/// One catalog level: its place, the checked level, its fewest-turn witness, contrast, teaching tag and variety.
///
/// Invariants of a compiled entry: `moveCount == moves.count`, `solutionCount == 1`, the witness verifies on `level`
/// and `moveCount ≤ level.budget`. Cost: O(1) to create. Deterministic.
public struct PrismCurriculumEntry: Sendable, Equatable {
    /// The catalog index, 0 … 99 (the id is "pp-" and index + 1 in three digits).
    public let index: Int
    /// The band, 0 … 4.
    public let band: Int
    /// The checked level.
    public let level: PhasePrismLevel
    /// The one solving setting (every chamber's phase and every packet's harmonic).
    public let target: PrismSetting
    /// The turns from the start to the target in the solver's order.
    public let moves: [PrismMove]
    /// The least turn count, `moves.count`.
    public let moveCount: Int
    /// The number of variables whose target value differs from the start.
    public let changedVariables: Int
    /// The number of solving settings in the whole space (1 for every catalog level).
    public let solutionCount: Int
    /// The puzzle move from the target after which the crystal does not solve, and the judgement it earns.
    public let contrast: PrismContrast?
    /// The idea an authored level teaches; nil for generated levels.
    public let idea: PrismIdea?
    /// The teaching note of an authored level; nil for generated levels.
    public let note: String?
    /// The palette id from `LevelVarietyPlanner`.
    public let palette: String
    /// The variety values by name from `LevelVarietyPlanner`.
    public let variety: [String: Double]

    /// The entry of the given values, unchecked. Cost: O(1).
    public init(index: Int, band: Int, level: PhasePrismLevel, target: PrismSetting, moves: [PrismMove],
                moveCount: Int, changedVariables: Int, solutionCount: Int, contrast: PrismContrast?,
                idea: PrismIdea?, note: String?, palette: String, variety: [String: Double]) {
        self.index = index
        self.band = band
        self.level = level
        self.target = target
        self.moves = moves
        self.moveCount = moveCount
        self.changedVariables = changedVariables
        self.solutionCount = solutionCount
        self.contrast = contrast
        self.idea = idea
        self.note = note
        self.palette = palette
        self.variety = variety
    }
}

/// The compiled catalog: id, seed, entries in catalog order and the rejection totals of the compilation.
public struct PrismCurriculum: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resource name in the module bundle: "PhasePrismCurriculum" with extension "json".
    public static let resourceName: String = "PhasePrismCurriculum"

    /// The catalog id (the manifest's id).
    public let id: String
    /// The manifest's seed.
    public let seed: UInt64
    /// The entries in catalog order.
    public let entries: [PrismCurriculumEntry]
    /// The rejected generated candidates by reason, summed over the compilation.
    public let rejections: [String: Int]

    /// The catalog of the given values, unchecked. Cost: O(1).
    public init(id: String, seed: UInt64, entries: [PrismCurriculumEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }

    /// `CurriculumText.catalogDigest` of the id and, per entry in order, "<level fingerprint> <moveCount> <phases>
    /// <harmonics>" (spec clarification 4; see the file header): 64 lowercase hex characters.
    ///
    /// Deterministic on every platform. Cost: O(entries · level size).
    public var digest: String {
        CurriculumText.catalogDigest(id: id, entries: entries, line: Self.digestLine)
    }

    /// The digest line of `entry` (without its LF).
    static func digestLine(_ entry: PrismCurriculumEntry) -> String {
        entry.level.fingerprint + " " + String(entry.moveCount) + " " + CurriculumText.joined(entry.target.phases)
            + " " + CurriculumText.joined(entry.target.harmonics)
    }

    /// The stored form: a `CurriculumDocument` of schema 1 encoded by `CanonicalJSON.encoder` (sorted keys, no
    /// whitespace), then one LF (see the file header).
    ///
    /// Deterministic and identical on every platform. Cost: O(size).
    public func encoded() -> Data {
        var stored: [StoredEntry] = []
        stored.reserveCapacity(entries.count)
        for entry in entries { stored.append(StoredEntry(entry)) }
        let document: CurriculumDocument<StoredEntry> = CurriculumDocument<StoredEntry>(
            schema: Self.schema, id: id, seed: seed, entries: stored, rejections: rejections, digest: digest)
        return document.encoded(using: CanonicalJSON.encoder)
    }

    /// Decodes and checks a stored catalog. Order: the shared document (unreadable → `resource`; schema →
    /// `schema(n)`; malformed fields or seed → `resource`); malformed entries or levels → `resource`; digest →
    /// `digest` (see the file header).
    ///
    /// Cost: O(size) plus one level decode per entry. Deterministic.
    /// - Throws: ``PrismCurriculumError/resource``, ``PrismCurriculumError/schema(_:)`` or
    ///   ``PrismCurriculumError/digest``.
    public static func decode(_ data: Data) throws(PrismCurriculumError) -> PrismCurriculum {
        let document: CurriculumDocument<StoredEntry>
        switch CurriculumDocument<StoredEntry>.decoded(data, schema: schema) {
        case .success(let value): document = value
        case .failure(.resource): throw .resource
        case .failure(.schema(let found)): throw .schema(found)
        }
        var entries: [PrismCurriculumEntry] = []
        entries.reserveCapacity(document.entries.count)
        for stored in document.entries { entries.append(try stored.entry()) }
        let catalog: PrismCurriculum = PrismCurriculum(id: document.id, seed: document.seedValue, entries: entries,
                                                       rejections: document.rejections)
        guard catalog.digest == document.digest else { throw .digest }
        return catalog
    }

    /// Loads and checks the bundled catalog `PhasePrismCurriculum.json` of the module.
    ///
    /// Cost: one file read (`CurriculumText.resourceData`) and ``decode(_:)``. Deterministic for a given resource.
    /// - Throws: ``PrismCurriculumError/resource`` when the resource is missing or unreadable, else `decode`'s error.
    public static func load() throws(PrismCurriculumError) -> PrismCurriculum {
        try decode(try resourceBytes())
    }

    /// The raw bytes of the bundled resource (internal: the tests compare them with a canonical re-encoding).
    static func resourceBytes() throws(PrismCurriculumError) -> Data {
        guard let data = CurriculumText.resourceData(bundle: .module, name: resourceName) else { throw .resource }
        return data
    }

    // MARK: Stored text

    /// The stored variable text: "chamber.<i>" or "harmonic.<p>" (the play's control names).
    static func variableText(_ variable: PrismVariable) -> String {
        switch variable {
        case .chamber(let chamber): return "chamber.\(chamber)"
        case .harmonic(let packet): return "harmonic.\(packet)"
        }
    }

    /// The variable of a stored text "chamber.<i>" or "harmonic.<p>" with a canonical decimal index, or nil.
    static func variable(text: String) -> PrismVariable? {
        let parts: [Substring] = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, let index = CurriculumText.canonicalInteger(parts[1]) else { return nil }
        switch parts[0] {
        case "chamber": return .chamber(index)
        case "harmonic": return .harmonic(packet: index)
        default: return nil
        }
    }

    /// The move of a stored row's parts, or nil unless the variable text parses and the direction is ±1.
    static func move(variable text: String, direction: Int) -> PrismMove? {
        guard let variable = variable(text: text), direction == 1 || direction == -1 else { return nil }
        return PrismMove(variable: variable, direction: direction)
    }

    /// The contrast judgement of a stored `canonicalText`: "beadDim:<packet>,<layer>,<lane>,<n>/<d>" or
    /// "trapLit:<trap>,<packet>,<n>/<d>" with canonical decimals; nil for any other text (a contrast is never
    /// `solved` or `impossible`).
    static func judgement(text: String) -> PrismJudgement? {
        let halves: [Substring] = text.split(separator: ":", omittingEmptySubsequences: false)
        guard halves.count == 2 else { return nil }
        let fields: [Substring] = halves[1].split(separator: ",", omittingEmptySubsequences: false)
        guard let ratio = fields.last else { return nil }
        let fraction: [Substring] = ratio.split(separator: "/", omittingEmptySubsequences: false)
        guard fraction.count == 2, let numerator = CurriculumText.canonicalInteger(fraction[0]),
              let denominator = CurriculumText.canonicalInteger(fraction[1]) else { return nil }
        var values: [Int] = []
        for field in fields.dropLast() {
            guard let value = CurriculumText.canonicalInteger(field) else { return nil }
            values.append(value)
        }
        switch halves[0] {
        case "beadDim" where values.count == 3:
            return .beadDim(packet: values[0], layer: values[1], lane: values[2], numerator: numerator,
                            denominator: denominator)
        case "trapLit" where values.count == 2:
            return .trapLit(trap: values[0], packet: values[1], numerator: numerator, denominator: denominator)
        default:
            return nil
        }
    }

    // MARK: Stored form

    /// A stored move row `[variable, direction]` (an array of a string and an integer).
    struct StoredMove: Codable, Sendable, Equatable {
        let variable: String
        let direction: Int

        init(_ move: PrismMove) {
            variable = PrismCurriculum.variableText(move.variable)
            direction = move.direction
        }

        init(from decoder: any Decoder) throws {
            var row: any UnkeyedDecodingContainer = try decoder.unkeyedContainer()
            variable = try row.decode(String.self)
            direction = try row.decode(Int.self)
            guard row.isAtEnd else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "a move row has 2 parts"))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var row: any UnkeyedEncodingContainer = encoder.unkeyedContainer()
            try row.encode(variable)
            try row.encode(direction)
        }

        /// The checked move, or nil (see ``PrismCurriculum/move(variable:direction:)``).
        var value: PrismMove? {
            PrismCurriculum.move(variable: variable, direction: direction)
        }
    }

    /// The stored contrast: the move row and the judgement's `canonicalText`.
    private struct StoredContrast: Codable, Sendable {
        let move: StoredMove
        let reason: String
    }

    /// The stored entry; `level` is the level's own canonical JSON object.
    private struct StoredEntry: Codable, Sendable {
        let index: Int
        let band: Int
        let level: StoredJSONValue
        let target: PrismSetting
        let moves: [StoredMove]
        let moveCount: Int
        let changedVariables: Int
        let solutionCount: Int
        let contrast: StoredContrast?
        let idea: String?
        let note: String?
        let palette: String
        let variety: [String: Double]

        init(_ entry: PrismCurriculumEntry) {
            index = entry.index
            band = entry.band
            level = StoredJSONValue(trustedJSON: entry.level.canonicalData())
            target = entry.target
            var rows: [StoredMove] = []
            rows.reserveCapacity(entry.moves.count)
            for move in entry.moves { rows.append(StoredMove(move)) }
            moves = rows
            moveCount = entry.moveCount
            changedVariables = entry.changedVariables
            solutionCount = entry.solutionCount
            if let contrast = entry.contrast {
                self.contrast = StoredContrast(move: StoredMove(contrast.move), reason: contrast.reason.canonicalText)
            } else {
                self.contrast = nil
            }
            idea = entry.idea?.rawValue
            note = entry.note
            palette = entry.palette
            variety = entry.variety
        }

        /// The entry, re-checking the level through its own decoder (its canonical bytes).
        func entry() throws(PrismCurriculumError) -> PrismCurriculumEntry {
            let levelData: Data
            do { levelData = try CanonicalJSON.data(level) } catch { throw .resource }
            let decoded: PhasePrismLevel
            do { decoded = try PhasePrismLevel.decode(levelData) } catch { throw .resource }
            var list: [PrismMove] = []
            list.reserveCapacity(moves.count)
            for row in moves {
                guard let move = row.value else { throw .resource }
                list.append(move)
            }
            guard moveCount == list.count else { throw .resource }
            var breaking: PrismContrast? = nil
            if let contrast {
                guard let move = contrast.move.value,
                      let reason = PrismCurriculum.judgement(text: contrast.reason) else { throw .resource }
                breaking = PrismContrast(move: move, reason: reason)
            }
            var tag: PrismIdea? = nil
            if let idea {
                guard let known = PrismIdea(rawValue: idea) else { throw .resource }
                tag = known
            }
            return PrismCurriculumEntry(
                index: index, band: band, level: decoded, target: target, moves: list, moveCount: moveCount,
                changedVariables: changedVariables, solutionCount: solutionCount, contrast: breaking, idea: tag,
                note: note, palette: palette, variety: variety)
        }
    }
}
