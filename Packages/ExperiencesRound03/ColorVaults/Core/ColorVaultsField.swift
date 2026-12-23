// ColorVaultsField — feature R03-G16-01 T-R03G1601-011 (FR-R03G1601-004 … 007, 010, 011; SC-R03G1601-004, 008;
// spec decisions 1 … 5; research S1 … S4, S6; contract
// specs/r03-g16-01-domain-rules-normalized-action-cont/contracts/color-vaults-core.md). The exact vault of a level at
// a setting: every chamber's hue by the shared `HueStep.adding`, its light through the filters by the shared
// `HueStep.isOnArc(from:width:)`, the walls by the shared `DriveTree.adjacentPairs()`, the readout, the judgement
// (astray, leaking and clashing chambers), its prefix-sound constraint form for `ProductSearch` and
// `RefutationChecker`, the search variables, the gate turns as the shared `DialTurn` (shift steps through
// `RingTurns.stepped`), the gate ids, the readout hash, the judgement digest (`ReachableDigest`) and short text
// descriptions. CPU integer truth only; the renderer portrays it.
//
// Hues (decision 1; FR-R03G1601-005): the outer vault shows the source hue; chamber k shows
// hue[parent(k)].adding(shift k), chambers in index order (every parent earlier). A setting shorter than the chambers
// reads the level's start shift for every missing entry; extra entries are ignored; shift 0 is never read.
//
// Light (decisions 2, 3): the outer vault is lit; chamber k is lit when its parent is lit and its hue lies off its
// filter's arc (`isOnArc(from: start k, width: width k)` false). A dark parent darkens its whole subtree.
//
// Judgement (decision 4): `impossible` on a `certifiedImpossible` level, before the field; otherwise solved when every
// hue target is lit with its hue, every dark target is dark and no wall joins two lit chambers of one hue, else
// unmatched(astray:, leaks:, clashes:): the hue targets that do not hold (a dark chamber's hue target is astray), the
// dark targets that are lit and the clashing walls [lower, higher]. All lists sorted. `physicalJudge` ignores the flag.
//
// Constraint form (FR-R03G1601-007; research S4): the variables are the turnable gates in order, each domain the 12
// shifts. `prefix` gives the variables' values in order; a value outside 0 … 11 leaves its variable undecided and
// entries past the variable count are ignored. A chamber is decided when every turnable gate on its path from chamber
// 0 is decided (chamber 0 and chambers behind pinned gates only are decided at the root); a decided chamber's hue and
// light never change when more variables are fixed. Only decided chambers are judged: constraint 0 a decided hue target
// that does not hold, 1 a decided dark target that is lit, 2 a wall between two decided lit chambers of one hue.
// `firstViolation` reports the smallest and is nil when nothing decided fails, so on a full prefix it is nil exactly
// when the setting solves. `certifiedImpossible` is not a constraint.
//
// Turns (FR-R03G1601-010): control k is gate k. `turns` lists (k, +1), (k, −1) for each turnable gate k in order.
// `turned` refuses (nil) exactly what play refuses on the setting: chamber 0, a chamber outside the level, a pinned
// gate, a direction other than ±1, a setting that does not hold one shift per chamber.
//
// Gate ids: "g<k>" for every chamber k in 1 … n − 1 (pinned included), k a canonical decimal (no sign, no leading
// zero; `CurriculumText.canonicalInteger`).
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "vault n<n> s<source>" + LF + "chambers " + every chamber
// "<i>:<parent or ->h<hue><l|d><target><holds>" joined by ";" (target "-" none, "h<n>" a hue, "x" dark; holds "+" or
// "!", empty without a target) + LF + "gates " + every gate "<k>:s<shift>f<start>w<width>" (+ "#" when pinned) joined
// by ";" + LF + "clashes " + the clashing walls "<lower>-<higher>" joined by "," + LF + "judgement " + the physical
// judgement's canonical text + LF. Example (the fixture's solution): "vault n7 s9\nchambers
// 0:-h9l-;1:0h6l-;2:0h0lh0+;3:1h2lh2+;4:3h10lh10+;5:3h1dx+;6:3h3lh3+\ngates
// 1:s9f2w4#;2:s3f5w0;3:s8f5w0;4:s8f5w2;5:s11f1w2#;6:s1f4w4#\nclashes \njudgement solved\n" (each list on one line).
//
// Digest: `ReachableDigest` from the start setting, successors the ``ColorVaultsField/turns(_:_:)`` of each setting
// applied in order, one line per setting "<line> <judge canonicalText>" + LF; nil above 4,096 settings (more than 3
// turnable gates; every setting is reachable, so the reachable and the possible settings agree).

