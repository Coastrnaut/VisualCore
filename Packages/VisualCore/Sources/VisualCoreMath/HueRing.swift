// HueRing — feature R03-G03-01 T-R03G0301-004 (FR-R03G0301-004, SC-R03G0301-007; research D1 … D4).
// The hue ring Z_12 and the six chord kinds, shared and game-free (owner reuse ruling 2026-12-03). A hue step is an
// integer 0 … 11; transfers add modulo 12; the signed difference lies in −5 … 6 and the distance in 0 … 6. Each step
// has a colour-free glyph (shape rawValue / 3, marks rawValue % 3 + 1) so it can be told apart without colour. A chord
// kind is a set of three intervals from a root. Exact integer arithmetic only; standard library only (no Foundation).

/// The colour-free code of a hue step: one of four shapes carrying one to three marks.
///
/// Range: `shape` 0 … 3 (0 circle, 1 triangle, 2 square, 3 diamond), `marks` 1 … 3. The twelve hue steps map to the
/// twelve glyphs one to one. Encodes as `{"marks": …, "shape": …}`; decoding refuses values outside these ranges.
/// Cost: O(1). Deterministic.
public struct HueGlyph: Sendable, Hashable, Codable {
    /// The shape index, 0 … 3: 0 circle, 1 triangle, 2 square, 3 diamond.
    public let shape: Int
    /// The number of marks, 1 … 3.
    public let marks: Int

    /// The shape names in shape order.
    static let shapeNames: [String] = ["circle", "triangle", "square", "diamond"]
    /// The mark phrases for 1, 2 and 3 marks.
    static let markNames: [String] = ["one mark", "two marks", "three marks"]

    /// Creates a glyph; callers pass `shape` 0 … 3 and `marks` 1 … 3. Cost: O(1).
    init(shape: Int, marks: Int) {
        self.shape = shape
        self.marks = marks
    }

    /// The glyph spelled out, for example "triangle, two marks"; non-empty and distinct for the twelve glyphs.
    /// Cost: O(1). Deterministic.
    public var text: String {
        HueGlyph.shapeNames[shape] + ", " + HueGlyph.markNames[marks - 1]
    }

    private enum CodingKeys: String, CodingKey {
        case shape, marks
    }

    /// Decodes `shape` and `marks`, refusing a shape outside 0 … 3 or marks outside 1 … 3 with
    /// `DecodingError.dataCorrupted`. Cost: O(1). Deterministic.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let shape: Int = try container.decode(Int.self, forKey: .shape)
        let marks: Int = try container.decode(Int.self, forKey: .marks)
        guard (0...3).contains(shape) else {
            throw DecodingError.dataCorruptedError(
                forKey: .shape, in: container, debugDescription: "shape \(shape) is outside 0 … 3")
        }
        guard (1...3).contains(marks) else {
            throw DecodingError.dataCorruptedError(
                forKey: .marks, in: container, debugDescription: "marks \(marks) is outside 1 … 3")
        }
        self.init(shape: shape, marks: marks)
    }

    /// Encodes `shape` and `marks` as integers. Cost: O(1). Deterministic.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(shape, forKey: .shape)
        try container.encode(marks, forKey: .marks)
    }
}

/// One step of the hue ring Z_12, `rawValue` 0 … 11.
///
/// Ordered by `rawValue`. Encodes as its plain integer `rawValue`; decoding refuses a value outside 0 … 11.
/// Every operation is exact integer arithmetic, O(1) and deterministic.
public struct HueStep: Sendable, Hashable, Codable, Comparable {
    /// The number of hue steps on the ring, 12.
    public static let count: Int = 12

    /// All twelve steps in ascending order, 0 … 11. Cost: built once. Deterministic.
    public static let all: [HueStep] = (0..<12).map { HueStep(unchecked: $0) }

    /// The step, 0 … 11.
    public let rawValue: Int

    /// Creates the step `rawValue`, or nil outside 0 … 11. Cost: O(1). Deterministic.
    public init?(_ rawValue: Int) {
        guard (0..<HueStep.count).contains(rawValue) else { return nil }
        self.rawValue = rawValue
    }

    /// Creates the step congruent to `value` modulo 12, for any `Int` (negatives too): −1 → 11, 12 → 0.
    /// Cost: O(1). Deterministic.
    public init(wrapping value: Int) {
        self.rawValue = HueStep.reduce(value)
    }

    /// Creates a step from a value already known to be 0 … 11.
    init(unchecked rawValue: Int) {
        self.rawValue = rawValue
    }

