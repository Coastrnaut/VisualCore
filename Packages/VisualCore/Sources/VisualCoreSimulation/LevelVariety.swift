// LevelVariety — R03-F07 T-R03F07-008 (FR-R03F07-008, 009; clarifications Q1, Q5; research D6; SC-R03F07-005).
// Seeded visual variety per level: a palette chosen deterministically so that neighbours differ and each band shows
// min(3, palettes, band size) palettes, named values drawn in their declared ranges, and the parameter hash the games
// already record (ParameterHash.of).
// Feature R03-G05-03 T-R03G0503-004 (clarification 5; research D1) adds planCurriculum, the bands · perBand plan the
// earlier stored curricula each built by hand.
import VisualCoreParameters

/// A refusal of a variety specification.
public enum LevelVarietyError: Error, Sendable, Equatable {
    /// The specification breaks a rule; the payload names it.
    case spec(String)

    /// The stable reason code, `r3-f07.variety`.
    public var reasonCode: String {
        switch self {
        case .spec: "r3-f07.variety"
        }
    }
}

/// A named value and its closed range.
public struct VarietyRange: Sendable, Equatable {
    /// The value's name, non-empty; a key of ``LevelVariety/values``.
    public let name: String
    /// The smallest value, finite.
    public let lower: Double
    /// The largest value, finite and at least ``lower``.
    public let upper: Double

    /// A range; refuses an empty name, a non-finite bound and lower > upper.
    ///
    /// - Throws: `.spec("range name")` for an empty name; `.spec("range <name> bounds")` for a NaN or infinite bound;
    ///   `.spec("range <name> order")` when lower > upper.
    public init(name: String, lower: Double, upper: Double) throws(LevelVarietyError) {
        guard !name.isEmpty else { throw .spec("range name") }
        guard lower.isFinite, upper.isFinite else { throw .spec("range \(name) bounds") }
        guard lower <= upper else { throw .spec("range \(name) order") }
        self.name = name
        self.lower = lower
        self.upper = upper
    }
}

/// What a game's levels vary: a scope for the hash, the palettes to choose from and the named value ranges.
public struct VarietySpec: Sendable, Equatable {
    /// The hash scope (for example the experience id), non-empty.
    public let scope: String
    /// The palette ids, at least 1, unique and non-empty, in declared order.
    public let palettes: [String]
    /// The value ranges, names unique, in declared order (the order values are drawn in).
    public let ranges: [VarietyRange]

    /// A specification; refuses an empty scope, no palettes, an empty or repeated palette id and a repeated range name.
    ///
    /// - Throws: `.spec("scope")`, `.spec("palettes")`, `.spec("palette id")`, `.spec("palette <id> repeated")` or
    ///   `.spec("range <name> repeated")`.
    public init(scope: String, palettes: [String], ranges: [VarietyRange]) throws(LevelVarietyError) {
        guard !scope.isEmpty else { throw .spec("scope") }
        guard !palettes.isEmpty else { throw .spec("palettes") }
        var seenPalettes: Set<String> = []
        for id in palettes {
            guard !id.isEmpty else { throw .spec("palette id") }
            guard seenPalettes.insert(id).inserted else { throw .spec("palette \(id) repeated") }
        }
        var seenNames: Set<String> = []
        for range in ranges {
            guard seenNames.insert(range.name).inserted else { throw .spec("range \(range.name) repeated") }
        }
        self.scope = scope
        self.palettes = palettes
        self.ranges = ranges
    }
}

/// The visual variety of one level: its palette, its named values and their parameter hash.
public struct LevelVariety: Sendable, Equatable {
    /// The palette's index in ``VarietySpec/palettes``.
    public let paletteIndex: Int
    /// The palette's id.
    public let paletteID: String
    /// One value per range of the specification, keyed by range name.
    public let values: [String: Double]
    /// `ParameterHash.of(scope:seed:paletteID:values:)` of the specification's scope, the level seed, the palette id
    /// and the values: 16 lowercase hexadecimal digits.
    public let hash: String
}

