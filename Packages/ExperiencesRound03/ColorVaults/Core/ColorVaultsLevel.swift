// ColorVaultsLevel — feature R03-G16-01 T-R03G1601-009 (FR-R03G1601-001 … 003; SC-R03G1601-001, 002; data-model.md;
// contract specs/r03-g16-01-domain-rules-normalized-action-cont/contracts/color-vaults-core.md). An immutable, checked
// Color Vaults level: 2 … 12 nested chambers given by their parents (chamber 0 is the outer vault), the source hue,
// each gate's shift and subtractive filter (an arc start and width on the hue ring), the pinned gates, each chamber's
// target (none, a hue or dark), the move budget and the `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); 2 … 12 chambers, the parent,
// shift, filter-start, filter-width and target lists of one length; parent 0 is −1 and parent k (k ≥ 1) lies in
// 0 … k − 1, every chamber at depth 3 or less and no chamber holding more than 3 chambers; source 0 … 11; shifts
// 0 … 11 with shift 0 equal to 0; filter starts 0 … 11 and widths 0 … 6, both 0 for chamber 0; pinned sorted, distinct
// chambers 1 … n − 1 leaving 1 … 4 gates turnable; targets −1 (none), 0 … 11 (a hue) or 12 (dark), target 0 is −1 and
// at least one target is not −1; budget 1 … 60; the start setting does not solve.
//
// Validation order (data-model.md): version, id, chambers, nesting, source, shift, filter, pinned, targets, budget,
// startSolved. The first bad value throws a ``ColorVaultsError`` whose `reasonCode` is "r3-g16." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `filterStarts`, `filterWidths`, `id`, `parents`, `pinned`, `shifts`, `source`,
// `targets`, `version`; every list is a flat integer array. The fingerprint is `StableHash.sha256Hex` of exactly those
// bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or
// mistyped field → "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical encoding
// of the decoded level (an unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical").
// Modelled on Interference Orchard (R03-G15-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct ColorVaultsError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 11 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// Fewer than 2 or more than 12 chambers, or chamber lists of unequal length.
        case chambers
        /// Parent 0 is not −1, a parent is not an earlier chamber, a chamber lies deeper than 3 or a chamber holds
        /// more than 3 chambers.
        case nesting
        /// The source hue lies outside 0 … 11.
        case source
        /// A shift lies outside 0 … 11, or chamber 0's shift is not 0.
        case shift
        /// A filter start lies outside 0 … 11, a width outside 0 … 6, or chamber 0 carries a filter.
        case filter
        /// The pinned list is unsorted, repeats or names no gate, or leaves no or more than 4 gates turnable.
        case pinned
        /// A target lies outside −1 … 12, chamber 0 carries a target, or no chamber does.
        case targets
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

    /// The stable reason code "r3-g16." + the code's raw value (for example "r3-g16.nesting"). Cost: O(1).
    public var reasonCode: String { "r3-g16." + code.rawValue }
}

/// What a chamber must show: nothing in particular, a hue (lit with exactly that hue) or darkness.
///
/// Stored as an integer: −1 none, 0 … 11 a hue, 12 dark. Cost: O(1) per member. Deterministic.
public enum VaultTarget: Sendable, Hashable {
    /// No target: the chamber only takes part in the exclusion.
    case none
    /// The chamber must be lit with exactly this hue.
    case hue(HueStep)
    /// The chamber must be dark.
    case dark

    /// The target of a stored value: −1 none, 0 … 11 that hue, 12 dark; nil for any other value. Cost: O(1).
    public init?(stored: Int) {
        if stored == ColorVaultsLevel.noTarget {
            self = .none
        } else if stored == ColorVaultsLevel.darkTarget {
            self = .dark
        } else if let step = HueStep(stored) {
            self = .hue(step)
        } else {
            return nil
        }
    }

    /// The stored value: −1 for none, the hue's raw value 0 … 11, 12 for dark. Cost: O(1).
    public var stored: Int {
        switch self {
        case .none: return ColorVaultsLevel.noTarget
        case let .hue(step): return step.rawValue
        case .dark: return ColorVaultsLevel.darkTarget
        }
    }
}