    /// `value` modulo 12 in 0 … 11 for any `Int`, without overflow.
    static func reduce(_ value: Int) -> Int {
        let r: Int = value % HueStep.count
        return r < 0 ? r + HueStep.count : r
    }

    /// The step `transfer` places further round the ring: (rawValue + transfer) mod 12 for any `Int` transfer
    /// (negatives too). Cost: O(1). Deterministic.
    public func adding(_ transfer: Int) -> HueStep {
        HueStep(unchecked: HueStep.reduce(rawValue + HueStep.reduce(transfer)))
    }

    /// The signed step d from self to `other` with `adding(d) == other`, in −5 … 6 (6 for the opposite step).
    /// Cost: O(1). Deterministic.
    public func difference(to other: HueStep) -> Int {
        let d: Int = HueStep.reduce(other.rawValue - rawValue)
        return d > 6 ? d - HueStep.count : d
    }

    /// The circular distance |difference(to:)| between self and `other`, 0 … 6; symmetric. Cost: O(1).
    /// Deterministic.
    public func distance(to other: HueStep) -> Int {
        let d: Int = difference(to: other)
        return d < 0 ? -d : d
    }

    /// The colour-free glyph: shape rawValue / 3 (0 … 3), marks rawValue % 3 + 1 (1 … 3); injective over the ring.
    /// Cost: O(1). Deterministic.
    public var glyph: HueGlyph {
        HueGlyph(shape: rawValue / 3, marks: rawValue % 3 + 1)
    }

    /// The step's name with its glyph spelled out, for example "hue 4 (triangle, two marks)"; distinct per step.
    /// Cost: O(1). Deterministic.
    public var name: String {
        "hue \(rawValue) (\(glyph.text))"
    }

    /// Orders steps by `rawValue`. Cost: O(1). Deterministic.
    public static func < (lhs: HueStep, rhs: HueStep) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Decodes a single integer, refusing one outside 0 … 11 with `DecodingError.dataCorrupted`. Cost: O(1).
    /// Deterministic.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value: Int = try container.decode(Int.self)
        guard let step = HueStep(value) else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "hue step \(value) is outside 0 … 11")
        }
        self = step
    }

    /// Encodes the plain integer `rawValue`. Cost: O(1). Deterministic.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

/// The six three-step chord kinds on the hue ring, each a set of intervals from a root.
///
/// Raw values are the case names ("major" … "quartal"); `Codable` uses them. Exact and deterministic.
public enum ChordKind: String, Sendable, Hashable, Codable, CaseIterable {
    /// Intervals [0, 4, 7].
    case major
    /// Intervals [0, 3, 7].
    case minor
    /// Intervals [0, 3, 6].
    case diminished
    /// Intervals [0, 4, 8]; symmetric, so it sounds at three roots.
    case augmented
    /// Intervals [0, 5, 7].
    case suspended
    /// Intervals [0, 5, 10].
    case quartal

    /// The three intervals from the root, ascending, each 0 … 10: major [0, 4, 7], minor [0, 3, 7], diminished
    /// [0, 3, 6], augmented [0, 4, 8], suspended [0, 5, 7], quartal [0, 5, 10]. Cost: O(1). Deterministic.
    public var intervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .diminished: return [0, 3, 6]
        case .augmented: return [0, 4, 8]
        case .suspended: return [0, 5, 7]
        case .quartal: return [0, 5, 10]
        }
    }

    /// The three steps of this kind at `root`: root plus each interval, in interval order (three distinct steps).
    /// Cost: O(1). Deterministic.
    public func steps(root: HueStep) -> [HueStep] {
        intervals.map { root.adding($0) }
    }

    /// The roots, ascending by `rawValue`, at which `steps` (in any order) sounds this kind: those r in 0 … 11 whose
    /// `steps(root: r)` equals `steps` as a set. Returns [] unless `steps` holds exactly three distinct steps.
    /// At most one root per kind except augmented (three). Cost: O(12). Deterministic.
    public func roots(sounding steps: [HueStep]) -> [HueStep] {
        guard steps.count == 3 else { return [] }
        let wanted: [Int] = steps.map(\.rawValue).sorted()
        guard wanted[0] != wanted[1] && wanted[1] != wanted[2] else { return [] }
        var found: [HueStep] = []
        for root in HueStep.all where self.steps(root: root).map(\.rawValue).sorted() == wanted {
            found.append(root)
        }
        return found
    }
}