import VisualCoreMath
import VisualCoreSimulation

/// A setting of the vault: the shift of every gate, one entry per chamber in chamber order (entry 0 is 0; pinned gates
/// keep the level's values).
///
/// Range (for settings of a level): one shift 0 … 11 per chamber. The field never traps on other values. Encodes as
/// {"shifts": […]}. Cost: O(chambers). Deterministic.
public struct VaultSetting: Sendable, Hashable, Codable {
    /// One shift per chamber, in chamber order (entry 0, the outer vault's, is 0 and never read).
    public var shifts: [Int]

    /// The setting of `shifts`, unchecked. Cost: O(chambers).
    public init(shifts: [Int]) {
        self.shifts = shifts
    }

    /// The canonical text line for digests: the shifts of gates 1 … n − 1 joined by "," (for example
    /// "9,5,11,8,11,1"); "" for a setting of one entry or none. Cost: O(chambers). Deterministic.
    public var line: String {
        CurriculumText.joined(Array(shifts.dropFirst()))
    }
}

/// What one chamber shows at a setting.
///
/// Cost: O(1) per member. Deterministic.
public struct VaultChamberReadout: Sendable, Hashable {
    /// The chamber's parent; nil for the outer vault.
    public let parent: Int?
    /// The number of walls between the chamber and the outer vault, 0 … 3 on a checked level.
    public let depth: Int
    /// The hue the chamber shows (a dark chamber keeps the hue its path gives it).
    public let hue: HueStep
    /// The colour-free glyph of ``hue``.
    public let glyph: HueGlyph
    /// Whether light reaches the chamber.
    public let isLit: Bool
    /// The chamber's target.
    public let target: VaultTarget
    /// Whether the target holds (a hue target lit with its hue, a dark target dark); nil without a target.
    public let targetHolds: Bool?

    /// The readout of a chamber, unchecked. Cost: O(1).
    public init(parent: Int?, depth: Int, hue: HueStep, glyph: HueGlyph, isLit: Bool, target: VaultTarget,
                targetHolds: Bool?) {
        self.parent = parent
        self.depth = depth
        self.hue = hue
        self.glyph = glyph
        self.isLit = isLit
        self.target = target
        self.targetHolds = targetHolds
    }
}

/// What one gate shows at a setting.
///
/// Cost: O(1) per member. Deterministic.
public struct VaultGateReadout: Sendable, Hashable {
    /// The chamber the gate leads into, 1 … n − 1.
    public let chamber: Int
    /// The gate's shift at the setting, 0 … 11 for settings of the level.
    public let shift: Int
    /// The start of the gate's filter arc, 0 … 11.
    public let filterStart: Int
    /// The width of the gate's filter arc, 0 … 6 (0 is clear glass).
    public let filterWidth: Int
    /// Whether the gate is pinned (never turns).
    public let isPinned: Bool

    /// The readout of a gate, unchecked. Cost: O(1).
    public init(chamber: Int, shift: Int, filterStart: Int, filterWidth: Int, isPinned: Bool) {
        self.chamber = chamber
        self.shift = shift
        self.filterStart = filterStart
        self.filterWidth = filterWidth
        self.isPinned = isPinned
    }
}

/// What the vault shows at a setting: every chamber, every gate and the clashing walls.
///
/// Cost: O(1) per member. Deterministic.
public struct VaultReadout: Sendable, Equatable {
    /// Every chamber in chamber order.
    public let chambers: [VaultChamberReadout]
    /// Every gate 1 … n − 1 in order.
    public let gates: [VaultGateReadout]
    /// The clashing walls (both chambers lit, one hue) as [lower, higher], sorted.
    public let clashes: [[Int]]

    /// The readout of `chambers`, `gates` and `clashes`, unchecked. Cost: O(1).
    public init(chambers: [VaultChamberReadout], gates: [VaultGateReadout], clashes: [[Int]]) {
        self.chambers = chambers
        self.gates = gates
        self.clashes = clashes
    }
}

