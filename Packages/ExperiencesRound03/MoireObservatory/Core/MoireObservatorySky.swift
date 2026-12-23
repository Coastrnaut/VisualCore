// MoireObservatorySky — feature R03-G22-01 T-R03G2201-007 (spec decisions and clarifications; research; contract
// specs/r03-g22-01-domain-rules-normalized-action-cont/contracts/moire-observatory-core.md). The exact sky of a level
// under a setting: the points every layer lights (by the shared `RingTurns.wrapped(_:count:)`), the stars, the strays,
// the judgement (solved, missing, forbidden, strays, impossible), its prefix-sound constraint form for `ProductSearch`
// and `RefutationChecker`, the dial moves, the layer ids, the readout hash, the judgement digest (`ReachableDigest`)
// and short text descriptions. CPU integer truth only; the renderer portrays it.
//
// Sky (data-model.md §Sky): the normal ring, rotation 0 … 7, is (1, 0) (2, 1) (1, 1) (1, 2) (0, 1) (−1, 2) (−1, 1)
// (−2, 1). Layer i with period p, rotation r (normal (a, b)) and offset o lights the sky point (x, y) exactly when
// `RingTurns.wrapped(a·x + b·y + o, count: p) == 0`. Stars: the points every layer lights; strays: the stars that are
// not targets. Points are listed row-major (by y, then x). Bounds: 144 points, 4 layers, |a·x + b·y + o| ≤ 49.
//
// Judgement (decision 6): the first target (row-major) that is not a star gives `missing(point)`; else the first
// forbidden point that is a star gives `forbidden(point)`; else more strays than the allowance gives
// `strays(count)`; else `solved(strays)`. `judge` reports `impossible` on a `certifiedImpossible` level, before the
// sky; `physicalJudge` always evaluates the sky.
//
// Malformed settings (contract): a layer whose rotation is outside 0 … 7 or whose index is missing from the setting
// lights no point; an offset is taken through `RingTurns.wrapped`; extra entries are ignored. `lights`, `lit`,
// `stars`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap. `moves` is empty and
// `applied` nil for a setting without exactly one rotation and one offset per layer.
//
// Moves (contract): every free layer in order, its rotations 0 … 7 then its offsets 0 … p − 1, the current value
// skipped (7 + (p − 1) edits per free layer, at most 4 · (7 + 5) = 48). `applied` returns nil exactly for an edit not
// in `moves`; a rotation edit keeps the offset.
//
// Constraint form (contract §Constraint form): `prefix` holds raw values in `domainSizes` order: per free layer in
// order, its rotation 0 … 7 then its offset 0 … p − 1. Locked layers are decided from the start with their stored
// values; a free layer is decided once both its values are in the prefix. Constraints: 0 every target is a star; 1 no
// forbidden point is a star; 2 strays ≤ allowance. A full prefix violates each constraint whose condition fails on its
// setting (so `firstViolation` is 0, 1 or 2 exactly for `missing`, `forbidden` or `strays`, and nil exactly when
// `physicalJudge` is `solved`); a shorter prefix violates only constraint 0, when some decided layer does not light
// some target. A prefix too long or holding a value outside its domain violates nothing.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "sky <width> <height> allowance <a>" + LF + "layers " + per
// layer "<i>:<period>,<rotation>,<offset>" joined by ";" + LF + "lit " + per layer its lit points' texts joined by ",",
// layers joined by ";" + LF + "stars " + the stars' texts joined by "," + LF + "strays " + the strays' texts joined by
// "," + LF + "judgement " + the physical judgement's canonical text + LF. For a malformed setting the layers line
// writes a missing rotation or offset as "-" and the offset through `RingTurns.wrapped`. Digest: `ReachableDigest`
// from the start setting, successors the `moves` of each applied in order, one line "<line> <judge canonicalText>" +
// LF per setting; nil above 4,096 settings.

import VisualCoreMath
import VisualCoreSimulation

