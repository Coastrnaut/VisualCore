// PolarWaveglassRim — feature R03-G09-01 T-R03G0901-009 (FR-R03G0901-004 … 007, 010, 011; SC-R03G0901-004, 008;
// spec decisions 2, 4, 5, 6, 8, 9; research W1, W3, W4, W7; analyze A1; contract
// specs/r03-g09-01-domain-rules-normalized-action-cont/contracts/polar-waveglass-core.md). The exact rim of a level at
// a setting: its 24 integer radii from the pinned cosine table, its strict crests and the radius interval each shard's
// sector sweeps (through the shared `CyclicProfile`), the judgement with one reported reason, its sound prefix form for
// `ProductSearch` and `RefutationChecker`, the search variables and domains, one dial step, the dial distance, the
// readout hash, the judgement digest and short text descriptions. CPU integer truth only; the renderer portrays it.
//
// Rim (FR-R03G0901-004): r(j) = base + Σ over lenses of amplitude · C[(petals · j − twist) mod 24] for j = 0 … 23, C
// the table `CyclicProfile.cosineTable(steps: 24, scale: 16)` (16, 15, 14, 11, 8, 4, 0, −4, …, 15), the index wrapped
// by `RingTurns.wrapped`. A setting entry missing from a short setting reads the lens's start value.
//
// Judgement (decision 8): for each gate in order, gateMissed when its spoke is not a crest, else crestOutsideWindow
// when its radius lies outside lo … hi; then strayCrest for the first crest (by spoke) that is no gate's spoke; then
// shardCrossed for the first shard in stored order whose sector's swept interval meets its band (inclusive); solved
// when none fails. A `certifiedImpossible` level reports `impossible` for every setting; `physicalJudge` ignores the
// flag.
//
// Prefix form (research W4; analyze A1): `prefix[i]` indexes the domain of the i-th variable of `variables` (the
// adjustable dials lens by lens, petals, amplitude, twist); entries past the variable count are ignored and an entry
// outside its domain leaves its variable unassigned. Constraints are numbered: gate g is g (0 ..< gates), the
// stray-crest rule is `gates`, shard s is gates + 1 + s. With every variable assigned (a full prefix) the setting is
// judged exactly: a constraint is violated when it fails there, and `firstViolation` returns the constraint of the
// judgement's first failure (nil exactly when the setting solves). Otherwise only gates are judged: a lens is decided
// when all its adjustable dials are assigned; an undecided lens adds −16 · A … 16 · A at every spoke (A its largest
// allowed amplitude, |C| ≤ 16), so the true radius at a gate lies in the interval base + Σ decided terms ± Σ 16 · A,
// and a gate whose interval misses its window fails in every completion (sound). `certifiedImpossible` is not a
// constraint.
//
// Dial steps: petals and amplitude move cyclically over their sorted allowed lists, twist over the ring of 24
// (`RingTurns.stepped`). Digest (research W7): `ReachableDigest` from the start, successors per variable in order (+1,
// then −1), one line per board "<line> <judgement canonicalText>" + LF, nil above 4,096 boards. Readout hash:
// `StableHash.sha256Hex` of the UTF-8 text "radii <r0,…,r23>" + LF + "crests <spokes>" + LF + "sweeps <lo...hi,…>" +
// LF (one sweep per shard in stored order).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// One of a lens's three dials.
///
/// Cost: O(1). Deterministic.
public enum PolarDial: String, Sendable, Hashable, Codable, CaseIterable {
    /// The petal count (the angular mode), cyclic over the lens's allowed petals.
    case petals
    /// The amplitude (the radial mode), cyclic over the lens's allowed amplitudes.
    case amplitude
    /// The twist, on the ring of 24.
    case twist
}

/// One dial of one lens: a search variable and a control of the play.
///
/// Cost: O(1). Deterministic.
public struct PolarVariable: Sendable, Hashable, Codable {
    /// The lens index, 0 … lenses − 1.
    public let lens: Int
    /// The dial of the lens.
    public let dial: PolarDial

    /// The dial `dial` of lens `lens`, unchecked. Cost: O(1).
    public init(lens: Int, dial: PolarDial) {
        self.lens = lens
        self.dial = dial
    }