/// A checked Color Vaults level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Chambers are indexed 0 … n − 1; chamber 0 is the outer vault and gate k is the gate into chamber k (1 ≤ k < n).
/// `Codable`: encoding writes the stored form of the file header; decoding re-checks every rule and throws a
/// ``ColorVaultsError``. ``decode(_:)`` additionally accepts only canonical bytes.
public struct ColorVaultsLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The fewest chambers a level may have: 2 (the outer vault and one gated chamber).
    public static let minChambers: Int = 2
    /// The most chambers a level may have: 12.
    public static let maxChambers: Int = 12
    /// The deepest a chamber may lie: 3 links below the outer vault.
    public static let maxDepth: Int = 3
    /// The most chambers one chamber may hold directly: 3.
    public static let maxChildren: Int = 3
    /// The most turnable (unpinned) gates a level may have: 4 (12⁴ = 20,736 settings).
    public static let maxTurnable: Int = 4
    /// The widest filter arc: 6 hue steps (half the ring).
    public static let maxFilterWidth: Int = 6
    /// The largest move budget: 60.
    public static let maxBudget: Int = 60
    /// The stored target value of a dark target: 12.
    public static let darkTarget: Int = 12
    /// The stored target value of no target: −1.
    public static let noTarget: Int = -1
    /// The most settings the judgement digest walks: 4,096 (at most 3 turnable gates).
    public static let digestLimit: Int = 4_096
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32
    /// The number of hue steps (and gate shifts): 12.
    static let hueSteps: Int = 12

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The parent of every chamber: −1 for chamber 0, an earlier chamber for every other.
    public let parents: [Int]
    /// The source hue 0 … 11 that lights the outer vault.
    public let source: Int
    /// The start shift 0 … 11 of every gate, in chamber order (0 for chamber 0, which has no gate).
    public let shifts: [Int]
    /// The start of every chamber's filter arc, 0 … 11 (0 for chamber 0).
    public let filterStarts: [Int]
    /// The width of every chamber's filter arc, 0 … 6 (0 is clear glass; 0 for chamber 0).
    public let filterWidths: [Int]
    /// The pinned gates, sorted and distinct chambers 1 … n − 1; they never turn.
    public let pinned: [Int]
    /// The target of every chamber: −1 none, 0 … 11 a hue, 12 dark (−1 for chamber 0).
    public let targets: [Int]
    /// The move budget, 1 … 60: one move per gate step.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(chambers · pinned) for the checks plus one judgement of the start (at most 12 chambers and 21 walls).
    /// Deterministic.
    /// - Throws: the first ``ColorVaultsError`` in that order.
    public init(version: Int = 1, id: String, parents: [Int], source: Int, shifts: [Int], filterStarts: [Int],
                filterWidths: [Int], pinned: [Int], targets: [Int], budget: Int,
                certifiedImpossible: Bool = false) throws(ColorVaultsError) {
        try Self.check(version: version, id: id, parents: parents, source: source, shifts: shifts,
                       filterStarts: filterStarts, filterWidths: filterWidths, pinned: pinned, targets: targets,
                       budget: budget)
        self.version = version
        self.id = id
        self.parents = parents
        self.source = source
        self.shifts = shifts
        self.filterStarts = filterStarts
        self.filterWidths = filterWidths
        self.pinned = pinned
        self.targets = targets
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        guard ColorVaultsField.physicalJudge(self, startSetting) != .solved else {
            throw ColorVaultsError(.startSolved, detail: "start \(startSetting.line) solves")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, parents, source, shifts, filterStarts, filterWidths, pinned, targets, budget,
             certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``ColorVaultsError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw ColorVaultsError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      parents: try container.decode([Int].self, forKey: .parents),
                      source: try container.decode(Int.self, forKey: .source),
                      shifts: try container.decode([Int].self, forKey: .shifts),
                      filterStarts: try container.decode([Int].self, forKey: .filterStarts),
                      filterWidths: try container.decode([Int].self, forKey: .filterWidths),
                      pinned: try container.decode([Int].self, forKey: .pinned),
                      targets: try container.decode([Int].self, forKey: .targets),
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
    /// - Throws: a ``ColorVaultsError`` with reason code "r3-g16.encoding" (detail "unreadable" or "noncanonical"),
    ///   "r3-g16.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(ColorVaultsError) -> ColorVaultsLevel {
        let level: ColorVaultsLevel
        do {
            level = try JSONDecoder().decode(ColorVaultsLevel.self, from: data)
        } catch {
            if let refusal = error as? ColorVaultsError { throw refusal }
            throw ColorVaultsError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw ColorVaultsError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The number of chambers, 2 … 12 for a checked level. Cost: O(1).
    public var chamberCount: Int { parents.count }

    /// The nesting as a shared `DriveTree`: chamber 0 the only root, every other chamber following its parent, every
    /// link sign +1 (a gate's shift moves its whole subtree the same way).
    ///
    /// Cost: O(chambers). Deterministic. A checked level always forms a tree.
    public var tree: DriveTree {
        guard let built = Self.makeTree(parents) else { preconditionFailure("a checked level always forms a tree") }
        return built
    }

    /// The turnable gates: chambers 1 … n − 1 that are not pinned, ascending; 1 … 4 for a checked level. These are
    /// the search variables and the gates a player turns. Cost: O(chambers · pinned). Deterministic.
    public var turnableGates: [Int] {
        var result: [Int] = []
        for chamber in 1..<max(parents.count, 1) where !pinned.contains(chamber) { result.append(chamber) }
        return result
    }

    /// The start setting: ``shifts`` as given. Cost: O(chambers).
    public var startSetting: VaultSetting {
        VaultSetting(shifts: shifts)
    }

    /// The number of settings of the turnable gates: 12^(turnable gates), 12 … 20,736 for a checked level. Every one
    /// is reachable by gate steps. Cost: O(chambers · pinned). Deterministic.
    public var settingCount: Int {
        var count: Int = 1
        for _ in turnableGates { count *= ColorVaultsField.domainSize }
        return count
    }

    /// The target of chamber `chamber`; ``VaultTarget/none`` for an index outside the chambers.
    /// Cost: O(1). Deterministic; never traps.
    public func target(of chamber: Int) -> VaultTarget {
        guard chamber >= 0, chamber < targets.count else { return .none }
        return VaultTarget(stored: targets[chamber]) ?? VaultTarget.none
    }

    /// The tree of `parents` (entry 0 a root, every other entry its parent, signs +1), or nil when a parent is not an
    /// earlier chamber or there are more chambers than `DriveTree` allows.
    static func makeTree(_ parents: [Int]) -> DriveTree? {
        var links: [Int?] = []
        for chamber in 0..<parents.count { links.append(chamber == 0 ? nil : parents[chamber]) }
        return DriveTree(parents: links, signs: Array(repeating: 1, count: parents.count))
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, parents: [Int], source: Int, shifts: [Int],
                              filterStarts: [Int], filterWidths: [Int], pinned: [Int], targets: [Int],
                              budget: Int) throws(ColorVaultsError) {
        guard version == schemaVersion else { throw ColorVaultsError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw ColorVaultsError(.id, detail: "id \(id)")
        }
        try checkChambers(parents, shifts: shifts, filterStarts: filterStarts, filterWidths: filterWidths,
                          targets: targets)
        try checkNesting(parents)
        guard source >= 0, source < hueSteps else { throw ColorVaultsError(.source, detail: "source \(source)") }
        for chamber in 0..<shifts.count where shifts[chamber] < 0 || shifts[chamber] >= hueSteps {
            throw ColorVaultsError(.shift, detail: "shift \(chamber) is \(shifts[chamber])")
        }
        guard shifts[0] == 0 else { throw ColorVaultsError(.shift, detail: "shift 0 is \(shifts[0])") }
        try checkFilters(starts: filterStarts, widths: filterWidths)
        try checkPinned(pinned, count: parents.count)
        try checkTargets(targets)
        guard budget >= 1, budget <= maxBudget else { throw ColorVaultsError(.budget, detail: "budget \(budget)") }
    }

    /// Refuses ("chambers") fewer than 2 or more than 12 chambers, or per-chamber lists of unequal length.
    private static func checkChambers(_ parents: [Int], shifts: [Int], filterStarts: [Int], filterWidths: [Int],
                                      targets: [Int]) throws(ColorVaultsError) {
        let count: Int = parents.count
        guard count >= minChambers, count <= maxChambers else {
            throw ColorVaultsError(.chambers, detail: "chambers \(count)")
        }
        let lengths: [Int] = [shifts.count, filterStarts.count, filterWidths.count, targets.count]
        for length in lengths where length != count {
            throw ColorVaultsError(.chambers, detail: "chamber lists \(count)/" + CurriculumText.joined(lengths))
        }
    }

    /// Refuses ("nesting") a parent 0 other than −1, a parent that is not an earlier chamber, a chamber deeper than 3
    /// or a chamber holding more than 3 chambers. Depths come from the shared `DriveTree`.
    private static func checkNesting(_ parents: [Int]) throws(ColorVaultsError) {
        guard parents[0] == -1 else { throw ColorVaultsError(.nesting, detail: "chamber 0 parent \(parents[0])") }
        for chamber in 1..<parents.count where parents[chamber] < 0 || parents[chamber] >= chamber {
            throw ColorVaultsError(.nesting, detail: "chamber \(chamber) parent \(parents[chamber])")
        }
        guard let tree = makeTree(parents) else { throw ColorVaultsError(.nesting, detail: "not a tree") }
        for chamber in 0..<parents.count where tree.depth(of: chamber) > maxDepth {
            throw ColorVaultsError(.nesting, detail: "chamber \(chamber) depth \(tree.depth(of: chamber))")
        }
        var held: [Int] = Array(repeating: 0, count: parents.count)
        for chamber in 1..<parents.count {
            held[parents[chamber]] += 1
            guard held[parents[chamber]] <= maxChildren else {
                throw ColorVaultsError(.nesting, detail: "chamber \(parents[chamber]) holds \(held[parents[chamber]])")
            }
        }
    }

    /// Refuses ("filter") a start outside 0 … 11, a width outside 0 … 6, or a filter on chamber 0.
    private static func checkFilters(starts: [Int], widths: [Int]) throws(ColorVaultsError) {
        for chamber in 0..<starts.count where starts[chamber] < 0 || starts[chamber] >= hueSteps {
            throw ColorVaultsError(.filter, detail: "filter start \(chamber) is \(starts[chamber])")
        }
        for chamber in 0..<widths.count where widths[chamber] < 0 || widths[chamber] > maxFilterWidth {
            throw ColorVaultsError(.filter, detail: "filter width \(chamber) is \(widths[chamber])")
        }
        guard starts[0] == 0, widths[0] == 0 else { throw ColorVaultsError(.filter, detail: "filter on chamber 0") }
    }

    /// Refuses ("pinned") a pinned list that is unsorted, repeated or names no gate (chambers 1 … n − 1), or that
    /// leaves no or more than 4 gates turnable.
    private static func checkPinned(_ pinned: [Int], count: Int) throws(ColorVaultsError) {
        for position in 1..<max(pinned.count, 1) where pinned[position] <= pinned[position - 1] {
            throw ColorVaultsError(.pinned, detail: "pinned order")
        }
        for gate in pinned where gate < 1 || gate >= count {
            throw ColorVaultsError(.pinned, detail: "pinned \(gate) is not a gate")
        }
        let turnable: Int = count - 1 - pinned.count
        guard turnable >= 1, turnable <= maxTurnable else {
            throw ColorVaultsError(.pinned, detail: "turnable gates \(turnable)")
        }
    }

    /// Refuses ("targets") a target outside −1 … 12, a target on chamber 0, or a level without any target.
    private static func checkTargets(_ targets: [Int]) throws(ColorVaultsError) {
        for chamber in 0..<targets.count where targets[chamber] < noTarget || targets[chamber] > darkTarget {
            throw ColorVaultsError(.targets, detail: "target \(chamber) is \(targets[chamber])")
        }
        guard targets[0] == noTarget else { throw ColorVaultsError(.targets, detail: "target on chamber 0") }
        for target in targets where target != noTarget { return }
        throw ColorVaultsError(.targets, detail: "no target")
    }
}
