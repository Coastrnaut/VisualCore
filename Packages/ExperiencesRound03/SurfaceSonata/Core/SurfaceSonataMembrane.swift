// SurfaceSonataMembrane — feature R03-G14-01 T-R03G1401-011 (FR-R03G1401-004 … 007, 010, 011; SC-R03G1401-004, 008;
// spec decisions 1 … 5, 7; research S3 … S5, S8, S9; contract
// specs/r03-g14-01-domain-rules-normalized-action-cont/contracts/surface-sonata-core.md). The exact membrane of a level
// at a setting: the heights summed by the shared `CyclicProfile.harmonicSum` over the shared 24-step cosine table,
// every bead's roll by the shared `CyclicProfile.descent`, the readout, the judgement (teetering, outside and colliding
// beads), its constraint form for `ProductSearch` and `RefutationChecker`, the search variables, the dial turns as the
// shared `DialTurn` (frequency steps stopping at 1 and 4, phase steps through `RingTurns.stepped`), the dial ids, the
// readout hash, the judgement digest (`ReachableDigest`) and short text descriptions. CPU integer truth only; the
// renderer portrays it.
//
// Heights (decision 1; research S3): sample x of the membrane is Σ amplitude · C[(frequency · x + 2 · phase) mod 24]
// over the patches in order, C = `CyclicProfile.cosineTable(steps: 24, scale: 16)` (the phase is in twelfths of a
// turn and the table in 24ths, hence the offset 2 · phase). A setting shorter than the patches reads the level's start
// value for every missing entry; extra entries are ignored. For a setting of the level every height lies in
// −256 … 256; an unchecked setting whose sum overflows gives 24 zeros instead of trapping.
//
// Roll (decisions 2, 3): bead b's roll is `CyclicProfile.descent(heights, from: beads[b])`: the steepest strictly lower
// neighbour, a rest when neither neighbour is strictly lower, a teeter when both are lower by the same amount.
//
// Judgement (decisions 4, 5; research S5): `impossible` on a `certifiedImpossible` level, before the roll; otherwise
// solved when no bead teeters, every bead rests in its cradle and no two beads rest on one sample, else
// unsettled(teetering:, outside:, colliding:): the teetering beads (listed only there), the other beads resting outside
// their cradles, and the non-teetering beads that share a rest with another non-teetering bead (inside or outside
// their cradles). All three lists in bead order. `physicalJudge` ignores the flag.
//
// Constraint form (FR-R03G1401-007; research S4): the variables are the turnable patches in order, each domain the 48
// values 12 · (frequency − 1) + phase. Every height depends on every patch, so a prefix shorter than the variable
// count, or one holding a value outside 0 … 47 among its first variable-count entries, is never refuted; entries past
// the variable count are ignored. A full prefix is judged exactly by the physical judgement: constraint 0 a teetering
// bead, 1 a bead outside its cradle, 2 a collision; `firstViolation` reports the smallest and is nil exactly when the
// setting solves. `certifiedImpossible` is not a constraint.
//
// Turns (research S9; FR-R03G1401-010): control 2k is patch k's frequency dial and 2k + 1 its phase dial. `turns`
// lists, for each turnable patch in order, frequency +1, frequency −1, phase +1, phase −1, leaving out a frequency turn
// past 1 or 4. `turned` refuses (nil) exactly what play refuses on the setting: an unknown or pinned patch, a
// direction other than ±1, a frequency stop.
//
// Dial ids: "f<k>" and "p<k>" for every patch k of the level (pinned included), k a canonical decimal (no sign, no
// leading zero; `CurriculumText.canonicalInteger`).
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "membrane 24" + LF + "heights " + the 24 heights joined by
// "," + LF + "patches " + every patch "<k>:a<amplitude>f<frequency>p<phase>" (+ "#" when pinned) joined by ";" + LF +
// "beads " + every bead "<b>:<path joined by '>'>:c<cradle start>+<cradle length>" (+ "t" when it teeters, "i" when it
// rests in its cradle, "x" when it collides) joined by ";" + LF + "judgement " + the physical judgement's canonical
// text + LF. Example (the fixture's start): "membrane 24\nheights 72,12,-40,…,80,100\npatches
// 0:a2f4p2;1:a1f1p3;2:a4f2p1#\nbeads 0:7:c8+4;1:14>15:c13+4i;2:20>19:c17+3i\njudgement unsettled::0:\n".
//
// Digest: `ReachableDigest` from the start setting, successors the ``SurfaceSonataMembrane/turns(_:_:)`` of each
// setting applied in order, one line per setting "<line> <judge canonicalText>" + LF; nil above 4,096 settings (more
// than 2 turnable patches; every setting is reachable, so the reachable and the possible settings agree).