    /// The variable named by a control id "lens<i>.<dial>": i a canonical decimal (no sign, no leading zero except
    /// "0") and dial one of petals, amplitude, twist; nil otherwise (for example "lens-1.twist", "lens01.petals" or
    /// "lens0.colour"). Whether lens i exists is the level's question. Cost: O(|id|). Deterministic.
    public init?(controlID: String) {
        guard controlID.hasPrefix("lens"), let dot = controlID.firstIndex(of: ".") else { return nil }
        let number: Substring = controlID[controlID.index(controlID.startIndex, offsetBy: 4)..<dot]
        guard let lens = CurriculumText.canonicalInteger(number),
              let dial = PolarDial(rawValue: String(controlID[controlID.index(after: dot)...])) else { return nil }
        self.lens = lens
        self.dial = dial
    }

    /// The stable control id "lens<i>.petals", "lens<i>.amplitude" or "lens<i>.twist". Cost: O(1). Deterministic.
    public var controlID: String { "lens\(lens)." + dial.rawValue }
}

/// What the rim shows at a setting: the radii, the crests and the swept interval of every shard's sector.
///
/// Cost: O(1) per member. Deterministic.
public struct PolarReadout: Sendable, Equatable {
    /// The 24 radii, spokes 0 … 23.
    public let radii: [Int]
    /// The crest spokes (strictly above both cyclic neighbours), ascending.
    public let crests: [Int]
    /// The radius interval swept by each shard's sector, in shard order.
    public let sweeps: [ClosedRange<Int>]

    /// The readout of `radii`, `crests` and `sweeps`, unchecked. Cost: O(1).
    public init(radii: [Int], crests: [Int], sweeps: [ClosedRange<Int>]) {
        self.radii = radii
        self.crests = crests
        self.sweeps = sweeps
    }
}