/// Plans and checks the visual variety of a sequence of levels.
public enum LevelVarietyPlanner {
    /// The variety of each level, for the first min(seeds.count, bands.count) levels.
    ///
    /// For level i with seed s and band b: the candidates are all palette indices except the previous level's; while
    /// band b has used fewer than min(3, palettes, size of band b) palettes, the palettes it already used are excluded
    /// too; if no candidate is left, only the previous level's palette is excluded (with a single palette, it is
    /// chosen every time). The choice is `candidates[derive(s, "variety") mod candidates.count]`. Values are drawn in
    /// declared range order as lower + (upper − lower) · u, with u from
    /// `SeededRandom(seed: derive(s, "variety-values")).double()`. Deterministic; O(levels · (palettes + ranges)).
    public static func plan(_ spec: VarietySpec, seeds: [UInt64], bands: [Int]) -> [LevelVariety] {
        let count: Int = min(seeds.count, bands.count)
        let sizes: [Int: Int] = bandSizes(bands, count: count)
        let paletteCount: Int = spec.palettes.count
        var used: [Int: Set<Int>] = [:]
        var previous: Int?
        var result: [LevelVariety] = []
        for i in 0..<count {
            let seed: UInt64 = seeds[i]
            let band: Int = bands[i]
            let usedHere: Set<Int> = used[band] ?? []
            let target: Int = min(3, paletteCount, sizes[band] ?? 0)

            var notPrevious: [Int] = []
            for p in 0..<paletteCount where p != previous {
                notPrevious.append(p)
            }
            var candidates: [Int] = notPrevious
            if usedHere.count < target {
                candidates = []
                for p in notPrevious where !usedHere.contains(p) {
                    candidates.append(p)
                }
            }
            if candidates.isEmpty { candidates = notPrevious }
            if candidates.isEmpty {
                for p in 0..<paletteCount {
                    candidates.append(p)
                }
            }
            let pick: UInt64 = SeedDerivation.derive(seed, label: "variety") % UInt64(candidates.count)
            let paletteIndex: Int = candidates[Int(pick)]
            let paletteID: String = spec.palettes[paletteIndex]

            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(seed, label: "variety-values"))
            var values: [String: Double] = [:]
            for range in spec.ranges {
                values[range.name] = range.lower + (range.upper - range.lower) * random.double()
            }
            let hash: String = ParameterHash.of(scope: spec.scope, seed: seed, paletteID: paletteID, values: values)
            result.append(LevelVariety(paletteIndex: paletteIndex, paletteID: paletteID, values: values, hash: hash))

            var updated: Set<Int> = usedHere
            updated.insert(paletteIndex)
            used[band] = updated
            previous = paletteIndex
        }
        return result
    }

    /// The rule breaks of a planned sequence, for the first min(varieties.count, bands.count) levels, as messages:
    ///
    /// - `"level <i>: palette <index> is not <id>"` for a palette index outside the spec or not matching its id;
    /// - `"level <i>: <name> out of range"` for a missing, NaN or out-of-range value;
    /// - `"levels <i-1> and <i>: same palette <id>"` for neighbours sharing a palette;
    /// - `"band <b>: <k> palettes, needs <m>"` for a band using fewer than m = min(3, palettes, band size) palettes.
    ///
    /// Empty when the sequence keeps every rule. Deterministic; O(levels · ranges + levels).
    public static func issues(_ varieties: [LevelVariety], spec: VarietySpec, bands: [Int]) -> [String] {
        let count: Int = min(varieties.count, bands.count)
        let sizes: [Int: Int] = bandSizes(bands, count: count)
        var messages: [String] = []
        var usedByBand: [Int: Set<String>] = [:]
        var bandOrder: [Int] = []
        for i in 0..<count {
            let variety: LevelVariety = varieties[i]
            let index: Int = variety.paletteIndex
            if index < 0 || index >= spec.palettes.count || spec.palettes[index] != variety.paletteID {
                messages.append("level \(i): palette \(index) is not \(variety.paletteID)")
            }
            for range in spec.ranges {
                let inRange: Bool
                if let value = variety.values[range.name] {
                    inRange = value >= range.lower && value <= range.upper
                } else {
                    inRange = false
                }
                if !inRange {
                    messages.append("level \(i): \(range.name) out of range")
                }
            }
            if i > 0, varieties[i - 1].paletteID == variety.paletteID {
                messages.append("levels \(i - 1) and \(i): same palette \(variety.paletteID)")
            }
            let band: Int = bands[i]
            if usedByBand[band] == nil {
                usedByBand[band] = []
                bandOrder.append(band)
            }
            usedByBand[band]?.insert(variety.paletteID)
        }
        for band in bandOrder {
            let used: Int = usedByBand[band]?.count ?? 0
            let needed: Int = min(3, spec.palettes.count, sizes[band] ?? 0)
            if used < needed {
                messages.append("band \(band): \(used) palettes, needs \(needed)")
            }
        }
        return messages
    }

    /// The number of levels per band among the first `count` entries of `bands`.
    private static func bandSizes(_ bands: [Int], count: Int) -> [Int: Int] {
        var sizes: [Int: Int] = [:]
        for i in 0..<count {
            sizes[bands[i], default: 0] += 1
        }
        return sizes
    }
}

extension LevelVarietyPlanner {
    /// ``plan(_:seeds:bands:)`` of `spec` over bands · perBand levels, level i (0 ..< bands · perBand) with seed
    /// `SeedDerivation.derive(seed, index: UInt64(i))` and band i / perBand. Exactly the earlier games'
    /// `plannedVariety`. Empty when `bands` or `perBand` is below 1. Deterministic for any `seed`.
    /// Cost: O(bands · perBand · (palettes + ranges)).
    public static func planCurriculum(_ spec: VarietySpec, seed: UInt64, bands: Int, perBand: Int) -> [LevelVariety] {
        guard bands >= 1, perBand >= 1 else { return [] }
        var seeds: [UInt64] = []
        var bandOf: [Int] = []
        for index in 0..<(bands * perBand) {
            seeds.append(SeedDerivation.derive(seed, index: UInt64(index)))
            bandOf.append(index / perBand)
        }
        return plan(spec, seeds: seeds, bands: bandOf)
    }
}