/// The verdict on a setting: solved, a target missing, a forbidden point lit, too many strays, or impossible.
///
/// Cost: O(1). Deterministic.
public enum MoireJudgement: Sendable, Hashable {
    /// Every target is a star, no forbidden point is, and the `strays` stars that are not targets are within the
    /// allowance.
    case solved(strays: Int)
    /// The first target (row-major) that is not a star.
    case missing(MoirePoint)
    /// Every target is a star; the first forbidden point (row-major) that is a star.
    case forbidden(MoirePoint)
    /// Every target is a star and no forbidden point is; `count` strays exceed the allowance.
    case strays(count: Int)
    /// The level carries `certifiedImpossible`: no setting solves the sky.
    case impossible

    /// The stable text: "solved:<k>", "missing:<x>.<y>", "forbidden:<x>.<y>", "strays:<k>" or "impossible" (for
    /// example "solved:2" or "missing:5.2"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case let .solved(strays):
            return "solved:\(strays)"
        case let .missing(point):
            return "missing:" + point.text
        case let .forbidden(point):
            return "forbidden:" + point.text
        case let .strays(count):
            return "strays:\(count)"
        case .impossible:
            return "impossible"
        }
    }
}

/// What the sky shows under a setting: every layer's lit points, the stars, the strays and the physical judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct MoireReadout: Sendable, Equatable {
    /// The lit points of every layer of the level, each list row-major.
    public let lit: [[MoirePoint]]
    /// The points every layer lights, row-major.
    public let stars: [MoirePoint]
    /// The stars that are not targets, row-major.
    public let strays: [MoirePoint]
    /// The physical judgement (``MoireObservatorySky/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: MoireJudgement

    /// The readout of `lit`, `stars`, `strays` and `judgement`, unchecked. Cost: O(1).
    public init(lit: [[MoirePoint]], stars: [MoirePoint], strays: [MoirePoint], judgement: MoireJudgement) {
        self.lit = lit
        self.stars = stars
        self.strays = strays
        self.judgement = judgement
    }
}