import VisualCoreMath
import VisualCoreSimulation

/// What one patch shows at a setting.
///
/// Cost: O(1) per member. Deterministic.
public struct SonataPatchReadout: Sendable, Hashable {
    /// The patch's amplitude, 1 … 4 (fixed by the level).
    public let amplitude: Int
    /// The patch's frequency at the setting, 1 … 4 for settings of the level.
    public let frequency: Int
    /// The patch's phase at the setting, 0 … 11 for settings of the level.
    public let phase: Int
    /// Whether the patch is pinned (never turns).
    public let isPinned: Bool

    /// The readout of a patch, unchecked. Cost: O(1).
    public init(amplitude: Int, frequency: Int, phase: Int, isPinned: Bool) {
        self.amplitude = amplitude
        self.frequency = frequency
        self.phase = phase
        self.isPinned = isPinned
    }
}

/// What one bead shows at a setting: where it starts, how it rolls, where it stops and how it is judged.
///
/// Cost: O(1) per member. Deterministic.
public struct SonataBeadReadout: Sendable, Hashable {
    /// The bead's start sample, 0 … 23.
    public let start: Int
    /// The descent: the start first, then every sample the bead moves to; 1 … 24 entries.
    public let path: [Int]
    /// Where the bead stops (`path.last`): its rest, or the crest it teeters on.
    public let rest: Int
    /// The first sample of the bead's cradle, 0 … 23.
    public let cradleStart: Int
    /// The cradle's length, 1 … 6 samples.
    public let cradleLength: Int
    /// Whether the bead teeters (both neighbours lower by the same amount).
    public let teeters: Bool
    /// Whether the bead rests in its cradle (false for a teetering bead, which does not rest).
    public let inCradle: Bool
    /// Whether the bead collides: it does not teeter and another non-teetering bead rests on its sample.
    public let colliding: Bool

    /// The readout of a bead, unchecked. Cost: O(path).
    public init(start: Int, path: [Int], rest: Int, cradleStart: Int, cradleLength: Int, teeters: Bool,
                inCradle: Bool, colliding: Bool) {
        self.start = start
        self.path = path
        self.rest = rest
        self.cradleStart = cradleStart
        self.cradleLength = cradleLength
        self.teeters = teeters
        self.inCradle = inCradle
        self.colliding = colliding
    }
}

/// What the membrane shows at a setting: every height, every patch and every bead.
///
/// Cost: O(1) per member. Deterministic.
public struct SonataReadout: Sendable, Equatable {
    /// The 24 heights, sample 0 first.
    public let heights: [Int]
    /// Every patch in patch order.
    public let patches: [SonataPatchReadout]
    /// Every bead in bead order.
    public let beads: [SonataBeadReadout]

    /// The readout of `heights`, `patches` and `beads`, unchecked. Cost: O(1).
    public init(heights: [Int], patches: [SonataPatchReadout], beads: [SonataBeadReadout]) {
        self.heights = heights
        self.patches = patches
        self.beads = beads
    }
}

