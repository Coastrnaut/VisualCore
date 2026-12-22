// SpectrumGardenLight — feature R03-G13-01 T-R03G1301-011 (FR-R03G1301-004 … 007, 010, 011; SC-R03G1301-004, 008;
// spec decisions 1 … 5, 7; research S3 … S5, S8; contract
// specs/r03-g13-01-domain-rules-normalized-action-cont/contracts/spectrum-garden-core.md). The exact light of a level
// at a setting: every flower's mix over its panes with the shared `HueStep.adding`, the readout with the shared
// `HueGlyph`, the judgement (the closed marked flowers and the stray unmarked ones), its sound prefix form for
// `ProductSearch` and `RefutationChecker`, the search variables, the dial turns as the shared `DialTurn` stepped with
// `RingTurns.stepped`, the bed ids, the readout hash, the judgement digest (`ReachableDigest`) and short text
// descriptions. CPU integer truth only; the renderer portrays it.
//
// Mix (decision 1; research S3): for each flower, start from hue 0 and, for every pane of the flower in `paneList`
// order, add the lamp's hue and then the pane's transfer with `HueStep.adding`, so every intermediate stays in 0 … 11.
// The flower blooms (is open) exactly when its mix equals its bloom hue. A setting shorter than the lamps reads the
// level's start hue for every missing entry; extra entries are ignored; a hue outside 0 … 11 counts as its value
// mod 12.
//
// Judgement (decisions 4, 5; research S5): `impossible` on a `certifiedImpossible` level, before the mix is read;
// otherwise solved when every marked flower blooms and no unmarked flower blooms, else mismatched(closed: the marked
// flowers that stay closed, stray: the unmarked flowers that bloom), both row-major. `physicalJudge` ignores the flag.
//
// Prefix form (FR-R03G1301-007; plan §Fail-closed paths; research S4): the variables are the turnable lamps in
// row-major order, each domain the 12 hues (the domain index is the hue). `prefix[i]` is the hue of variable i; entries
// past the variable count are ignored and an entry outside 0 … 11 leaves its variable undecided. Pinned lamps are
// always decided. A flower is judged only when all its lamps are decided: constraint 0 refutes a decided marked flower
// that does not bloom, constraint 1 a decided unmarked flower that blooms. Each judged flower reads only decided lamps,
// so every completion repeats the refutation (sound). On a full prefix every flower is judged (each has a pane), so
// `firstViolation` is nil exactly when the setting solves. `certifiedImpossible` is not a constraint.
//
// Turns (decision 3; FR-R03G1301-010): a turn is the shared `DialTurn` (control = the lamp's bed, direction +1 or −1);
// `turns` lists every turnable lamp in row-major order, +1 before −1; `turned` steps the hue with
// `RingTurns.stepped(_:direction:count: 12)` (11 + 1 → 0, 0 − 1 → 11).
//
// Bed ids: "r<row>c<column>", both canonical decimals (no sign, no leading zero; `CurriculumText.canonicalInteger`),
// for every bed of the garden (lamp, flower or soil); beds outside the garden have none.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "garden <rows>x<columns>" + LF + "beds " + every bed in
// row-major order joined by ";" + LF + "panes " + every pane joined by ";" + LF + "judgement " + the physical
// judgement's canonical text + LF. A lamp reads "<bed>:L<hue><p if pinned>", a flower "<bed>:F<bloom>:<mix><m if
// marked><o if open>", soil "<bed>:S", a pane "<lamp>-<flower>:<transfer>". Example (the fixture's start):
// "garden 3x3\nbeds 0:L10;1:F1:0m;2:L2;3:F5:9;…;8:L5p\npanes 0-1:5;0-3:8;2-1:4;…;8-7:3\njudgement mismatched:1,5:\n".
//
// Digest: `ReachableDigest` from the start setting, successors the ``SpectrumGardenLight/turns(_:)`` applied in
// order, one line per setting "<line> <judge canonicalText>" + LF; nil above 4,096 settings (more than 3 turnable
// lamps; every setting is reachable, so the reachable and the possible settings agree).

import VisualCoreMath
import VisualCoreSimulation

/// What a bed of the garden is.
///
/// Cost: O(1). Deterministic.
public enum GardenBedRole: String, Sendable, Hashable {
    /// A lamp: shines one hue, turnable unless pinned.
    case lamp
    /// A flower: sums the light of its panes and blooms when the mix equals its bloom hue.
    case flower
    /// Plain soil: neither lamp nor flower.
    case soil
}