/// The verdict on a setting: solved, the wrong chambers, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum VaultJudgement: Sendable, Hashable {
    /// Every hue target is lit with its hue, every dark target is dark and no two lit neighbours share a hue.
    case solved
    /// `astray`: the hue targets that do not hold; `leaks`: the dark targets that are lit; `clashes`: the walls
    /// [lower, higher] between two lit chambers of one hue. Each sorted, not all empty.
    case unmatched(astray: [Int], leaks: [Int], clashes: [[Int]])
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "impossible" or "unmatched:" + the astray chambers joined by "," + ":" + the leaks
    /// + ":" + the clashes as "<lower>-<higher>" joined by "," (an empty list is empty text, for example
    /// "unmatched:2,3,4,6:5:" or "unmatched:::0-3"). Cost: O(chambers + walls). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .unmatched(astray, leaks, clashes):
            let first: String = "unmatched:" + CurriculumText.joined(astray)
            let second: String = ":" + CurriculumText.joined(leaks)
            return first + second + ":" + Self.pairText(clashes)
        case .impossible:
            return "impossible"
        }
    }

    /// `pairs` as "<a>-<b>" joined by "," (each pair's entries joined by "-").
    static func pairText(_ pairs: [[Int]]) -> String {
        var parts: [String] = []
        for pair in pairs {
            var items: [String] = []
            for value in pair { items.append(String(value)) }
            parts.append(items.joined(separator: "-"))
        }
        return parts.joined(separator: ",")
    }
}