/// The verdict on a setting: solved, the first failure in the order of decision 8, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum PolarJudgement: Sendable, Hashable {
    /// The crests are exactly the gates, each inside its window, and no shard is crossed.
    case solved
    /// Gate `gate`'s spoke is not a crest.
    case gateMissed(gate: Int)
    /// Gate `gate`'s spoke is a crest of radius `radius`, outside the gate's window.
    case crestOutsideWindow(gate: Int, radius: Int)
    /// Spoke `spoke` is a crest of radius `radius` but no gate's spoke (the first such spoke).
    case strayCrest(spoke: Int, radius: Int)
    /// Shard `shard`'s sector sweeps `low` … `high`, which meets its band.
    case shardCrossed(shard: Int, low: Int, high: Int)
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "gateMissed:<gate>", "crestOutsideWindow:<gate>,<radius>",
    /// "strayCrest:<spoke>,<radius>", "shardCrossed:<shard>,<low>,<high>" or "impossible". Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .gateMissed(gate):
            return "gateMissed:\(gate)"
        case let .crestOutsideWindow(gate, radius):
            return "crestOutsideWindow:\(gate),\(radius)"
        case let .strayCrest(spoke, radius):
            return "strayCrest:\(spoke),\(radius)"
        case let .shardCrossed(shard, low, high):
            return "shardCrossed:\(shard),\(low),\(high)"
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact rim and judgement of a Polar Waveglass level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum PolarWaveglassRim {
    /// The most boards the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096

    /// The pinned cosine table C: `CyclicProfile.cosineTable(steps: 24, scale: 16)`, round-half-even(16 · cos(m ·
    /// 15°)) for m = 0 … 23 from `HarmonicKernel.sinCos` (decision 2): 16, 15, 14, 11, 8, 4, 0, −4, −8, −11, −14,
    /// −15, −16, −15, −14, −11, −8, −4, 0, 4, 8, 11, 14, 15. Computed once. Deterministic.
    public static let table: [Int] = {
        guard let values = CyclicProfile.cosineTable(steps: PolarWaveglassLevel.spokes,
                                                     scale: PolarWaveglassLevel.tableScale) else {
            preconditionFailure("24 steps at scale 16 are inside the table's ranges")
        }
        return values
    }()

    /// The 24 radii of the rim: r(j) = base + Σ over lenses of amplitude · C[(petals · j − twist) mod 24], the index
    /// wrapped by `RingTurns.wrapped`. An entry missing from a short setting reads the lens's start value.
    ///
    /// Range: every radius of a setting of the level lies in 1 … 511 (the level's radius floor). Cost: O(lenses ·
    /// 24). Deterministic; never traps.
    public static func radii(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> [Int] {
        var result: [Int] = Array(repeating: level.base, count: PolarWaveglassLevel.spokes)
        for lens in 0..<level.lenses.count {
            let dials: (petals: Int, amplitude: Int, twist: Int) = values(level, setting, lens: lens)
            for spoke in 0..<PolarWaveglassLevel.spokes {
                result[spoke] += dials.amplitude * table[index(petals: dials.petals, twist: dials.twist, spoke: spoke)]
            }
        }
        return result
    }

    /// The readout: the ``radii(_:_:)``, their crests (`CyclicProfile.crests`) and, for every shard in stored order,
    /// the interval its sector sweeps (`CyclicProfile.sweep`).
    ///
    /// Cost: O(lenses · 24 + shards). Deterministic.
    public static func readout(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> PolarReadout {
        let rim: [Int] = radii(level, setting)
        var sweeps: [ClosedRange<Int>] = []
        sweeps.reserveCapacity(level.shards.count)
        for shard in level.shards {
            guard let swept = CyclicProfile.sweep(rim, segment: shard.sector) else {
                preconditionFailure("a checked shard's sector is a segment of the rim")
            }
            sweeps.append(swept)
        }
        return PolarReadout(radii: rim, crests: CyclicProfile.crests(rim), sweeps: sweeps)
    }

    /// The verdict on `setting`: ``PolarJudgement/impossible`` on a `certifiedImpossible` level, otherwise
    /// ``physicalJudge(_:_:)``.
    ///
    /// Cost: O(lenses · 24 + gates + shards). Deterministic.
    public static func judge(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> PolarJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the rim alone, ignoring `certifiedImpossible`, in the order of the file header.
    ///
    /// Cost: as ``judge(_:_:)``. Deterministic.
    public static func physicalJudge(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> PolarJudgement {
        judgement(level, readout(level, setting))
    }

    /// The search variables: the adjustable dials in control order, lens by lens and petals (more than one allowed
    /// petal count), amplitude (more than one allowed amplitude), twist (twist adjustable) within a lens.
    ///
    /// Cost: O(lenses). Deterministic.
    public static func variables(_ level: PolarWaveglassLevel) -> [PolarVariable] {
        var result: [PolarVariable] = []
        for index in 0..<level.lenses.count {
            let lens: PolarWaveglassLevel.Lens = level.lenses[index]
            if lens.petalsAdjustable { result.append(PolarVariable(lens: index, dial: .petals)) }
            if lens.amplitudeAdjustable { result.append(PolarVariable(lens: index, dial: .amplitude)) }
            if lens.twistAdjustable { result.append(PolarVariable(lens: index, dial: .twist)) }
        }
        return result
    }

    /// The values of `variable`: the lens's allowed petals, its allowed amplitudes, or 0 … 23 for the twist; empty
    /// for a lens outside the level. Cost: O(|allowed| + 24). Deterministic.
    public static func domain(_ level: PolarWaveglassLevel, _ variable: PolarVariable) -> [Int] {
        guard variable.lens >= 0, variable.lens < level.lenses.count else { return [] }
        let lens: PolarWaveglassLevel.Lens = level.lenses[variable.lens]
        switch variable.dial {
        case .petals: return lens.allowedPetals
        case .amplitude: return lens.allowedAmplitudes
        case .twist: return Array(0..<PolarWaveglassLevel.spokes)
        }
    }

    /// The number of constraints of the prefix form: gates + 1 (the stray-crest rule) + shards. Cost: O(1).
    public static func constraintCount(_ level: PolarWaveglassLevel) -> Int {
        level.gates.count + 1 + level.shards.count
    }

    /// The full setting whose i-th variable takes `domain(variables[i])[values[i]]`, fixed dials at their start; nil
    /// when `values` does not have one entry per variable or an entry lies outside its domain.
    ///
    /// Cost: O(variables + lenses). Deterministic.
    public static func setting(_ level: PolarWaveglassLevel, values: [Int]) -> PolarSetting? {
        let list: [PolarVariable] = variables(level)
        guard values.count == list.count else { return nil }
        var result: PolarSetting = level.startSetting
        for position in 0..<list.count {
            let options: [Int] = domain(level, list[position])
            guard values[position] >= 0, values[position] < options.count else { return nil }
            assign(list[position], options[values[position]], in: &result)
        }
        return result
    }

    /// `setting` with `variable` turned one step in `direction`: petals and amplitude move to the next (+1) or
    /// previous (−1) entry of the sorted allowed list, cyclically; the twist moves on the ring of 24
    /// (`RingTurns.stepped`). Nil for a dial that does not turn (one allowed value or a fixed twist), a lens outside
    /// the level, a direction other than ±1, a setting without one entry per lens in each list, or a petal count or
    /// amplitude not in its allowed list.
    ///
    /// Cost: O(|allowed| + lenses). Deterministic; never traps.
    public static func stepped(_ level: PolarWaveglassLevel, _ setting: PolarSetting, variable: PolarVariable,
                               direction: Int) -> PolarSetting? {
        guard direction == 1 || direction == -1, hasShape(level, setting) else { return nil }
        guard variable.lens >= 0, variable.lens < level.lenses.count else { return nil }
        let lens: PolarWaveglassLevel.Lens = level.lenses[variable.lens]
        let index: Int = variable.lens
        var result: PolarSetting = setting
        switch variable.dial {
        case .petals:
            guard lens.petalsAdjustable, let position = lens.allowedPetals.firstIndex(of: setting.petals[index]) else {
                return nil
            }
            let next: Int = RingTurns.stepped(position, direction: direction, count: lens.allowedPetals.count)
            result.petals[index] = lens.allowedPetals[next]
        case .amplitude:
            guard lens.amplitudeAdjustable,
                  let position = lens.allowedAmplitudes.firstIndex(of: setting.amplitudes[index]) else { return nil }
            let next: Int = RingTurns.stepped(position, direction: direction, count: lens.allowedAmplitudes.count)
            result.amplitudes[index] = lens.allowedAmplitudes[next]
        case .twist:
            // Converge T-R03G0901-023: a twist outside 0 … 23 is refused, as a petal or amplitude outside its list is.
            guard lens.twistAdjustable, setting.twists[index] >= 0,
                  setting.twists[index] < PolarWaveglassLevel.spokes else { return nil }
            result.twists[index] = RingTurns.stepped(setting.twists[index], direction: direction,
                                                     count: PolarWaveglassLevel.spokes)
        }
        return result
    }

    /// The fewest ±1 dial steps that turn setting `from` into setting `to`: the sum over the adjustable dials of
    /// `RingTurns.distance` (petals and amplitude between their indices in the sorted allowed list, a ring of
    /// |allowed| entries; twist on the ring of 24). Every dial turns on its own, so this equals the shortest move count
    /// of the puzzle between the two settings.
    ///
    /// Nil when either setting lacks one entry per lens in a list, a petal count or amplitude is not in its allowed
    /// list, a twist lies outside 0 … 23, or a dial that does not turn differs between them.
    ///
    /// Cost: O(lenses · |allowed|). Deterministic; never traps.
    public static func dialSteps(_ level: PolarWaveglassLevel, from: PolarSetting, to: PolarSetting) -> Int? {
        guard hasShape(level, from), hasShape(level, to) else { return nil }
        var steps: Int = 0
        for (index, lens) in level.lenses.enumerated() {
            guard let petalsFrom = lens.allowedPetals.firstIndex(of: from.petals[index]),
                  let petalsTo = lens.allowedPetals.firstIndex(of: to.petals[index]),
                  let amplitudeFrom = lens.allowedAmplitudes.firstIndex(of: from.amplitudes[index]),
                  let amplitudeTo = lens.allowedAmplitudes.firstIndex(of: to.amplitudes[index]) else { return nil }
            steps += RingTurns.distance(from: petalsFrom, to: petalsTo, count: lens.allowedPetals.count)
            steps += RingTurns.distance(from: amplitudeFrom, to: amplitudeTo, count: lens.allowedAmplitudes.count)
            let twistFrom: Int = from.twists[index]
            let twistTo: Int = to.twists[index]
            let ring: Range<Int> = 0..<PolarWaveglassLevel.spokes
            guard ring.contains(twistFrom), ring.contains(twistTo) else { return nil }
            if lens.twistAdjustable {
                steps += RingTurns.distance(from: twistFrom, to: twistTo, count: PolarWaveglassLevel.spokes)
            } else if twistFrom != twistTo {
                return nil
            }
        }
        return steps
    }

    /// Whether constraint `constraint` (see the file header) fails at search prefix `prefix`: on a full prefix,
    /// whether it fails at that setting (gate g: its spoke is not a crest or its radius lies outside its window; the
    /// stray-crest rule: some crest is no gate's spoke; shard s: its swept interval meets its band); on a partial
    /// prefix, true only for a gate whose radius interval misses its window. False for a constraint outside
    /// 0 ..< ``constraintCount(_:)``.
    ///
    /// Cost: O(variables + lenses · 24 + gates + shards). Deterministic; never traps.
    public static func violates(_ level: PolarWaveglassLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraintCount(level) else { return false }
        let partial: Partial = partialSetting(level, prefix: prefix)
        if partial.isFull {
            return fails(level, readout(level, partial.setting), constraint: constraint)
        }
        guard constraint < level.gates.count else { return false }
        return gateRefuted(level, partial, gate: constraint)
    }

    /// The first violated constraint of `prefix`: on a full prefix the constraint of the judgement's first failure
    /// (a missed gate or a crest outside its window → that gate; a stray crest → gates; a crossed shard s →
    /// gates + 1 + s), nil exactly when the setting solves (`certifiedImpossible` ignored); on a partial prefix the
    /// lowest gate whose radius interval misses its window, or nil. Always the lowest constraint
    /// ``violates(_:prefix:constraint:)`` reports.
    ///
    /// Cost: O(variables + lenses · (24 + gates) + gates + shards). Deterministic; never traps.
    public static func firstViolation(_ level: PolarWaveglassLevel, prefix: [Int]) -> Int? {
        let partial: Partial = partialSetting(level, prefix: prefix)
        if partial.isFull {
            return constraint(of: physicalJudge(level, partial.setting), level: level)
        }
        for gate in 0..<level.gates.count where gateRefuted(level, partial, gate: gate) { return gate }
        return nil
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the UTF-8 text "radii " + the 24 radii
    /// joined by "," + LF + "crests " + the crest spokes joined by "," + LF + "sweeps " + each shard's swept interval
    /// as "<low>...<high>" joined by "," + LF.
    ///
    /// Cost: O(lenses · 24 + shards). Deterministic and identical on every platform.
    public static func readoutHash(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> String {
        let shown: PolarReadout = readout(level, setting)
        var sweeps: [String] = []
        for swept in shown.sweeps { sweeps.append("\(swept.lowerBound)...\(swept.upperBound)") }
        let text: String = "radii " + CurriculumText.joined(shown.radii) + "\ncrests "
            + CurriculumText.joined(shown.crests) + "\nsweeps " + sweeps.joined(separator: ",") + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per board reachable from the start (breadth-first through `ReachableDigest`, the
    /// successors of a board every variable in ``variables(_:)`` order stepped +1, then −1):
    /// "<line> <judge canonicalText>" + LF. Nil as soon as more than 4,096 boards are reached.
    ///
    /// Cost: O(boards · variables · judge), at most 4,097 boards. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: PolarWaveglassLevel) -> String? {
        let list: [PolarVariable] = variables(level)
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { board in
            board.line + " " + judge(level, board).canonicalText + "\n"
        }, successors: { board in
            var next: [PolarSetting] = []
            for variable in list {
                if let up = stepped(level, board, variable: variable, direction: 1) { next.append(up) }
                if let down = stepped(level, board, variable: variable, direction: -1) { next.append(down) }
            }
            return next
        })
    }

    /// A short text of lens `lens` at `setting`: "lens <i>: petals <p>, amplitude <a>, twist <t>" + " (adjustable: "
    /// + the turning dials joined by ", " + ")" or " (fixed)"; "" for a lens outside the level. Readable without
    /// colour (FR-R03G0901-006). Cost: O(1). Deterministic.
    public static func describe(_ level: PolarWaveglassLevel, _ setting: PolarSetting, lens: Int) -> String {
        guard lens >= 0, lens < level.lenses.count else { return "" }
        let dials: (petals: Int, amplitude: Int, twist: Int) = values(level, setting, lens: lens)
        var turning: [String] = []
        for variable in variables(level) where variable.lens == lens { turning.append(variable.dial.rawValue) }
        let state: String = turning.isEmpty ? " (fixed)" : " (adjustable: " + turning.joined(separator: ", ") + ")"
        return "lens \(lens): petals \(dials.petals), amplitude \(dials.amplitude), twist \(dials.twist)" + state
    }

    /// A short text of gate `gate` at `setting`: "gate <g> at spoke <s>: window <lo> to <hi>, " + "crest radius <r>,
    /// inside" / "crest radius <r>, outside" / "no crest, radius <r>"; "" for a gate outside the level.
    /// Cost: O(lenses · 24). Deterministic.
    public static func describe(_ level: PolarWaveglassLevel, _ setting: PolarSetting, gate: Int) -> String {
        guard gate >= 0, gate < level.gates.count else { return "" }
        let item: PolarWaveglassLevel.Gate = level.gates[gate]
        let shown: PolarReadout = readout(level, setting)
        let radius: Int = shown.radii[item.spoke]
        let head: String = "gate \(gate) at spoke \(item.spoke): window \(item.lo) to \(item.hi), "
        guard shown.crests.contains(item.spoke) else { return head + "no crest, radius \(radius)" }
        let place: String = (item.lo...item.hi).contains(radius) ? "inside" : "outside"
        return head + "crest radius \(radius), " + place
    }

    /// A short text of shard `shard` at `setting`: "shard <s> in sector <k>: band <lo> to <hi>, rim sweeps <low> to
    /// <high>, " + "crossed" or "clear"; "" for a shard outside the level. Cost: O(lenses · 24). Deterministic.
    public static func describe(_ level: PolarWaveglassLevel, _ setting: PolarSetting, shard: Int) -> String {
        guard shard >= 0, shard < level.shards.count else { return "" }
        let item: PolarWaveglassLevel.Shard = level.shards[shard]
        let swept: ClosedRange<Int> = readout(level, setting).sweeps[shard]
        let state: String = CyclicProfile.meets(swept, item.lo...item.hi) ? "crossed" : "clear"
        return "shard \(shard) in sector \(item.sector): band \(item.lo) to \(item.hi), rim sweeps "
            + "\(swept.lowerBound) to \(swept.upperBound), " + state
    }

    // MARK: Helpers

    /// The table index (petals · spoke − twist) mod 24, non-negative.
    private static func index(petals: Int, twist: Int, spoke: Int) -> Int {
        RingTurns.wrapped(petals * spoke - twist, count: PolarWaveglassLevel.spokes)
    }

    /// Lens `lens`'s petals, amplitude and twist at `setting`; a missing entry reads the start value.
    private static func values(_ level: PolarWaveglassLevel, _ setting: PolarSetting,
                               lens: Int) -> (petals: Int, amplitude: Int, twist: Int) {
        let start: PolarWaveglassLevel.Lens = level.lenses[lens]
        let petals: Int = lens < setting.petals.count ? setting.petals[lens] : start.petals
        let amplitude: Int = lens < setting.amplitudes.count ? setting.amplitudes[lens] : start.amplitude
        let twist: Int = lens < setting.twists.count ? setting.twists[lens] : start.twist
        return (petals, amplitude, twist)
    }

    /// Whether `setting` holds one entry per lens in each list.
    private static func hasShape(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> Bool {
        let count: Int = level.lenses.count
        return setting.petals.count == count && setting.amplitudes.count == count && setting.twists.count == count
    }

    /// The first failure of `shown` in the order of the file header, or solved.
    private static func judgement(_ level: PolarWaveglassLevel, _ shown: PolarReadout) -> PolarJudgement {
        var gateSpokes: Set<Int> = []
        for (index, gate) in level.gates.enumerated() {
            gateSpokes.insert(gate.spoke)
            let radius: Int = shown.radii[gate.spoke]
            guard shown.crests.contains(gate.spoke) else { return .gateMissed(gate: index) }
            guard (gate.lo...gate.hi).contains(radius) else { return .crestOutsideWindow(gate: index, radius: radius) }
        }
        for spoke in shown.crests where !gateSpokes.contains(spoke) {
            return .strayCrest(spoke: spoke, radius: shown.radii[spoke])
        }
        for index in 0..<level.shards.count {
            let band: ClosedRange<Int> = level.shards[index].lo...level.shards[index].hi
            let swept: ClosedRange<Int> = shown.sweeps[index]
            if CyclicProfile.meets(swept, band) {
                return .shardCrossed(shard: index, low: swept.lowerBound, high: swept.upperBound)
            }
        }
        return .solved
    }

    /// The constraint of a physical judgement (gate g → g, stray crest → gates, shard s → gates + 1 + s), nil for
    /// solved and impossible.
    private static func constraint(of judgement: PolarJudgement, level: PolarWaveglassLevel) -> Int? {
        switch judgement {
        case let .gateMissed(gate): return gate
        case let .crestOutsideWindow(gate, _): return gate
        case .strayCrest: return level.gates.count
        case let .shardCrossed(shard, _, _): return level.gates.count + 1 + shard
        case .solved, .impossible: return nil
        }
    }

    /// Whether constraint `constraint` (in range) fails at the full readout `shown`.
    private static func fails(_ level: PolarWaveglassLevel, _ shown: PolarReadout, constraint: Int) -> Bool {
        let gates: Int = level.gates.count
        if constraint < gates {
            let gate: PolarWaveglassLevel.Gate = level.gates[constraint]
            return !shown.crests.contains(gate.spoke) || !(gate.lo...gate.hi).contains(shown.radii[gate.spoke])
        }
        if constraint == gates {
            var gateSpokes: Set<Int> = []
            for gate in level.gates { gateSpokes.insert(gate.spoke) }
            for spoke in shown.crests where !gateSpokes.contains(spoke) { return true }
            return false
        }
        let shard: Int = constraint - gates - 1
        return CyclicProfile.meets(shown.sweeps[shard], level.shards[shard].lo...level.shards[shard].hi)
    }

    /// Whether gate `gate`'s radius interval at the partial setting misses its window: decided lenses add their exact
    /// term, undecided lenses ± 16 · their largest allowed amplitude.
    private static func gateRefuted(_ level: PolarWaveglassLevel, _ partial: Partial, gate: Int) -> Bool {
        let item: PolarWaveglassLevel.Gate = level.gates[gate]
        var center: Int = level.base
        var slack: Int = 0
        for lens in 0..<level.lenses.count {
            if partial.decided[lens] {
                let dials: (petals: Int, amplitude: Int, twist: Int) = values(level, partial.setting, lens: lens)
                center += dials.amplitude * table[index(petals: dials.petals, twist: dials.twist, spoke: item.spoke)]
            } else {
                slack += PolarWaveglassLevel.tableScale * level.lenses[lens].largestAmplitude
            }
        }
        return center + slack < item.lo || center - slack > item.hi
    }

    /// Writes `value` into the dial of `variable` in `setting`.
    private static func assign(_ variable: PolarVariable, _ value: Int, in setting: inout PolarSetting) {
        switch variable.dial {
        case .petals: setting.petals[variable.lens] = value
        case .amplitude: setting.amplitudes[variable.lens] = value
        case .twist: setting.twists[variable.lens] = value
        }
    }

    /// A search prefix read as a full setting (unassigned variables at their start), which lenses are decided, and
    /// whether every variable is assigned.
    private struct Partial {
        let setting: PolarSetting
        let decided: [Bool]
        let isFull: Bool
    }

    /// The partial setting of `prefix` (see the file header).
    private static func partialSetting(_ level: PolarWaveglassLevel, prefix: [Int]) -> Partial {
        let list: [PolarVariable] = variables(level)
        var setting: PolarSetting = level.startSetting
        var decided: [Bool] = Array(repeating: true, count: level.lenses.count)
        var assignedCount: Int = 0
        for position in 0..<list.count {
            let options: [Int] = domain(level, list[position])
            if position < prefix.count, prefix[position] >= 0, prefix[position] < options.count {
                assign(list[position], options[prefix[position]], in: &setting)
                assignedCount += 1
            } else {
                decided[list[position].lens] = false
            }
        }
        return Partial(setting: setting, decided: decided, isFull: assignedCount == list.count)
    }
}