/// The exact sky and judgement of a Moire Observatory level under a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum MoireObservatorySky {
    /// The number of constraints of the constraint form: 0 every target is a star, 1 no forbidden point is a star,
    /// 2 strays ≤ allowance.
    static let constraints: Int = 3

    /// The normal ring, rotation 0 … 7: (1, 0) (2, 1) (1, 1) (1, 2) (0, 1) (−1, 2) (−1, 1) (−2, 1). Every normal is
    /// primitive (its entries have greatest common divisor 1). Tuples: compare pair by pair.
    public static let normals: [(a: Int, b: Int)] = [(a: 1, b: 0), (a: 2, b: 1), (a: 1, b: 1), (a: 1, b: 2),
                                                     (a: 0, b: 1), (a: -1, b: 2), (a: -1, b: 1), (a: -2, b: 1)]

    /// Whether layer `layer` lights `point` under `setting`: `RingTurns.wrapped(a·x + b·y + offset, count: period)`
    /// is 0 for the normal (a, b) of the layer's rotation. False for a layer outside the level, a layer the setting
    /// gives no rotation or offset, a rotation outside 0 … 7, or a point outside the sky.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public static func lights(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int,
                              point: MoirePoint) -> Bool {
        guard point.x >= 0, point.x < level.width, point.y >= 0, point.y < level.height else { return false }
        guard let dial = dials(level, setting, layer: layer) else { return false }
        return lights(dial, point)
    }

    /// The sky points layer `layer` lights under `setting`, row-major; [] for a layer that lights nothing (see
    /// ``lights(_:_:layer:point:)``).
    ///
    /// Cost: O(width · height), at most 144 points. Deterministic; never traps.
    public static func lit(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int) -> [MoirePoint] {
        guard let dial = dials(level, setting, layer: layer) else { return [] }
        var result: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width {
                let point: MoirePoint = MoirePoint(x: x, y: y)
                if lights(dial, point) { result.append(point) }
            }
        }
        return result
    }

    /// The stars: the sky points every layer of the level lights under `setting`, row-major.
    ///
    /// Cost: O(width · height · layers), at most 576 tests. Deterministic; never traps.
    public static func stars(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoirePoint] {
        var layerDials: [Dial] = []
        for layer in 0..<level.layerCount {
            guard let dial = dials(level, setting, layer: layer) else { return [] }
            layerDials.append(dial)
        }
        var result: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width {
                let point: MoirePoint = MoirePoint(x: x, y: y)
                var every: Bool = true
                for dial in layerDials where !lights(dial, point) { every = false }
                if every { result.append(point) }
            }
        }
        return result
    }

    /// The readout: every layer's lit points, the stars, the strays and the physical judgement.
    ///
    /// Cost: O(width · height · layers). Deterministic; never traps.
    public static func readout(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> MoireReadout {
        var lists: [[MoirePoint]] = []
        for layer in 0..<level.layerCount { lists.append(lit(level, setting, layer: layer)) }
        let shown: [MoirePoint] = stars(level, setting)
        let stray: [MoirePoint] = strays(level, shown)
        return MoireReadout(lit: lists, stars: shown, strays: stray,
                            judgement: judgement(level, stars: shown, strays: stray.count))
    }

    /// The verdict on `setting`: ``MoireJudgement/impossible`` on a `certifiedImpossible` level (before the sky),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> MoireJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the sky alone, ignoring `certifiedImpossible`: the first missing target, else the first lit
    /// forbidden point, else too many strays, else solved (see the file header). Never ``MoireJudgement/impossible``.
    ///
    /// Cost: as ``stars(_:_:)``. Deterministic; never traps.
    public static func physicalJudge(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> MoireJudgement {
        let shown: [MoirePoint] = stars(level, setting)
        return judgement(level, stars: shown, strays: strays(level, shown).count)
    }

    /// The moves the level allows at `setting`: every free layer in order, its rotations 0 … 7 then its offsets
    /// 0 … p − 1, the current value skipped (7 + (p − 1) per free layer, at most 4 · (7 + 5) = 48). Empty for a setting
    /// without exactly one rotation and one offset per layer.
    ///
    /// Cost: O(layers · (8 + period)). Deterministic; never traps.
    public static func moves(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoireDialEdit] {
        guard wellShaped(level, setting) else { return [] }
        var result: [MoireDialEdit] = []
        for layer in level.freeLayers {
            for value in 0..<MoireObservatoryLevel.rotationCount where value != setting.rotations[layer] {
                result.append(MoireDialEdit(layer: layer, dial: .rotation, value: value))
            }
            for value in 0..<level.periods[layer] where value != setting.offsets[layer] {
                result.append(MoireDialEdit(layer: layer, dial: .offset, value: value))
            }
        }
        return result
    }

    /// `setting` with dial `edit.dial` of layer `edit.layer` set to `edit.value`; the other dial of the layer and
    /// every other layer stay as they are (a rotation edit keeps the offset). Nil exactly for an edit not in
    /// ``moves(_:_:)``: a layer outside the level, a locked layer, a rotation outside 0 … 7, an offset outside
    /// 0 … p − 1, the dial's current value, or a setting without one rotation and one offset per layer.
    ///
    /// Cost: O(layers). Deterministic; never traps.
    public static func applied(_ level: MoireObservatoryLevel, _ setting: MoireSetting,
                               _ edit: MoireDialEdit) -> MoireSetting? {
        guard wellShaped(level, setting), edit.layer >= 0, edit.layer < level.layerCount,
              !level.locked.contains(edit.layer) else { return nil }
        var rotations: [Int] = setting.rotations
        var offsets: [Int] = setting.offsets
        switch edit.dial {
        case .rotation:
            guard edit.value >= 0, edit.value < MoireObservatoryLevel.rotationCount,
                  edit.value != rotations[edit.layer] else { return nil }
            rotations[edit.layer] = edit.value
        case .offset:
            guard edit.value >= 0, edit.value < level.periods[edit.layer],
                  edit.value != offsets[edit.layer] else { return nil }
            offsets[edit.layer] = edit.value
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// The number of constraints of the constraint form: 3 (0 every target is a star, 1 no forbidden point is a
    /// star, 2 strays ≤ allowance). Cost: O(1).
    public static func constraintCount(_ level: MoireObservatoryLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: per free layer in order, 8 for its rotation then p for its offset
    /// ([8, 3, 8, 4] for the certified fixture).
    ///
    /// Cost: O(layers · locked). Deterministic.
    public static func domainSizes(_ level: MoireObservatoryLevel) -> [Int] {
        var result: [Int] = []
        for layer in level.freeLayers {
            result.append(MoireObservatoryLevel.rotationCount)
            result.append(level.periods[layer])
        }
        return result
    }

    /// The full setting of the value vector `values` (one value per variable of ``domainSizes(_:)``, in order): every
    /// locked layer keeps its stored dials and every free layer takes its rotation and offset. Nil unless `values`
    /// has one entry per variable, each inside its domain.
    ///
    /// Cost: O(layers · locked). Deterministic.
    public static func setting(_ level: MoireObservatoryLevel, values: [Int]) -> MoireSetting? {
        let domains: [Int] = domainSizes(level)
        guard values.count == domains.count else { return nil }
        for index in 0..<values.count where values[index] < 0 || values[index] >= domains[index] { return nil }
        return filled(level, prefix: values)
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): 0 a target is not a star,
    /// otherwise 1 a forbidden point is a star, otherwise 2 too many strays, otherwise nil. On a full prefix nil
    /// exactly when ``physicalJudge(_:_:)`` is `solved` (`certifiedImpossible` ignored). A prefix longer than the
    /// variables or holding a value outside its domain violates nothing.
    ///
    /// Cost: one sky evaluation. Deterministic; never traps.
    public static func firstViolation(_ level: MoireObservatoryLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether search prefix `prefix` violates constraint `constraint` (see the file header). False for a constraint
    /// outside 0 ..< 3. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: MoireObservatoryLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of layer `layer`: "l<k>" for every layer k in 0 … n − 1, locked ones included; nil outside the level.
    /// Cost: O(1). Deterministic.
    public static func layerID(_ level: MoireObservatoryLevel, layer: Int) -> String? {
        guard layer >= 0, layer < level.layerCount else { return nil }
        return "l" + String(layer)
    }

    /// The layer of id `id`, locked layers included: "l" followed by a canonical layer index (ASCII digits only, no
    /// sign, no leading zero, no other character) in 0 … n − 1; nil for any other text (case matters). Exactly the
    /// inverse of ``layerID(_:layer:)``. Cost: O(length of `id`). Deterministic.
    public static func layer(_ level: MoireObservatoryLevel, id: String) -> Int? {
        guard id.first == "l" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let layer = CurriculumText.canonicalInteger(digits), layer >= 0, layer < level.layerCount else {
            return nil
        }
        return layer
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// sky's size and allowance, every layer's dials, every layer's lit points, the stars, the strays and the
    /// ``physicalJudge(_:_:)`` canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> String {
        let shown: MoireReadout = readout(level, setting)
        var layers: [String] = []
        for layer in 0..<level.layerCount {
            let period: Int = level.periods[layer]
            let rotation: String = layer < setting.rotations.count ? String(setting.rotations[layer]) : "-"
            var offset: String = "-"
            if layer < setting.offsets.count {
                offset = String(RingTurns.wrapped(setting.offsets[layer], count: period))
            }
            layers.append("\(layer):\(period),\(rotation),\(offset)")
        }
        var lit: [String] = []
        for points in shown.lit { lit.append(texts(points)) }
        var text: String = "sky \(level.width) \(level.height) allowance \(level.allowance)\n"
        text += "layers " + layers.joined(separator: ";") + "\n"
        text += "lit " + lit.joined(separator: ";") + "\n"
        text += "stars " + texts(shown.stars) + "\n"
        text += "strays " + texts(shown.strays) + "\n"
        text += "judgement " + shown.judgement.canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each setting applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// more than 4,096 settings are reachable.
    ///
    /// Cost: O(settings · (moves · layers + one sky)), at most 4,097 settings. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: MoireObservatoryLevel) -> String? {
        ReachableDigest.sha256(from: level.startSetting, limit: MoireObservatoryLevel.digestLimit, line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [MoireSetting] = []
            for edit in moves(level, setting) {
                if let successor = applied(level, setting, edit) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of layer `layer` at `setting`, readable without colour: "layer l<i>: period <p>, rotation <r>
    /// (normal <a>, <b>), offset <o>, free" (or "locked") + "; lights <k> of <w·h> sky points". A rotation outside
    /// 0 … 7 reads "rotation <r> (no normal)", a missing dial "unset". "" for an index outside the layers.
    ///
    /// Cost: O(width · height). Deterministic; never traps.
    public static func describe(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int) -> String {
        guard layer >= 0, layer < level.layerCount else { return "" }
        let period: Int = level.periods[layer]
        var text: String = "layer l\(layer): period \(period), rotation "
        if layer < setting.rotations.count {
            let rotation: Int = setting.rotations[layer]
            if rotation >= 0, rotation < normals.count {
                text += "\(rotation) (normal \(normals[rotation].a), \(normals[rotation].b))"
            } else {
                text += "\(rotation) (no normal)"
            }
        } else {
            text += "unset"
        }
        text += ", offset "
        if layer < setting.offsets.count {
            text += String(RingTurns.wrapped(setting.offsets[layer], count: period))
        } else {
            text += "unset"
        }
        text += level.locked.contains(layer) ? ", locked" : ", free"
        let count: Int = lit(level, setting, layer: layer).count
        return text + "; lights \(count) of \(level.width * level.height) sky points"
    }

    /// A short text of `point` at `setting`, readable without colour: "point <x>.<y>: target" (or "forbidden" or
    /// "open sky") + ", a star" / ", a stray star" / ", not a star" + "; lit by l<i>, … (<k> of <n> layers)" or "; lit
    /// by no layer (0 of <n> layers)". "" for a point outside the sky.
    ///
    /// Cost: O(layers + targets + forbidden points). Deterministic; never traps.
    public static func describe(_ level: MoireObservatoryLevel, _ setting: MoireSetting,
                                point: MoirePoint) -> String {
        guard point.x >= 0, point.x < level.width, point.y >= 0, point.y < level.height else { return "" }
        let isTarget: Bool = level.targets.contains(point)
        var role: String = "open sky"
        if isTarget {
            role = "target"
        } else if level.forbidden.contains(point) {
            role = "forbidden"
        }
        var names: [String] = []
        for layer in 0..<level.layerCount where lights(level, setting, layer: layer, point: point) {
            names.append("l\(layer)")
        }
        let isStar: Bool = names.count == level.layerCount
        var status: String = ", not a star"
        if isStar { status = isTarget ? ", a star" : ", a stray star" }
        let total: String = "(\(names.count) of \(level.layerCount) layers)"
        let lighting: String = names.isEmpty ? "no layer " + total : names.joined(separator: ", ") + " " + total
        return "point \(point.text): " + role + status + "; lit by " + lighting
    }

    // MARK: Kernel

    /// One layer's dials, ready to test points: the period, the normal and the wrapped offset.
    struct Dial {
        /// The period, 2 … 6.
        let period: Int
        /// The normal's x factor.
        let a: Int
        /// The normal's y factor.
        let b: Int
        /// The offset, 0 … period − 1.
        let offset: Int
    }

    /// The dials of layer `layer` under `setting`; nil for a layer outside the level, a missing rotation or offset,
    /// or a rotation outside 0 … 7 (such a layer lights nothing).
    static func dials(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int) -> Dial? {
        guard layer >= 0, layer < level.layerCount, layer < setting.rotations.count,
              layer < setting.offsets.count else { return nil }
        let rotation: Int = setting.rotations[layer]
        guard rotation >= 0, rotation < normals.count else { return nil }
        let period: Int = level.periods[layer]
        return Dial(period: period, a: normals[rotation].a, b: normals[rotation].b,
                    offset: RingTurns.wrapped(setting.offsets[layer], count: period))
    }

    /// Whether `dial` lights `point`: `RingTurns.wrapped(a·x + b·y + offset, count: period) == 0`.
    static func lights(_ dial: Dial, _ point: MoirePoint) -> Bool {
        RingTurns.wrapped(dial.a * point.x + dial.b * point.y + dial.offset, count: dial.period) == 0
    }

    /// The stars of `shown` that are not targets, in their order.
    static func strays(_ level: MoireObservatoryLevel, _ shown: [MoirePoint]) -> [MoirePoint] {
        let targets: [MoirePoint] = level.targets
        var result: [MoirePoint] = []
        for point in shown where !targets.contains(point) { result.append(point) }
        return result
    }

    /// The physical judgement of the stars `shown` with `strays` strays (decision 6 order).
    static func judgement(_ level: MoireObservatoryLevel, stars shown: [MoirePoint], strays: Int) -> MoireJudgement {
        for target in level.targets where !shown.contains(target) { return .missing(target) }
        for point in level.forbidden where shown.contains(point) { return .forbidden(point) }
        if strays > level.allowance { return .strays(count: strays) }
        return .solved(strays: strays)
    }

    /// Whether `setting` has exactly one rotation and one offset per layer of the level.
    static func wellShaped(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> Bool {
        setting.rotations.count == level.layerCount && setting.offsets.count == level.layerCount
    }

    /// The setting of a prefix: the stored dials, with every free layer whose two values are both in `prefix` set to
    /// them (the prefix is assumed in range).
    static func filled(_ level: MoireObservatoryLevel, prefix: [Int]) -> MoireSetting {
        var rotations: [Int] = level.rotations
        var offsets: [Int] = level.offsets
        let free: [Int] = level.freeLayers
        for position in 0..<free.count where 2 * position + 1 < prefix.count {
            rotations[free[position]] = prefix[2 * position]
            offsets[free[position]] = prefix[2 * position + 1]
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// The violated constraints of `prefix` (three flags; see the file header).
    static func violations(_ level: MoireObservatoryLevel, prefix: [Int]) -> [Bool] {
        var found: [Bool] = Array(repeating: false, count: constraints)
        let domains: [Int] = domainSizes(level)
        guard prefix.count <= domains.count else { return found }
        for index in 0..<prefix.count where prefix[index] < 0 || prefix[index] >= domains[index] { return found }
        let setting: MoireSetting = filled(level, prefix: prefix)
        if prefix.count == domains.count {
            let shown: [MoirePoint] = stars(level, setting)
            for target in level.targets where !shown.contains(target) { found[0] = true }
            for point in level.forbidden where shown.contains(point) { found[1] = true }
            found[2] = strays(level, shown).count > level.allowance
            return found
        }
        let free: [Int] = level.freeLayers
        var decided: [Int] = level.locked
        for position in 0..<free.count where 2 * position + 1 < prefix.count { decided.append(free[position]) }
        for layer in decided {
            for target in level.targets where !lights(level, setting, layer: layer, point: target) { found[0] = true }
        }
        return found
    }

    /// The points' texts joined by "," ("" for none).
    static func texts(_ points: [MoirePoint]) -> String {
        var parts: [String] = []
        for point in points { parts.append(point.text) }
        return parts.joined(separator: ",")
    }
}