/// The exact vault and judgement of a Color Vaults level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum ColorVaultsField {
    /// The number of constraints of the constraint form: 0 an astray hue target, 1 a leaking dark target, 2 a clash.
    static let constraints: Int = 3

    /// The size of every variable's domain: 12, the gate's shift 0 … 11.
    public static let domainSize: Int = 12

    /// The walls of the vault: every parent–child pair and every pair of chambers sharing a parent, as
    /// [lower, higher], sorted (`DriveTree.adjacentPairs()` of ``ColorVaultsLevel/tree``). At most 21 walls.
    ///
    /// Cost: O(chambers²). Deterministic.
    public static func walls(_ level: ColorVaultsLevel) -> [[Int]] {
        var result: [[Int]] = []
        for pair in level.tree.adjacentPairs() { result.append([pair.lower, pair.higher]) }
        return result
    }

    /// Every chamber's hue at `setting`, in chamber order: the source for chamber 0, hue[parent].adding(shift) for
    /// every other chamber (see the file header).
    ///
    /// Cost: O(chambers). Deterministic; never traps.
    public static func hues(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [HueStep] {
        let shifts: [Int] = normalized(level, setting)
        var result: [HueStep] = [HueStep(wrapping: level.source)]
        for chamber in 1..<level.chamberCount {
            result.append(result[level.parents[chamber]].adding(shifts[chamber]))
        }
        return result
    }

    /// Whether light reaches every chamber at `setting`, in chamber order: chamber 0 lit; chamber k lit when its
    /// parent is lit and its hue lies off its filter's arc (`HueStep.isOnArc(from:width:)` false).
    ///
    /// Cost: O(chambers). Deterministic; never traps.
    public static func lit(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [Bool] {
        lights(level, hues(level, setting))
    }

    /// The readout: every chamber (parent, depth, hue, glyph, light, target, holds), every gate (shift, filter, pin)
    /// and the clashing walls.
    ///
    /// Cost: O(chambers²). Deterministic.
    public static func readout(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> VaultReadout {
        let shifts: [Int] = normalized(level, setting)
        let shown: [HueStep] = hues(level, setting)
        let light: [Bool] = lights(level, shown)
        let tree: DriveTree = level.tree
        var chambers: [VaultChamberReadout] = []
        for chamber in 0..<level.chamberCount {
            let target: VaultTarget = level.target(of: chamber)
            let parent: Int? = chamber == 0 ? nil : level.parents[chamber]
            chambers.append(VaultChamberReadout(parent: parent, depth: tree.depth(of: chamber), hue: shown[chamber],
                                                glyph: shown[chamber].glyph, isLit: light[chamber], target: target,
                                                targetHolds: holds(target, hue: shown[chamber], lit: light[chamber])))
        }
        var gates: [VaultGateReadout] = []
        for gate in 1..<level.chamberCount {
            gates.append(VaultGateReadout(chamber: gate, shift: shifts[gate], filterStart: level.filterStarts[gate],
                                          filterWidth: level.filterWidths[gate],
                                          isPinned: level.pinned.contains(gate)))
        }
        return VaultReadout(chambers: chambers, gates: gates, clashes: clashes(level, shown, light))
    }

    /// The verdict on `setting`: ``VaultJudgement/impossible`` on a `certifiedImpossible` level (before the field),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic.
    public static func judge(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> VaultJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the field alone, ignoring `certifiedImpossible`: solved, or unmatched with the astray, the
    /// leaking and the clashing chambers (see the file header).
    ///
    /// Cost: O(chambers²). Deterministic.
    public static func physicalJudge(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> VaultJudgement {
        let shown: [HueStep] = hues(level, setting)
        let light: [Bool] = lights(level, shown)
        var astray: [Int] = []
        var leaks: [Int] = []
        for chamber in 0..<level.chamberCount {
            let target: VaultTarget = level.target(of: chamber)
            guard holds(target, hue: shown[chamber], lit: light[chamber]) == false else { continue }
            if target == .dark {
                leaks.append(chamber)
            } else {
                astray.append(chamber)
            }
        }
        let clashing: [[Int]] = clashes(level, shown, light)
        if astray.isEmpty && leaks.isEmpty && clashing.isEmpty { return .solved }
        return .unmatched(astray: astray, leaks: leaks, clashes: clashing)
    }

    /// The turns the level allows at `setting`: for each turnable gate k in order, (k, +1) then (k, −1) (the moves of
    /// the puzzle contract; 2 per turnable gate, never more than 8).
    ///
    /// Cost: O(chambers · pinned). Deterministic.
    public static func turns(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for gate in level.turnableGates {
            for direction in [1, -1] {
                if let turn = DialTurn(control: gate, direction: direction) { result.append(turn) }
            }
        }
        return result
    }

    /// `setting` with gate `turn.control` stepped by `turn.direction` on the 12-step ring (`RingTurns.stepped`:
    /// 11 + 1 → 0, 0 − 1 → 11). Nil for chamber 0, a control outside the chambers, a pinned gate, a direction other
    /// than ±1, or a setting that does not hold one shift per chamber.
    ///
    /// Cost: O(chambers + pinned). Deterministic; never traps.
    public static func turned(_ level: ColorVaultsLevel, _ setting: VaultSetting, _ turn: DialTurn) -> VaultSetting? {
        guard turn.direction == 1 || turn.direction == -1, turn.control >= 1, turn.control < level.chamberCount,
              setting.shifts.count == level.chamberCount, !level.pinned.contains(turn.control) else { return nil }
        let ring: Int = ColorVaultsLevel.hueSteps
        let shift: Int = RingTurns.wrapped(setting.shifts[turn.control], count: ring)
        var result: VaultSetting = setting
        result.shifts[turn.control] = RingTurns.stepped(shift, direction: turn.direction, count: ring)
        return result
    }

    /// The number of constraints of the constraint form: 3 (0 an astray hue target, 1 a leaking dark target, 2 a
    /// clash). Cost: O(1).
    public static func constraintCount(_ level: ColorVaultsLevel) -> Int {
        constraints
    }

    /// The search variables: the turnable gates in order (``ColorVaultsLevel/turnableGates``).
    /// Cost: O(chambers · pinned). Deterministic.
    public static func variables(_ level: ColorVaultsLevel) -> [Int] {
        level.turnableGates
    }

    /// The full setting whose i-th variable (turnable gate) takes shift `values[i]`, pinned gates at their level
    /// values; nil unless `values` has one entry per variable, each 0 … 11.
    ///
    /// Cost: O(chambers · pinned). Deterministic.
    public static func setting(_ level: ColorVaultsLevel, values: [Int]) -> VaultSetting? {
        let gates: [Int] = variables(level)
        guard values.count == gates.count else { return nil }
        var result: VaultSetting = level.startSetting
        for position in 0..<gates.count {
            let value: Int = values[position]
            guard value >= 0, value < domainSize else { return nil }
            result.shifts[gates[position]] = value
        }
        return result
    }

    /// The smallest constraint the decided chambers violate at search prefix `prefix` (see the file header): 0 a
    /// decided hue target that does not hold, otherwise 1 a decided dark target that is lit, otherwise 2 a wall
    /// between two decided lit chambers of one hue, otherwise nil. On a full prefix nil exactly when the setting
    /// solves (`certifiedImpossible` ignored).
    ///
    /// Cost: O(chambers²). Deterministic; never traps.
    public static func firstViolation(_ level: ColorVaultsLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether the decided chambers at search prefix `prefix` violate constraint `constraint` (0 an astray hue target,
    /// 1 a leaking dark target, 2 a clash; see the file header). False for a constraint outside 0 ..< 3. True for
    /// every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: O(chambers²). Deterministic; never traps.
    public static func violates(_ level: ColorVaultsLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of gate `control`: "g<k>" for every chamber k in 1 … n − 1, pinned included; nil for chamber 0 and
    /// outside the chambers. Cost: O(1). Deterministic.
    public static func gateID(_ level: ColorVaultsLevel, control: Int) -> String? {
        guard control >= 1, control < level.chamberCount else { return nil }
        return "g" + String(control)
    }

    /// The gate of id `id`: "g" followed by a canonical chamber index (no sign, no leading zero, no other character)
    /// in 1 … n − 1; nil for any other text. Exactly the inverse of ``gateID(_:control:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func control(_ level: ColorVaultsLevel, id: String) -> Int? {
        guard id.first == "g" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let gate = CurriculumText.canonicalInteger(digits), gate >= 1, gate < level.chamberCount else {
            return nil
        }
        return gate
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header:
    /// the vault line, every chamber, every gate, the clashes and the ``physicalJudge(_:_:)`` canonical text, each on
    /// its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> String {
        let shown: VaultReadout = readout(level, setting)
        var chambers: [String] = []
        for index in 0..<shown.chambers.count {
            let chamber: VaultChamberReadout = shown.chambers[index]
            var parent: String = "-"
            if let above = chamber.parent { parent = String(above) }
            let light: String = chamber.isLit ? "l" : "d"
            let head: String = "\(index):" + parent + "h\(chamber.hue.rawValue)" + light
            chambers.append(head + targetMark(chamber.target) + holdsMark(chamber.targetHolds))
        }
        var gates: [String] = []
        for gate in shown.gates {
            let body: String = "\(gate.chamber):s\(gate.shift)f\(gate.filterStart)w\(gate.filterWidth)"
            gates.append(body + (gate.isPinned ? "#" : ""))
        }
        var text: String = "vault n\(level.chamberCount) s\(level.source)\n"
        text += "chambers " + chambers.joined(separator: ";") + "\n"
        text += "gates " + gates.joined(separator: ";") + "\n"
        text += "clashes " + VaultJudgement.pairText(shown.clashes) + "\n"
        text += "judgement " + physicalJudge(level, setting).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``turns(_:_:)`` of each setting applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// the level has more than 4,096 settings (4 turnable gates); every setting is reachable, so this is exactly when
    /// the walk would pass 4,096 settings.
    ///
    /// Cost: O(settings · (turns + judgement)), at most 4,096 settings. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: ColorVaultsLevel) -> String? {
        guard level.settingCount <= ColorVaultsLevel.digestLimit else { return nil }
        return ReachableDigest.sha256(from: level.startSetting, limit: ColorVaultsLevel.digestLimit, line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [VaultSetting] = []
            for turn in turns(level, setting) {
                if let moved = turned(level, setting, turn) { next.append(moved) }
            }
            return next
        })
    }

    /// A short text of chamber `chamber` at `setting`, readable without colour: "chamber <i>: " + "outer vault" or
    /// "inside chamber <p>" + ", " + the hue's `HueStep.name` + ", lit" or ", dark" + ", no target", or ", target " +
    /// the target hue's name or "dark" + ", holds" or ", astray" (a hue target) or ", leaks" (a dark target). "" for an
    /// index outside the chambers.
    ///
    /// Cost: O(chambers). Deterministic.
    public static func describe(_ level: ColorVaultsLevel, _ setting: VaultSetting, chamber: Int) -> String {
        guard chamber >= 0, chamber < level.chamberCount else { return "" }
        let shown: [HueStep] = hues(level, setting)
        let light: [Bool] = lights(level, shown)
        let place: String = chamber == 0 ? "outer vault" : "inside chamber \(level.parents[chamber])"
        let head: String = "chamber \(chamber): " + place + ", " + shown[chamber].name
        let state: String = light[chamber] ? ", lit" : ", dark"
        let target: VaultTarget = level.target(of: chamber)
        var tail: String = ", no target"
        switch target {
        case .none:
            break
        case let .hue(step):
            let verdict: String = holds(target, hue: shown[chamber], lit: light[chamber]) == true ? "holds" : "astray"
            tail = ", target " + step.name + ", " + verdict
        case .dark:
            tail = ", target dark, " + (light[chamber] ? "leaks" : "holds")
        }
        return head + state + tail
    }

    /// A short text of gate `gate` at `setting`: "gate <k>: shift <s>, " + "clear glass" (width 0) or "filter of <w>
    /// hues from hue <a>" + ", pinned" or ", turnable". "" for chamber 0 and outside the chambers.
    ///
    /// Cost: O(chambers). Deterministic.
    public static func describe(_ level: ColorVaultsLevel, _ setting: VaultSetting, gate: Int) -> String {
        guard gate >= 1, gate < level.chamberCount else { return "" }
        let shifts: [Int] = normalized(level, setting)
        let width: Int = level.filterWidths[gate]
        var filter: String = "clear glass"
        if width > 0 { filter = "filter of \(width) hues from hue \(level.filterStarts[gate])" }
        let head: String = "gate \(gate): shift \(shifts[gate]), " + filter
        return head + (level.pinned.contains(gate) ? ", pinned" : ", turnable")
    }

    // MARK: Helpers

    /// One shift per chamber: the setting's entry, or the level's start shift where the setting is too short; extra
    /// entries are dropped.
    static func normalized(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> [Int] {
        var shifts: [Int] = level.shifts
        for chamber in 0..<min(shifts.count, setting.shifts.count) { shifts[chamber] = setting.shifts[chamber] }
        return shifts
    }

    /// The light of every chamber given its hues: chamber 0 lit; chamber k lit when its parent is lit and its hue lies
    /// off its filter's arc.
    static func lights(_ level: ColorVaultsLevel, _ hues: [HueStep]) -> [Bool] {
        var result: [Bool] = [true]
        for chamber in 1..<hues.count {
            let start: HueStep = HueStep(wrapping: level.filterStarts[chamber])
            let absorbed: Bool = hues[chamber].isOnArc(from: start, width: level.filterWidths[chamber])
            result.append(result[level.parents[chamber]] && !absorbed)
        }
        return result
    }

    /// Whether `target` holds for a chamber of `hue` and light `lit`: a hue target lit with that hue, a dark target
    /// dark; nil without a target.
    static func holds(_ target: VaultTarget, hue: HueStep, lit: Bool) -> Bool? {
        switch target {
        case .none: return nil
        case let .hue(step): return lit && hue == step
        case .dark: return !lit
        }
    }

    /// The walls whose two chambers are both lit with one hue, as [lower, higher], in wall order.
    static func clashes(_ level: ColorVaultsLevel, _ hues: [HueStep], _ light: [Bool]) -> [[Int]] {
        var result: [[Int]] = []
        for wall in walls(level) where light[wall[0]] && light[wall[1]] && hues[wall[0]] == hues[wall[1]] {
            result.append(wall)
        }
        return result
    }

    /// The readout-hash mark of `target`: "-" none, "h<n>" a hue, "x" dark.
    static func targetMark(_ target: VaultTarget) -> String {
        switch target {
        case .none: return "-"
        case let .hue(step): return "h\(step.rawValue)"
        case .dark: return "x"
        }
    }

    /// The readout-hash mark of whether a target holds: "+" holds, "!" fails, "" without a target.
    static func holdsMark(_ holds: Bool?) -> String {
        guard let value = holds else { return "" }
        return value ? "+" : "!"
    }

    /// The three constraint flags (astray, leak, clash) of the chambers that `prefix` decides (see the file header).
    private static func violations(_ level: ColorVaultsLevel, prefix: [Int]) -> [Bool] {
        let gates: [Int] = variables(level)
        let count: Int = level.chamberCount
        var shifts: [Int] = level.shifts
        var known: [Bool] = Array(repeating: false, count: count)
        for gate in level.pinned where gate >= 0 && gate < count { known[gate] = true }
        for position in 0..<min(prefix.count, gates.count) {
            let value: Int = prefix[position]
            guard value >= 0, value < domainSize else { continue }
            shifts[gates[position]] = value
            known[gates[position]] = true
        }
        var decided: [Bool] = [true]
        for chamber in 1..<count { decided.append(decided[level.parents[chamber]] && known[chamber]) }
        let shown: [HueStep] = hues(level, VaultSetting(shifts: shifts))
        let light: [Bool] = lights(level, shown)
        var flags: [Bool] = [false, false, false]
        for chamber in 0..<count where decided[chamber] {
            let target: VaultTarget = level.target(of: chamber)
            guard holds(target, hue: shown[chamber], lit: light[chamber]) == false else { continue }
            if target == .dark {
                flags[1] = true
            } else {
                flags[0] = true
            }
        }
        for wall in clashes(level, shown, light) where decided[wall[0]] && decided[wall[1]] { flags[2] = true }
        return flags
    }
}