/// The verdict on a setting: solved, the wrong beads, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum SonataJudgement: Sendable, Hashable {
    /// No bead teeters, every bead rests in its cradle and no two beads rest on one sample.
    case solved
    /// `teetering`: the beads that teeter; `outside`: the other beads resting outside their cradles; `colliding`: the
    /// non-teetering beads sharing a rest with another non-teetering bead. Each in bead order, not all empty.
    case unsettled(teetering: [Int], outside: [Int], colliding: [Int])
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "impossible" or "unsettled:" + the teetering beads joined by "," + ":" + the
    /// outside beads + ":" + the colliding beads (an empty list is empty text, for example "unsettled::0:").
    /// Cost: O(beads). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .unsettled(teetering, outside, colliding):
            let first: String = "unsettled:" + CurriculumText.joined(teetering)
            let second: String = ":" + CurriculumText.joined(outside)
            return first + second + ":" + CurriculumText.joined(colliding)
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact membrane, rolls and judgement of a Surface Sonata level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum SurfaceSonataMembrane {
    /// The most settings the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096
    /// The number of constraints of the constraint form: 0 a teeter, 1 a bead outside, 2 a collision.
    static let constraints: Int = 3

    /// The shared 24-step cosine table at scale 16 (`CyclicProfile.cosineTable(steps: 24, scale: 16)`): 16, 15, 14,
    /// 11, 8, 4, 0, −4, −8, −11, −14, −15, −16, … Cost: computed once. Deterministic.
    public static let table: [Int] = {
        guard let values = CyclicProfile.cosineTable(steps: SurfaceSonataLevel.samples, scale: 16) else {
            preconditionFailure("24 steps at scale 16 lie inside the table ranges")
        }
        return values
    }()

    /// The size of every variable's domain: 48, the value 12 · (frequency − 1) + phase for frequency 1 … 4 and
    /// phase 0 … 11.
    public static let domainSize: Int = 48

    /// The 24 heights at `setting` (see the file header): `CyclicProfile.harmonicSum` of the amplitudes, frequencies
    /// and offsets 2 · phase over ``table``; 24 zeros when an unchecked setting overflows.
    ///
    /// Cost: O(24 · patches). Deterministic; never traps.
    public static func heights(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> [Int] {
        let dials: (frequencies: [Int], phases: [Int]) = normalized(level, setting)
        var offsets: [Int] = []
        for phase in dials.phases {
            let doubled: (partialValue: Int, overflow: Bool) = phase.multipliedReportingOverflow(by: 2)
            offsets.append(doubled.overflow ? 0 : doubled.partialValue)
        }
        let summed: [Int]? = CyclicProfile.harmonicSum(table: table, amplitudes: level.amplitudes,
                                                       frequencies: dials.frequencies, offsets: offsets)
        return summed ?? Array(repeating: 0, count: SurfaceSonataLevel.samples)
    }

    /// Every bead's roll at `setting`, in bead order: `CyclicProfile.descent(heights, from: bead)`.
    ///
    /// Cost: O(24 · (patches + beads)). Deterministic.
    public static func rolls(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> [CyclicDescent] {
        descents(level, heights(level, setting))
    }

    /// The readout: the 24 heights, every patch (amplitude, frequency, phase, pin) and every bead (start, path, rest,
    /// cradle, teeters, inCradle, colliding).
    ///
    /// Cost: O(24 · (patches + beads) + beads²). Deterministic.
    public static func readout(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> SonataReadout {
        let values: [Int] = heights(level, setting)
        let dials: (frequencies: [Int], phases: [Int]) = normalized(level, setting)
        var patches: [SonataPatchReadout] = []
        for patch in 0..<level.amplitudes.count {
            patches.append(SonataPatchReadout(amplitude: level.amplitudes[patch],
                                              frequency: dials.frequencies[patch], phase: dials.phases[patch],
                                              isPinned: level.pinned.contains(patch)))
        }
        let all: [CyclicDescent] = descents(level, values)
        let colliding: [Int] = collisions(all)
        var beads: [SonataBeadReadout] = []
        for bead in 0..<all.count {
            let roll: CyclicDescent = all[bead]
            let resting: Bool = !roll.teeters && level.inCradle(bead: bead, sample: roll.rest)
            beads.append(SonataBeadReadout(start: level.beads[bead], path: roll.path, rest: roll.rest,
                                           cradleStart: level.cradleStarts[bead],
                                           cradleLength: level.cradleLengths[bead], teeters: roll.teeters,
                                           inCradle: resting, colliding: colliding.contains(bead)))
        }
        return SonataReadout(heights: values, patches: patches, beads: beads)
    }

    /// The verdict on `setting`: ``SonataJudgement/impossible`` on a `certifiedImpossible` level (before the roll),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic.
    public static func judge(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> SonataJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the roll alone, ignoring `certifiedImpossible`: solved, or unsettled with the teetering, the
    /// outside and the colliding beads (see the file header).
    ///
    /// Cost: O(24 · (patches + beads) + beads²). Deterministic.
    public static func physicalJudge(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> SonataJudgement {
        let all: [CyclicDescent] = rolls(level, setting)
        var teetering: [Int] = []
        var outside: [Int] = []
        for bead in 0..<all.count {
            if all[bead].teeters {
                teetering.append(bead)
            } else if !level.inCradle(bead: bead, sample: all[bead].rest) {
                outside.append(bead)
            }
        }
        let colliding: [Int] = collisions(all)
        if teetering.isEmpty && outside.isEmpty && colliding.isEmpty { return .solved }
        return .unsettled(teetering: teetering, outside: outside, colliding: colliding)
    }

    /// The turns the level allows at `setting`: for each turnable patch k in order, (2k, +1), (2k, −1), (2k + 1, +1),
    /// (2k + 1, −1), leaving out a frequency turn past 1 or 4 (the moves of the puzzle contract; 3 or 4 turns per
    /// turnable patch).
    ///
    /// Cost: O(patches · pinned). Deterministic.
    public static func turns(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> [DialTurn] {
        let dials: (frequencies: [Int], phases: [Int]) = normalized(level, setting)
        var result: [DialTurn] = []
        for patch in level.turnablePatches {
            for direction in [1, -1] where stepsFrequency(dials.frequencies[patch], direction: direction) != nil {
                if let turn = DialTurn(control: 2 * patch, direction: direction) { result.append(turn) }
            }
            for direction in [1, -1] {
                if let turn = DialTurn(control: 2 * patch + 1, direction: direction) { result.append(turn) }
            }
        }
        return result
    }

    /// `setting` with dial `turn.control` stepped by `turn.direction`: a frequency dial (even control) by ±1 within
    /// 1 … 4, a phase dial (odd control) on the 12-step ring (`RingTurns.stepped`: 11 + 1 → 0, 0 − 1 → 11). Nil for a
    /// control outside 0 ..< 2 · patches, a pinned patch, a direction other than ±1, a frequency turn past 1 or 4, or a
    /// setting that does not hold one frequency and one phase per patch.
    ///
    /// Cost: O(patches + pinned). Deterministic; never traps.
    public static func turned(_ level: SurfaceSonataLevel, _ setting: SonataSetting,
                              _ turn: DialTurn) -> SonataSetting? {
        let count: Int = level.amplitudes.count
        guard turn.direction == 1 || turn.direction == -1, turn.control >= 0, turn.control < 2 * count,
              setting.frequencies.count == count, setting.phases.count == count else { return nil }
        let patch: Int = turn.control / 2
        guard !level.pinned.contains(patch) else { return nil }
        var result: SonataSetting = setting
        if turn.control % 2 == 0 {
            guard let frequency = stepsFrequency(setting.frequencies[patch], direction: turn.direction) else {
                return nil
            }
            result.frequencies[patch] = frequency
        } else {
            let ring: Int = SurfaceSonataLevel.phaseCount
            let phase: Int = RingTurns.wrapped(setting.phases[patch], count: ring)
            result.phases[patch] = RingTurns.stepped(phase, direction: turn.direction, count: ring)
        }
        return result
    }

    /// The number of constraints of the constraint form: 3 (0 a teeter, 1 a bead outside, 2 a collision).
    /// Cost: O(1).
    public static func constraintCount(_ level: SurfaceSonataLevel) -> Int {
        constraints
    }

    /// The search variables: the turnable patches in order (``SurfaceSonataLevel/turnablePatches``).
    /// Cost: O(patches · pinned). Deterministic.
    public static func variables(_ level: SurfaceSonataLevel) -> [Int] {
        level.turnablePatches
    }

    /// The full setting whose i-th variable takes domain value `values[i]` (frequency values[i] / 12 + 1, phase
    /// values[i] mod 12), pinned patches at their level values; nil unless `values` has one entry per variable, each
    /// 0 … 47.
    ///
    /// Cost: O(patches · pinned). Deterministic.
    public static func setting(_ level: SurfaceSonataLevel, values: [Int]) -> SonataSetting? {
        let patches: [Int] = variables(level)
        guard values.count == patches.count else { return nil }
        var result: SonataSetting = level.startSetting
        for position in 0..<patches.count {
            let value: Int = values[position]
            guard value >= 0, value < domainSize else { return nil }
            result.frequencies[patches[position]] = value / SurfaceSonataLevel.phaseCount + 1
            result.phases[patches[position]] = value % SurfaceSonataLevel.phaseCount
        }
        return result
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): nil for a prefix that leaves
    /// a variable undecided; on a full prefix 0 when a bead teeters, otherwise 1 when a bead rests outside its cradle,
    /// otherwise 2 when two beads collide, otherwise nil (the setting solves; `certifiedImpossible` ignored).
    ///
    /// Cost: one judgement, O(24 · (patches + beads) + beads²). Deterministic; never traps.
    public static func firstViolation(_ level: SurfaceSonataLevel, prefix: [Int]) -> Int? {
        guard let found = violations(level, prefix: prefix) else { return nil }
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether constraint `constraint` fails at search prefix `prefix`: 0 a teeter, 1 a bead outside, 2 a collision,
    /// judged only on a full prefix (see the file header). False for a prefix that leaves a variable undecided or a
    /// constraint outside 0 ..< 3. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: one judgement. Deterministic; never traps.
    public static func violates(_ level: SurfaceSonataLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints, let found = violations(level, prefix: prefix) else {
            return false
        }
        return found[constraint]
    }

    /// The id of dial `control`: "f<k>" for control 2k (patch k's frequency dial) and "p<k>" for control 2k + 1 (its
    /// phase dial), for every patch of the level, pinned included; nil outside 0 ..< 2 · patches.
    /// Cost: O(1). Deterministic.
    public static func dialID(_ level: SurfaceSonataLevel, control: Int) -> String? {
        guard control >= 0, control < 2 * level.amplitudes.count else { return nil }
        let kind: String = control % 2 == 0 ? "f" : "p"
        return kind + String(control / 2)
    }

    /// The dial of id `id`: "f" or "p" followed by a canonical patch index (no sign, no leading zero, no other
    /// character) of a patch of the level; nil for any other text. Exactly the inverse of ``dialID(_:control:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func control(_ level: SurfaceSonataLevel, id: String) -> Int? {
        guard let first = id.first else { return nil }
        let kind: Int
        switch first {
        case "f": kind = 0
        case "p": kind = 1
        default: return nil
        }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let patch = CurriculumText.canonicalInteger(digits), patch < level.amplitudes.count else { return nil }
        return 2 * patch + kind
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header:
    /// "membrane 24", the heights, every patch, every bead and the ``physicalJudge(_:_:)`` canonical text, each on
    /// its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: SurfaceSonataLevel, _ setting: SonataSetting) -> String {
        let shown: SonataReadout = readout(level, setting)
        var patches: [String] = []
        for index in 0..<shown.patches.count {
            let patch: SonataPatchReadout = shown.patches[index]
            let dials: String = "f\(patch.frequency)p\(patch.phase)"
            patches.append("\(index):a\(patch.amplitude)" + dials + (patch.isPinned ? "#" : ""))
        }
        var beads: [String] = []
        for index in 0..<shown.beads.count {
            let bead: SonataBeadReadout = shown.beads[index]
            var steps: [String] = []
            for sample in bead.path { steps.append(String(sample)) }
            let cradle: String = ":c\(bead.cradleStart)+\(bead.cradleLength)"
            var flags: String = bead.teeters ? "t" : ""
            if bead.inCradle { flags += "i" }
            if bead.colliding { flags += "x" }
            beads.append("\(index):" + steps.joined(separator: ">") + cradle + flags)
        }
        var text: String = "membrane \(SurfaceSonataLevel.samples)\nheights " + CurriculumText.joined(shown.heights)
        text += "\npatches " + patches.joined(separator: ";")
        text += "\nbeads " + beads.joined(separator: ";")
        text += "\njudgement " + physicalJudge(level, setting).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``turns(_:_:)`` of each setting applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// the level has more than 4,096 settings (more than 2 turnable patches); every setting is reachable, so this is
    /// exactly when the walk would pass 4,096 settings.
    ///
    /// Cost: O(settings · (turns + judgement)), at most 4,096 settings. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: SurfaceSonataLevel) -> String? {
        guard level.settingCount <= digestLimit else { return nil }
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [SonataSetting] = []
            for turn in turns(level, setting) {
                if let moved = turned(level, setting, turn) { next.append(moved) }
            }
            return next
        })
    }

    /// A short text of bead `bead` at `setting`, readable without colour: "bead <b>: start <s>, " + "rests on <r>" or
    /// "teeters on <r>" + ", cradle <first> to <last>" + ", in cradle" or ", outside cradle" (a teetering bead is
    /// neither and reads ", unsettled") + ", colliding" when it collides. "" for a bead index outside the beads.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic.
    public static func describe(_ level: SurfaceSonataLevel, _ setting: SonataSetting, bead: Int) -> String {
        guard bead >= 0, bead < level.beads.count else { return "" }
        let shown: SonataBeadReadout = readout(level, setting).beads[bead]
        let end: Int = shown.cradleStart + shown.cradleLength - 1
        let last: Int = RingTurns.wrapped(end, count: SurfaceSonataLevel.samples)
        let stop: String = shown.teeters ? "teeters on \(shown.rest)" : "rests on \(shown.rest)"
        let cradle: String = ", cradle \(shown.cradleStart) to \(last)"
        var state: String = ", outside cradle"
        if shown.inCradle { state = ", in cradle" }
        if shown.teeters { state = ", unsettled" }
        let head: String = "bead \(bead): start \(shown.start), " + stop
        let tail: String = shown.colliding ? ", colliding" : ""
        return head + cradle + state + tail
    }

    /// A short text of patch `patch` at `setting`: "patch <k>: amplitude <a>, frequency <f>, phase <φ>" + ", pinned"
    /// or ", turnable". "" for a patch index outside the patches.
    ///
    /// Cost: O(patches). Deterministic.
    public static func describe(_ level: SurfaceSonataLevel, _ setting: SonataSetting, patch: Int) -> String {
        guard patch >= 0, patch < level.amplitudes.count else { return "" }
        let dials: (frequencies: [Int], phases: [Int]) = normalized(level, setting)
        let head: String = "patch \(patch): amplitude \(level.amplitudes[patch])"
        let body: String = ", frequency \(dials.frequencies[patch]), phase \(dials.phases[patch])"
        let tail: String = level.pinned.contains(patch) ? ", pinned" : ", turnable"
        return head + body + tail
    }

    // MARK: Helpers

    /// One frequency and one phase per patch: the setting's entry, or the level's start value where the setting is
    /// too short; extra entries are dropped.
    static func normalized(_ level: SurfaceSonataLevel,
                           _ setting: SonataSetting) -> (frequencies: [Int], phases: [Int]) {
        var frequencies: [Int] = level.frequencies
        var phases: [Int] = level.phases
        for patch in 0..<min(frequencies.count, setting.frequencies.count) {
            frequencies[patch] = setting.frequencies[patch]
        }
        for patch in 0..<min(phases.count, setting.phases.count) { phases[patch] = setting.phases[patch] }
        return (frequencies, phases)
    }

    /// `frequency` stepped by `direction` (±1) when the result lies in 1 … 4 (the frequency dial's stops), else nil.
    /// Never overflows: an unchecked frequency outside 0 … 5 gives nil.
    static func stepsFrequency(_ frequency: Int, direction: Int) -> Int? {
        guard frequency >= 0, frequency <= 5, direction == 1 || direction == -1 else { return nil }
        let stepped: Int = frequency + direction
        return SurfaceSonataLevel.frequencyRange.contains(stepped) ? stepped : nil
    }

    /// Every bead's descent on `values` (24 heights), in bead order.
    static func descents(_ level: SurfaceSonataLevel, _ values: [Int]) -> [CyclicDescent] {
        var result: [CyclicDescent] = []
        for bead in level.beads {
            guard let roll = CyclicProfile.descent(values, from: bead) else {
                preconditionFailure("a checked bead lies on one of the 24 samples")
            }
            result.append(roll)
        }
        return result
    }

    /// The non-teetering beads that share their rest with another non-teetering bead, in bead order.
    static func collisions(_ all: [CyclicDescent]) -> [Int] {
        var result: [Int] = []
        for bead in 0..<all.count where !all[bead].teeters {
            for other in 0..<all.count where other != bead && !all[other].teeters {
                guard all[other].rest == all[bead].rest else { continue }
                result.append(bead)
                break
            }
        }
        return result
    }

    /// The three constraint flags (teeter, outside, collision) of a full prefix, or nil when the prefix leaves a
    /// variable undecided (shorter than the variables, or a value outside 0 … 47 among its first entries).
    private static func violations(_ level: SurfaceSonataLevel, prefix: [Int]) -> [Bool]? {
        let count: Int = variables(level).count
        guard prefix.count >= count,
              let full = setting(level, values: Array(prefix[0..<count])) else { return nil }
        switch physicalJudge(level, full) {
        case .solved, .impossible:
            return [false, false, false]
        case let .unsettled(teetering, outside, colliding):
            return [!teetering.isEmpty, !outside.isEmpty, !colliding.isEmpty]
        }
    }
}
