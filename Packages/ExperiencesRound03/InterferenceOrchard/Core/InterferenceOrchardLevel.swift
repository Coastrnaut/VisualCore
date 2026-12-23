// InterferenceOrchardLevel — feature R03-G15-01 T-R03G1501-009 (FR-R03G1501-001 … 003; SC-R03G1501-001, 002; spec
// decisions 7, 8; data-model.md; contract
// specs/r03-g15-01-domain-rules-normalized-action-cont/contracts/interference-orchard-core.md). An immutable, checked
// Interference Orchard level: a grid of W × H cells holding 1 … 4 emitters (cell, start power and start phase each),
// the pinned emitters, 1 … 12 growth or dormant spots, the wave number, the light threshold, the scorch cap, the move
// budget and the `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); width and height 1 … 8;
// 1 … 4 emitters, the cell, power and phase lists of equal length, every cell a pair [x, y] with 0 ≤ x < width and
// 0 ≤ y < height, emitter cells distinct; power 0 … 3 (0 is off); phase 0 … 11 (twelfths of a turn); pinned sorted,
// distinct emitter indices with 1 … 3 emitters not pinned; 1 … 12 spots, the cell and growth lists of equal length,
// every cell a pair inside the grid, at least one growth spot, spot cells distinct from each other and from every
// emitter cell; wave number 1 … 6; 1 ≤ lightThreshold ≤ scorchCap ≤ 192; budget 1 … 60; the start setting does not
// solve.
//
// Validation order (data-model.md): version, id, grid, emitters, power, phase, pinned, spots, waveNumber, thresholds,
// budget, startSolved. The first bad value throws an ``InterferenceOrchardError`` whose `reasonCode` is "r3-g15." + its
// code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `emitterCells`, `growth`, `height`, `id`, `lightThreshold`, `phases`, `pinned`,
// `powers`, `scorchCap`, `spotCells`, `version`, `waveNumber`, `width`; cells are nested integer arrays ([[5,0],…]) and
// `growth` a list of booleans. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order:
// unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or mistyped field →
// "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical encoding of the decoded
// level (an unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on
// Surface Sonata (R03-G14-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct InterferenceOrchardError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 12 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The width or the height lies outside 1 … 8.
        case grid
        /// No emitter, more than 4 emitters, cell, power and phase lists of unequal length, an emitter cell that is
        /// not a pair inside the grid, or two emitters on one cell.
        case emitters
        /// A start power lies outside 0 … 3.
        case power
        /// A start phase lies outside 0 … 11.
        case phase
        /// The pinned list is unsorted, repeats or names no emitter, or leaves no or more than 3 emitters turnable.
        case pinned
        /// No spot, more than 12 spots, cell and growth lists of unequal length, a spot cell that is not a pair inside
        /// the grid, no growth spot, two spots on one cell or a spot on an emitter's cell.
        case spots
        /// The wave number lies outside 1 … 6.
        case waveNumber
        /// Not 1 ≤ lightThreshold ≤ scorchCap ≤ 192.
        case thresholds
        /// The budget lies outside 1 … 60.
        case budget
        /// The start setting already solves the level.
        case startSolved
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "budget 61" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g15." + the code's raw value (for example "r3-g15.spots"). Cost: O(1).
    public var reasonCode: String { "r3-g15." + code.rawValue }
}

/// A setting of the orchard: the power and the phase of every emitter, in the level's emitter order (pinned emitters
/// keep the level's values).
///
/// Range (for settings of a level): one power 0 … 3 and one phase 0 … 11 per emitter. The field never traps on other
/// values. Encodes as {"phases": […], "powers": […]}. Cost: O(emitters). Deterministic.
public struct OrchardSetting: Sendable, Hashable, Codable {
    /// One power per emitter, in emitter order (0 is off).
    public var powers: [Int]
    /// One phase (twelfths of a turn) per emitter, in emitter order.
    public var phases: [Int]

    /// The setting of `powers` and `phases`, unchecked. Cost: O(emitters).
    public init(powers: [Int], phases: [Int]) {
        self.powers = powers
        self.phases = phases
    }

    /// The canonical text line for digests: "a<k>=<power>,p<k>=<phase>" for every emitter k in order, joined by ";"
    /// (for example "a0=1,p0=3;a1=3,p1=4;a2=2,p2=8"). Entries past the shorter list are left out.
    /// Cost: O(emitters). Deterministic.
    public var line: String {
        var parts: [String] = []
        for emitter in 0..<min(powers.count, phases.count) {
            let power: String = "a\(emitter)=\(powers[emitter])"
            parts.append(power + ",p\(emitter)=\(phases[emitter])")
        }
        return parts.joined(separator: ";")
    }
}