/// What one bed of the garden shows.
///
/// Lamp fields (`hue`, `hueGlyph`, `isPinned`) are nil or false on flowers and soil; flower fields (`bloom`,
/// `bloomGlyph`, `mix`, `mixGlyph`, `isMarked`, `isOpen`) are nil or false on lamps and soil. Cost: O(1) per member.
/// Deterministic.
public struct GardenBedReadout: Sendable, Hashable {
    /// The bed (row-major index of the garden).
    public let bed: Int
    /// The bed's role.
    public let role: GardenBedRole
    /// The lamp's hue, 0 … 11 for settings of the level; nil for a flower or soil.
    public let hue: Int?
    /// The colour-free glyph of the lamp's hue (`HueStep.glyph`); nil for a flower, soil or a hue outside 0 … 11.
    public let hueGlyph: HueGlyph?
    /// Whether the lamp is pinned (never turns). False for a flower or soil.
    public let isPinned: Bool
    /// The flower's bloom hue, 0 … 11; nil for a lamp or soil.
    public let bloom: Int?
    /// The glyph of the bloom hue; nil for a lamp or soil.
    public let bloomGlyph: HueGlyph?
    /// The flower's mix, 0 … 11; nil for a lamp or soil.
    public let mix: Int?
    /// The glyph of the mix; nil for a lamp or soil.
    public let mixGlyph: HueGlyph?
    /// Whether the flower is marked (must bloom). False for a lamp or soil.
    public let isMarked: Bool
    /// Whether the flower blooms (its mix equals its bloom hue). False for a lamp or soil.
    public let isOpen: Bool

    /// The readout of `bed`, unchecked. Cost: O(1).
    public init(bed: Int, role: GardenBedRole, hue: Int?, hueGlyph: HueGlyph?, isPinned: Bool, bloom: Int?,
                bloomGlyph: HueGlyph?, mix: Int?, mixGlyph: HueGlyph?, isMarked: Bool, isOpen: Bool) {
        self.bed = bed
        self.role = role
        self.hue = hue
        self.hueGlyph = hueGlyph
        self.isPinned = isPinned
        self.bloom = bloom
        self.bloomGlyph = bloomGlyph
        self.mix = mix
        self.mixGlyph = mixGlyph
        self.isMarked = isMarked
        self.isOpen = isOpen
    }
}

/// What one pane shows: the lamp and the flower it joins and its transfer.
///
/// Cost: O(1) per member. Deterministic.
public struct GardenPaneReadout: Sendable, Hashable {
    /// The lamp bed.
    public let lamp: Int
    /// The flower bed (orthogonally adjacent to the lamp).
    public let flower: Int
    /// The transfer δ, 0 … 11: the lamp's hue h reaches the flower as h + δ (mod 12).
    public let transfer: Int

    /// The readout of a pane, unchecked. Cost: O(1).
    public init(lamp: Int, flower: Int, transfer: Int) {
        self.lamp = lamp
        self.flower = flower
        self.transfer = transfer
    }
}

/// What the garden shows at a setting: every bed and every pane.
///
/// Cost: O(1) per member. Deterministic.
public struct GardenReadout: Sendable, Equatable {
    /// Every bed of the garden in row-major order: rows · columns entries.
    public let beds: [GardenBedReadout]
    /// Every pane in `paneList` order.
    public let panes: [GardenPaneReadout]

    /// The readout of `beds` and `panes`, unchecked. Cost: O(1).
    public init(beds: [GardenBedReadout], panes: [GardenPaneReadout]) {
        self.beds = beds
        self.panes = panes
    }
}

/// The verdict on a setting: solved, the wrong flowers, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum GardenJudgement: Sendable, Hashable {
    /// Every marked flower blooms and every unmarked flower stays closed.
    case solved
    /// `closed`: the marked flowers that stay closed; `stray`: the unmarked flowers that bloom; both row-major, not
    /// both empty.
    case mismatched(closed: [Int], stray: [Int])
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "impossible" or "mismatched:" + the closed flowers joined by "," + ":" + the stray
    /// flowers joined by "," (an empty list is empty text, for example "mismatched:1,5:"). Cost: O(flowers).
    /// Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved: return "solved"
        case let .mismatched(closed, stray):
            return "mismatched:" + CurriculumText.joined(closed) + ":" + CurriculumText.joined(stray)
        case .impossible: return "impossible"
        }
    }
}