/// A checked Interference Orchard level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Cells are stored pairs [x, y] (x the column, y the row) and read as `GridPoint(x:y:z: 0)`. `Codable`: encoding
/// writes the stored form of the file header; decoding re-checks every rule and throws an
/// ``InterferenceOrchardError``. ``decode(_:)`` additionally accepts only canonical bytes.
public struct InterferenceOrchardLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The longest side of the grid: 8 cells.
    public static let maxSide: Int = 8
    /// The most emitters a level may have: 4.
    public static let maxEmitters: Int = 4
    /// The most turnable (unpinned) emitters a level may have: 3 (48³ = 110,592 settings, decision 8).
    public static let maxTurnable: Int = 3
    /// The most spots a level may have: 12.
    public static let maxSpots: Int = 12
    /// The largest wave number: 6.
    public static let maxWaveNumber: Int = 6
    /// The largest scorch cap: 192 (4 emitters · power 3 · table scale 16).
    public static let maxIntensityBound: Int = 192
    /// The largest move budget: 60.
    public static let maxBudget: Int = 60
    /// The number of phase steps of an emitter's phase dial: 12 (twelfths of a turn; the dial wraps).
    public static let phaseSteps: Int = 12
    /// The number of stops of an emitter's power dial: 4 (powers 0 … 3; the dial stops at both ends).
    public static let powerStops: Int = 4
    /// The number of steps of the cosine table: 24 (a phase step is 2 table steps).
    public static let tableSteps: Int = 24
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The power range: 0 … 3.
    public static let powerRange: ClosedRange<Int> = 0...3
    /// The phase range: 0 … 11.
    public static let phaseRange: ClosedRange<Int> = 0...11

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The number of columns, 1 … 8.
    public let width: Int
    /// The number of rows, 1 … 8.
    public let height: Int
    /// The cell [x, y] of every emitter, in emitter order; distinct, inside the grid.
    public let emitterCells: [[Int]]
    /// The start power of every emitter, 0 … 3, in emitter order.
    public let powers: [Int]
    /// The start phase of every emitter, 0 … 11, in emitter order.
    public let phases: [Int]
    /// The pinned emitters, sorted and distinct; they never turn.
    public let pinned: [Int]
    /// The cell [x, y] of every spot, in spot order; distinct, inside the grid, on no emitter's cell.
    public let spotCells: [[Int]]
    /// Whether each spot is a growth spot (must light) rather than a dormant spot (must stay dark), in spot order.
    public let growth: [Bool]
    /// The wave number k, 1 … 6: a wave's phase at a spot is delayed by k table steps per cell of travel.
    public let waveNumber: Int
    /// The light threshold T: a spot at T or above is lit (unless scorched); below T it is dark.
    public let lightThreshold: Int
    /// The scorch cap S, lightThreshold … 192: a spot above S is scorched.
    public let scorchCap: Int
    /// The move budget, 1 … 60: one move per dial step.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(emitters² + spots · (spots + emitters)) for the checks plus one judgement of the start (at most 12
    /// spots of 4 terms). Deterministic.
    /// - Throws: the first ``InterferenceOrchardError`` in that order.
    public init(version: Int = 1, id: String, width: Int, height: Int, emitterCells: [[Int]], powers: [Int],
                phases: [Int], pinned: [Int], spotCells: [[Int]], growth: [Bool], waveNumber: Int,
                lightThreshold: Int, scorchCap: Int, budget: Int,
                certifiedImpossible: Bool = false) throws(InterferenceOrchardError) {
        try Self.check(version: version, id: id, width: width, height: height, emitterCells: emitterCells,
                       powers: powers, phases: phases, pinned: pinned, spotCells: spotCells, growth: growth,
                       waveNumber: waveNumber, lightThreshold: lightThreshold, scorchCap: scorchCap, budget: budget)
        self.version = version
        self.id = id
        self.width = width
        self.height = height
        self.emitterCells = emitterCells
        self.powers = powers
        self.phases = phases
        self.pinned = pinned
        self.spotCells = spotCells
        self.growth = growth
        self.waveNumber = waveNumber
        self.lightThreshold = lightThreshold
        self.scorchCap = scorchCap
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        guard InterferenceOrchardField.physicalJudge(self, startSetting) != .solved else {
            throw InterferenceOrchardError(.startSolved, detail: "start \(startSetting.line) solves")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, width, height, emitterCells, powers, phases, pinned, spotCells, growth, waveNumber,
             lightThreshold, scorchCap, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``InterferenceOrchardError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw InterferenceOrchardError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      width: try container.decode(Int.self, forKey: .width),
                      height: try container.decode(Int.self, forKey: .height),
                      emitterCells: try container.decode([[Int]].self, forKey: .emitterCells),
                      powers: try container.decode([Int].self, forKey: .powers),
                      phases: try container.decode([Int].self, forKey: .phases),
                      pinned: try container.decode([Int].self, forKey: .pinned),
                      spotCells: try container.decode([[Int]].self, forKey: .spotCells),
                      growth: try container.decode([Bool].self, forKey: .growth),
                      waveNumber: try container.decode(Int.self, forKey: .waveNumber),
                      lightThreshold: try container.decode(Int.self, forKey: .lightThreshold),
                      scorchCap: try container.decode(Int.self, forKey: .scorchCap),
                      budget: try container.decode(Int.self, forKey: .budget),
                      certifiedImpossible: try container.decode(Bool.self, forKey: .certifiedImpossible))
    }

    /// The canonical stored form: `CanonicalJSON.data` (`.sortedKeys`, no whitespace, then one LF).
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        do {
            return try CanonicalJSON.data(self)
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, version, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: an ``InterferenceOrchardError`` with reason code "r3-g15.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g15.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(InterferenceOrchardError) -> InterferenceOrchardLevel {
        let level: InterferenceOrchardLevel
        do {
            level = try JSONDecoder().decode(InterferenceOrchardLevel.self, from: data)
        } catch {
            if let refusal = error as? InterferenceOrchardError { throw refusal }
            throw InterferenceOrchardError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw InterferenceOrchardError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The turnable emitters: the emitters that are not pinned, ascending; 1 … 3 for a checked level. These are the
    /// search variables and the emitters whose dials a player turns. Cost: O(emitters · pinned). Deterministic.
    public var turnableEmitters: [Int] {
        var result: [Int] = []
        for emitter in 0..<powers.count where !pinned.contains(emitter) { result.append(emitter) }
        return result
    }

    /// The start setting: ``powers`` and ``phases`` as given. Cost: O(emitters).
    public var startSetting: OrchardSetting {
        OrchardSetting(powers: powers, phases: phases)
    }

    /// The number of settings of the turnable emitters: 48^(turnable emitters), 48 … 110,592 for a checked level.
    /// Every one is reachable by dial steps. Cost: O(emitters · pinned). Deterministic.
    public var settingCount: Int {
        var count: Int = 1
        for _ in turnableEmitters { count *= InterferenceOrchardField.domainSize }
        return count
    }

    /// The cell of emitter `emitter` as `GridPoint(x:y:z: 0)`; the origin for an index outside the emitters.
    /// Cost: O(1). Deterministic; never traps.
    public func emitterPoint(_ emitter: Int) -> GridPoint {
        guard emitter >= 0, emitter < emitterCells.count else { return GridPoint(x: 0, y: 0, z: 0) }
        return Self.point(emitterCells[emitter])
    }

    /// The cell of spot `spot` as `GridPoint(x:y:z: 0)`; the origin for an index outside the spots.
    /// Cost: O(1). Deterministic; never traps.
    public func spotPoint(_ spot: Int) -> GridPoint {
        guard spot >= 0, spot < spotCells.count else { return GridPoint(x: 0, y: 0, z: 0) }
        return Self.point(spotCells[spot])
    }

    /// The point of a stored pair (the origin for a list that is not a pair, which no checked level holds).
    private static func point(_ pair: [Int]) -> GridPoint {
        guard pair.count == 2 else { return GridPoint(x: 0, y: 0, z: 0) }
        return GridPoint(x: pair[0], y: pair[1], z: 0)
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, width: Int, height: Int, emitterCells: [[Int]],
                              powers: [Int], phases: [Int], pinned: [Int], spotCells: [[Int]], growth: [Bool],
                              waveNumber: Int, lightThreshold: Int, scorchCap: Int,
                              budget: Int) throws(InterferenceOrchardError) {
        guard version == schemaVersion else { throw InterferenceOrchardError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw InterferenceOrchardError(.id, detail: "id \(id)")
        }
        guard width >= 1, width <= maxSide, height >= 1, height <= maxSide else {
            throw InterferenceOrchardError(.grid, detail: "grid \(width)x\(height)")
        }
        try checkEmitters(emitterCells, powers: powers, phases: phases, width: width, height: height)
        try checkRange(powers, powerRange, code: .power, kind: "power")
        try checkRange(phases, phaseRange, code: .phase, kind: "phase")
        try checkPinned(pinned, count: emitterCells.count)
        try checkSpots(spotCells, growth: growth, emitterCells: emitterCells, width: width, height: height)
        guard waveNumber >= 1, waveNumber <= maxWaveNumber else {
            throw InterferenceOrchardError(.waveNumber, detail: "wave number \(waveNumber)")
        }
        guard lightThreshold >= 1, lightThreshold <= scorchCap, scorchCap <= maxIntensityBound else {
            throw InterferenceOrchardError(.thresholds, detail: "thresholds \(lightThreshold)/\(scorchCap)")
        }
        guard budget >= 1, budget <= maxBudget else {
            throw InterferenceOrchardError(.budget, detail: "budget \(budget)")
        }
    }

    /// Refuses ("emitters") an emitter list that is empty, longer than 4, of unequal lengths, holds a cell that is not
    /// a pair inside the grid, or puts two emitters on one cell.
    private static func checkEmitters(_ cells: [[Int]], powers: [Int], phases: [Int], width: Int,
                                      height: Int) throws(InterferenceOrchardError) {
        let count: Int = cells.count
        guard count >= 1, count <= maxEmitters else {
            throw InterferenceOrchardError(.emitters, detail: "emitters \(count)")
        }
        guard powers.count == count, phases.count == count else {
            let lengths: String = "\(count)/\(powers.count)/\(phases.count)"
            throw InterferenceOrchardError(.emitters, detail: "emitter lists " + lengths)
        }
        for index in 0..<count {
            guard isInside(cells[index], width: width, height: height) else {
                throw InterferenceOrchardError(.emitters, detail: "emitter \(index) cell outside the grid")
            }
            for other in 0..<index where cells[other] == cells[index] {
                throw InterferenceOrchardError(.emitters, detail: "emitters \(other) and \(index) share a cell")
            }
        }
    }

    /// Refuses ("pinned") a pinned list that is unsorted, repeated or names no emitter, or that leaves no or more than
    /// 3 emitters turnable.
    private static func checkPinned(_ pinned: [Int], count: Int) throws(InterferenceOrchardError) {
        guard isStrictlyIncreasing(pinned) else { throw InterferenceOrchardError(.pinned, detail: "pinned order") }
        for emitter in pinned where emitter < 0 || emitter >= count {
            throw InterferenceOrchardError(.pinned, detail: "pinned \(emitter) is not an emitter")
        }
        let turnable: Int = count - pinned.count
        guard turnable >= 1, turnable <= maxTurnable else {
            throw InterferenceOrchardError(.pinned, detail: "turnable emitters \(turnable)")
        }
    }

    /// Refuses ("spots") a spot list that is empty, longer than 12, of unequal lengths, holds a cell that is not a pair
    /// inside the grid, has no growth spot, puts two spots on one cell or a spot on an emitter's cell.
    private static func checkSpots(_ cells: [[Int]], growth: [Bool], emitterCells: [[Int]], width: Int,
                                   height: Int) throws(InterferenceOrchardError) {
        let count: Int = cells.count
        guard count >= 1, count <= maxSpots else { throw InterferenceOrchardError(.spots, detail: "spots \(count)") }
        guard growth.count == count else {
            throw InterferenceOrchardError(.spots, detail: "spot lists \(count)/\(growth.count)")
        }
        for index in 0..<count where !isInside(cells[index], width: width, height: height) {
            throw InterferenceOrchardError(.spots, detail: "spot \(index) cell outside the grid")
        }
        guard growth.contains(true) else { throw InterferenceOrchardError(.spots, detail: "no growth spot") }
        for index in 0..<count {
            for other in 0..<index where cells[other] == cells[index] {
                throw InterferenceOrchardError(.spots, detail: "spots \(other) and \(index) share a cell")
            }
            for emitter in 0..<emitterCells.count where emitterCells[emitter] == cells[index] {
                throw InterferenceOrchardError(.spots, detail: "spot \(index) on emitter \(emitter)")
            }
        }
    }

    /// Whether `cell` is a pair [x, y] with 0 ≤ x < width and 0 ≤ y < height.
    private static func isInside(_ cell: [Int], width: Int, height: Int) -> Bool {
        guard cell.count == 2 else { return false }
        return cell[0] >= 0 && cell[0] < width && cell[1] >= 0 && cell[1] < height
    }

    /// Refuses (`code`) a value list holding a value outside `range`.
    private static func checkRange(_ values: [Int], _ range: ClosedRange<Int>, code: InterferenceOrchardError.Code,
                                   kind: String) throws(InterferenceOrchardError) {
        for index in 0..<values.count where !range.contains(values[index]) {
            throw InterferenceOrchardError(code, detail: "\(kind) \(index) is \(values[index])")
        }
    }

    /// Whether `values` is strictly increasing (so sorted and distinct); true for zero or one value.
    private static func isStrictlyIncreasing(_ values: [Int]) -> Bool {
        for position in 1..<max(values.count, 1) where values[position] <= values[position - 1] { return false }
        return true
    }
}