/// The exact light and judgement of a Spectrum Garden level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum SpectrumGardenLight {
    /// The most settings the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096
    /// The number of constraints of the prefix form: 0 a marked flower closed, 1 an unmarked flower open.
    static let constraints: Int = 2

    /// The size of every variable's domain: the 12 hues 0 … 11 (`HueStep.count`); a prefix entry is the hue itself.
    public static let domainSize: Int = HueStep.count

    /// The mix of `flower` at `setting` (see the file header): the sum on the ring of (lamp hue + pane transfer) over
    /// the flower's panes, 0 … 11; nil when `flower` is not a flower bed of the level.
    ///
    /// Cost: O(panes · lamps). Deterministic.
    public static func mix(_ level: SpectrumGardenLevel, _ setting: GardenSetting, flower: Int) -> Int? {
        guard let index = level.flowers.firstIndex(of: flower) else { return nil }
        return mixes(level, setting)[index]
    }

    /// The flowers that bloom at `setting` (mix equal to the bloom hue), ascending (row-major).
    ///
    /// Cost: O(panes · lamps). Deterministic.
    public static func openFlowers(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> [Int] {
        let all: [Int] = mixes(level, setting)
        var result: [Int] = []
        for index in 0..<level.flowers.count where all[index] == level.blooms[index] {
            result.append(level.flowers[index])
        }
        return result
    }

    /// The readout: every bed of the garden in row-major order (role; a lamp's hue, glyph and pin; a flower's bloom
    /// hue, mix, both glyphs, mark and open state) and every pane in `paneList` order (lamp, flower, transfer).
    ///
    /// Cost: O(beds · (lamps + flowers) + panes · lamps). Deterministic.
    public static func readout(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> GardenReadout {
        let all: [Int] = mixes(level, setting)
        var beds: [GardenBedReadout] = []
        beds.reserveCapacity(level.rows * level.columns)
        for bed in 0..<(level.rows * level.columns) {
            if let lampIndex = level.lamps.firstIndex(of: bed) {
                let value: Int = hue(level, setting, lampIndex: lampIndex)
                beds.append(GardenBedReadout(bed: bed, role: .lamp, hue: value, hueGlyph: HueStep(value)?.glyph,
                                             isPinned: level.pinned.contains(bed), bloom: nil, bloomGlyph: nil,
                                             mix: nil, mixGlyph: nil, isMarked: false, isOpen: false))
            } else if let flowerIndex = level.flowers.firstIndex(of: bed) {
                let bloom: Int = level.blooms[flowerIndex]
                let mixed: Int = all[flowerIndex]
                beds.append(GardenBedReadout(bed: bed, role: .flower, hue: nil, hueGlyph: nil, isPinned: false,
                                             bloom: bloom, bloomGlyph: HueStep(bloom)?.glyph, mix: mixed,
                                             mixGlyph: HueStep(mixed)?.glyph, isMarked: level.pattern.contains(bed),
                                             isOpen: mixed == bloom))
            } else {
                beds.append(GardenBedReadout(bed: bed, role: .soil, hue: nil, hueGlyph: nil, isPinned: false,
                                             bloom: nil, bloomGlyph: nil, mix: nil, mixGlyph: nil, isMarked: false,
                                             isOpen: false))
            }
        }
        var panes: [GardenPaneReadout] = []
        for (paneIndex, pair) in paneEnds(level).enumerated() {
            panes.append(GardenPaneReadout(lamp: level.lamps[pair.lamp], flower: level.flowers[pair.flower],
                                           transfer: level.panes[paneIndex]))
        }
        return GardenReadout(beds: beds, panes: panes)
    }

    /// The verdict on `setting`: ``GardenJudgement/impossible`` on a `certifiedImpossible` level (before the mix is
    /// read), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic.
    public static func judge(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> GardenJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the mix alone, ignoring `certifiedImpossible`: solved, or mismatched with the closed marked
    /// flowers and the stray unmarked flowers (both row-major).
    ///
    /// Cost: O(panes · lamps + flowers · pattern). Deterministic.
    public static func physicalJudge(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> GardenJudgement {
        let all: [Int] = mixes(level, setting)
        var closed: [Int] = []
        var stray: [Int] = []
        for index in 0..<level.flowers.count {
            let flower: Int = level.flowers[index]
            let open: Bool = all[index] == level.blooms[index]
            let marked: Bool = level.pattern.contains(flower)
            if marked && !open { closed.append(flower) }
            if !marked && open { stray.append(flower) }
        }
        if closed.isEmpty && stray.isEmpty { return .solved }
        return .mismatched(closed: closed, stray: stray)
    }

    /// The turns the level allows, in every setting: each turnable lamp in row-major order, +1 before −1 (the moves of
    /// the puzzle contract; 2 … 10 turns for a checked level).
    ///
    /// Cost: O(lamps · pinned). Deterministic.
    public static func turns(_ level: SpectrumGardenLevel) -> [DialTurn] {
        var result: [DialTurn] = []
        for lamp in level.turnableLamps {
            if let up = DialTurn(control: lamp, direction: 1) { result.append(up) }
            if let down = DialTurn(control: lamp, direction: -1) { result.append(down) }
        }
        return result
    }

    /// `setting` with the hue of lamp `turn.control` stepped by `turn.direction` on the 12-step ring
    /// (`RingTurns.stepped`: 11 + 1 → 0, 0 − 1 → 11); nil unless the control is a turnable lamp of the level, the
    /// direction is +1 or −1 and the setting holds one hue per lamp.
    ///
    /// Cost: O(lamps + pinned). Deterministic; never traps.
    public static func turned(_ level: SpectrumGardenLevel, _ setting: GardenSetting,
                              _ turn: DialTurn) -> GardenSetting? {
        guard turn.direction == 1 || turn.direction == -1, setting.hues.count == level.lamps.count,
              let index = level.lamps.firstIndex(of: turn.control), !level.pinned.contains(turn.control) else {
            return nil
        }
        var result: GardenSetting = setting
        result.hues[index] = RingTurns.stepped(setting.hues[index], direction: turn.direction, count: HueStep.count)
        return result
    }

    /// The number of constraints of the prefix form: 2 (0 a decided marked flower closed, 1 a decided unmarked flower
    /// open). Cost: O(1).
    public static func constraintCount(_ level: SpectrumGardenLevel) -> Int {
        constraints
    }

    /// The search variables: the turnable lamps in row-major order (``SpectrumGardenLevel/turnableLamps``).
    /// Cost: O(lamps · pinned). Deterministic.
    public static func variables(_ level: SpectrumGardenLevel) -> [Int] {
        level.turnableLamps
    }

    /// The full setting whose i-th variable takes hue `values[i]`, pinned lamps at their level hue; nil unless
    /// `values` has one entry per variable, each 0 … 11.
    ///
    /// Cost: O(lamps · pinned). Deterministic.
    public static func setting(_ level: SpectrumGardenLevel, values: [Int]) -> GardenSetting? {
        let lamps: [Int] = variables(level)
        guard values.count == lamps.count else { return nil }
        var result: GardenSetting = level.startSetting
        for position in 0..<lamps.count {
            guard values[position] >= 0, values[position] < domainSize,
                  let index = level.lamps.firstIndex(of: lamps[position]) else { return nil }
            result.hues[index] = values[position]
        }
        return result
    }

    /// The lowest constraint violated at search prefix `prefix` (see the file header): 0 when a decided marked flower
    /// stays closed, otherwise 1 when a decided unmarked flower blooms, otherwise nil. On a full prefix nil exactly
    /// when the setting solves (`certifiedImpossible` ignored).
    ///
    /// Cost: O(panes · lamps). Deterministic; never traps.
    public static func firstViolation(_ level: SpectrumGardenLevel, prefix: [Int]) -> Int? {
        let found: (closed: Bool, stray: Bool) = violations(level, prefix: prefix)
        if found.closed { return 0 }
        if found.stray { return 1 }
        return nil
    }

    /// Whether constraint `constraint` fails at search prefix `prefix`: 0 a decided marked flower closed, 1 a decided
    /// unmarked flower open (see the file header). False for a constraint outside 0 ..< 2. True for every constraint
    /// ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: O(panes · lamps). Deterministic; never traps.
    public static func violates(_ level: SpectrumGardenLevel, prefix: [Int], constraint: Int) -> Bool {
        switch constraint {
        case 0: return violations(level, prefix: prefix).closed
        case 1: return violations(level, prefix: prefix).stray
        default: return false
        }
    }

    /// The id of `bed`: "r<row>c<column>" (for example "r0c1") for every bed of the garden (lamp, flower or soil);
    /// nil outside the garden. Cost: O(1). Deterministic.
    public static func bedID(_ level: SpectrumGardenLevel, bed: Int) -> String? {
        let grid: CellGrid = level.grid
        guard grid.contains(bed) else { return nil }
        return "r\(grid.row(of: bed))c\(grid.column(of: bed))"
    }

    /// The bed of id `id`: "r" + a canonical row + "c" + a canonical column (no sign, no leading zero, no other
    /// character); nil for any other text or a bed outside the garden. Exactly the inverse of ``bedID(_:bed:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func bed(_ level: SpectrumGardenLevel, id: String) -> Int? {
        guard id.hasPrefix("r"), let separator = id.firstIndex(of: "c") else { return nil }
        let rowText: Substring = id[id.index(after: id.startIndex)..<separator]
        let columnText: Substring = id[id.index(after: separator)...]
        guard let row = CurriculumText.canonicalInteger(rowText),
              let column = CurriculumText.canonicalInteger(columnText),
              let bed = level.grid.index(row: row, column: column) else { return nil }
        return bed
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header:
    /// "garden <rows>x<columns>" + LF + "beds " + each bed ("<bed>:L<hue><p>", "<bed>:F<bloom>:<mix><m><o>" or
    /// "<bed>:S") joined by ";" + LF + "panes " + each pane "<lamp>-<flower>:<transfer>" joined by ";" + LF +
    /// "judgement " + the ``physicalJudge(_:_:)`` canonical text + LF.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> String {
        let shown: GardenReadout = readout(level, setting)
        var beds: [String] = []
        for item in shown.beds {
            switch item.role {
            case .lamp:
                beds.append("\(item.bed):L\(item.hue ?? 0)" + (item.isPinned ? "p" : ""))
            case .flower:
                beds.append("\(item.bed):F\(item.bloom ?? 0):\(item.mix ?? 0)" + (item.isMarked ? "m" : "")
                            + (item.isOpen ? "o" : ""))
            case .soil:
                beds.append("\(item.bed):S")
            }
        }
        var panes: [String] = []
        for pane in shown.panes { panes.append("\(pane.lamp)-\(pane.flower):\(pane.transfer)") }
        let text: String = "garden \(level.rows)x\(level.columns)\nbeds " + beds.joined(separator: ";")
            + "\npanes " + panes.joined(separator: ";") + "\njudgement "
            + physicalJudge(level, setting).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``turns(_:)`` applied in order): "<line> <judge canonicalText>" + LF. Nil when the level has
    /// more than 4,096 settings (more than 3 turnable lamps); every setting is reachable, so this is exactly when the
    /// walk would pass 4,096 settings.
    ///
    /// Cost: O(settings · (turns + judgement)), at most 4,096 settings. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: SpectrumGardenLevel) -> String? {
        guard level.settingCount <= digestLimit else { return nil }
        let moves: [DialTurn] = turns(level)
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [GardenSetting] = []
            for turn in moves {
                if let moved = turned(level, setting, turn) { next.append(moved) }
            }
            return next
        })
    }

    /// A short text of `bed` at `setting`, readable without colour. A lamp: "<id>: lamp, " + the hue's `HueStep.name`
    /// (for example "hue 10 (diamond, two marks)"; "hue <h>" outside 0 … 11) + ", pinned" or ", turnable". A flower:
    /// "<id>: flower, must bloom" or ", must stay closed" + ", bloom " + the bloom hue's name + ", mix " + the mix's
    /// name + ", open" or ", closed". Soil: "<id>: soil". "" for a bed outside the garden.
    ///
    /// Cost: as ``mix(_:_:flower:)``. Deterministic.
    public static func describe(_ level: SpectrumGardenLevel, _ setting: GardenSetting, bed: Int) -> String {
        guard let id = bedID(level, bed: bed) else { return "" }
        if let lampIndex = level.lamps.firstIndex(of: bed) {
            let value: Int = hue(level, setting, lampIndex: lampIndex)
            return id + ": lamp, " + name(value) + (level.pinned.contains(bed) ? ", pinned" : ", turnable")
        }
        if let flowerIndex = level.flowers.firstIndex(of: bed) {
            let bloom: Int = level.blooms[flowerIndex]
            let mixed: Int = mixes(level, setting)[flowerIndex]
            let mark: String = level.pattern.contains(bed) ? "must bloom" : "must stay closed"
            let state: String = mixed == bloom ? ", open" : ", closed"
            let text: String = id + ": flower, " + mark + ", bloom " + name(bloom)
            return text + ", mix " + name(mixed) + state
        }
        return id + ": soil"
    }

    // MARK: Helpers

    /// `HueStep.name` of `value` ("hue 4 (triangle, two marks)"), or "hue <value>" outside 0 … 11. Cost: O(1).
    static func name(_ value: Int) -> String {
        guard let step = HueStep(value) else { return "hue \(value)" }
        return step.name
    }

    /// The hue of lamp `lampIndex` (``SpectrumGardenLevel/lamps`` order) at `setting`: the setting's entry, or the
    /// level's start hue when the setting is too short.
    static func hue(_ level: SpectrumGardenLevel, _ setting: GardenSetting, lampIndex: Int) -> Int {
        lampIndex < setting.hues.count ? setting.hues[lampIndex] : level.lampHues[lampIndex]
    }

    /// Each pane's lamp index (``SpectrumGardenLevel/lamps`` order) and flower index (``SpectrumGardenLevel/flowers``
    /// order), in `paneList` order.
    static func paneEnds(_ level: SpectrumGardenLevel) -> [(lamp: Int, flower: Int)] {
        var result: [(lamp: Int, flower: Int)] = []
        for pair in level.paneList {
            if let lamp = level.lamps.firstIndex(of: pair.first),
               let flower = level.flowers.firstIndex(of: pair.second) {
                result.append((lamp, flower))
            } else if let lamp = level.lamps.firstIndex(of: pair.second),
                      let flower = level.flowers.firstIndex(of: pair.first) {
                result.append((lamp, flower))
            }
        }
        return result
    }

    /// Every flower's mix at `setting`, in ``SpectrumGardenLevel/flowers`` order: per pane in `paneList` order, the
    /// flower's running `HueStep` adds the lamp's hue and then the pane's transfer.
    static func mixes(_ level: SpectrumGardenLevel, _ setting: GardenSetting) -> [Int] {
        var totals: [HueStep] = Array(repeating: HueStep(wrapping: 0), count: level.flowers.count)
        for (paneIndex, pair) in paneEnds(level).enumerated() {
            let lit: HueStep = totals[pair.flower].adding(hue(level, setting, lampIndex: pair.lamp))
            totals[pair.flower] = lit.adding(level.panes[paneIndex])
        }
        var result: [Int] = []
        for total in totals { result.append(total.rawValue) }
        return result
    }

    /// The two constraints at search prefix `prefix`: whether a decided marked flower stays closed and whether a
    /// decided unmarked flower blooms (a flower is decided when all its lamps are pinned or set by the prefix).
    private static func violations(_ level: SpectrumGardenLevel, prefix: [Int]) -> (closed: Bool, stray: Bool) {
        var decided: [Int?] = Array(repeating: nil, count: level.lamps.count)
        for index in 0..<level.lamps.count where level.pinned.contains(level.lamps[index]) {
            decided[index] = level.lampHues[index]
        }
        let lamps: [Int] = variables(level)
        for position in 0..<min(prefix.count, lamps.count)
            where prefix[position] >= 0 && prefix[position] < domainSize {
            if let index = level.lamps.firstIndex(of: lamps[position]) { decided[index] = prefix[position] }
        }
        var totals: [HueStep] = Array(repeating: HueStep(wrapping: 0), count: level.flowers.count)
        var judged: [Bool] = Array(repeating: true, count: level.flowers.count)
        for (paneIndex, pair) in paneEnds(level).enumerated() {
            guard let value = decided[pair.lamp] else {
                judged[pair.flower] = false
                continue
            }
            totals[pair.flower] = totals[pair.flower].adding(value).adding(level.panes[paneIndex])
        }
        var closed: Bool = false
        var stray: Bool = false
        for index in 0..<level.flowers.count where judged[index] {
            let blooms: Bool = totals[index].rawValue == level.blooms[index]
            let marked: Bool = level.pattern.contains(level.flowers[index])
            if marked && !blooms { closed = true }
            if !marked && blooms { stray = true }
        }
        return (closed, stray)
    }
}
