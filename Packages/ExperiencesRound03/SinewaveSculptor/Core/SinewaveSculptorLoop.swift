// SinewaveSculptorLoop — feature R03-G11-01 T-R03G1101-010 (FR-R03G1101-004 … 007, 011; SC-R03G1101-004, 008;
// spec decisions 1 … 6, 8, 10, clarifications 2 … 4; research S3 … S5, S8; contract
// specs/r03-g11-01-domain-rules-normalized-action-cont/contracts/sinewave-sculptor-core.md). The exact loop of a
// level at a setting: its 24 integer samples from the shared `CyclicProfile` cosine table, the in-order window match
// through the shared `CyclicOrder`, the edge contacts with the voids through the shared `GridBox2.meetsSegment`, the
// judgement with one reported reason, its sound prefix form for `ProductSearch` and `RefutationChecker`, the search
// variables and domains in harmonic order, one dial step, the dial distance, the readout hash, the judgement digest
// and short text descriptions. CPU integer truth only; the renderer portrays it.
//
// Samples (FR-R03G1101-004; decision 2): with C = `CyclicProfile.cosineTable(steps: 24, scale: 32)` (32, 31, 28, 23,
// 16, 8, 0, −8, …) and k = `RingTurns.wrapped(f · j + p, count: 24)`, sample j (0 … 23) is x_j = Σ a · C[k] and
// y_j = Σ a · C[`RingTurns.wrapped(k − 6, count: 24)`] over the harmonics (frequency f, amplitude a, phase p), the
// sine read a quarter turn later. Edge j joins sample j and sample j + 1 (edge 23 joins sample 23 and sample 0). A
// setting entry missing from a short setting reads the start value. For settings of a checked level every coordinate
// lies within ±32 · reach ⊆ −512 … 512.
//
// Judgement (decision 8; research S5): first the windows: `CyclicOrder.match` over the 24 samples with "sample inside
// window" (inclusive `GridBox2.contains`); when no start meets every window in order by distinct samples,
// missedWindow(window: best), best the most windows any start meets in order. Then for each void in stored order the
// first edge in sample order whose closed segment meets the void (`GridBox2.meetsSegment`, exact: a corner or edge
// touch meets; a zero-length edge meets when its point lies in the void): voidTouched(void:edge:). Solved when
// neither fails. A `certifiedImpossible` level reports `impossible` for every setting, before the loop is read;
// `physicalJudge` ignores the flag.
//
// Prefix form (FR-R03G1101-007; plan §Fail-closed paths; research S4): `prefix[i]` indexes the domain of the i-th
// variable of `variables` (the adjustable dials in harmonic order, amplitude before phase); entries past the variable
// count are ignored and an entry outside its domain leaves its variable unassigned. Fixed dials are always decided.
// Constraint 0 is the windows in order; constraint 1 + v is void v. With every variable assigned (a full prefix) the
// setting is judged exactly: constraint 0 is violated when the windows are not met, constraint 1 + v when an edge
// touches void v, and `firstViolation` returns the constraint of the judgement's first failure (windows → 0, then the
// first touched void v in stored order → 1 + v), nil exactly when the setting solves. Otherwise only constraint 0 is
// judged, over reach boxes: a harmonic with both dials decided adds its exact contribution to each sample's centre;
// one whose amplitude a is decided but phase is not widens the box by 32 · a on each axis; one whose amplitude is
// undecided widens it by 32 times its largest allowed amplitude. The prefix violates constraint 0 when
// `CyclicOrder.match` finds no start whose boxes overlap the windows in order. Every actual sample lies in its box and
// a greedy match over the boxes succeeds whenever one over the samples does, so no prefix that can still be completed
// into a solution is refuted (sound). `certifiedImpossible` is not a constraint.
//
// Dial steps (decision 5): an amplitude moves to the next or previous entry of its sorted allowed list and stops at
// both ends; a phase moves cyclically over its sorted allowed list (`RingTurns.stepped` over the list indices). Dial
// distance: amplitude steps as the index difference, phase steps by `RingTurns.distance` over the list indices.
// Digest (research S8): `ReachableDigest` from the start, successors per variable in order (+1, then −1), one line
// per setting "<line> <judgement canonicalText>" + LF, nil above 4,096 settings. Readout hash: `StableHash.sha256Hex`
// of the UTF-8 text "harmonics " + each harmonic as "<f>:<a>:<p>" joined by "," + LF + "samples " + each sample as
// "<x>,<y>" joined by ";" + LF + "windows " + the window samples joined by "," + LF + "met <windowsMet>" + LF +
// "contacts " + each contact as "<void>:<edge>" joined by "," + LF.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// One dial of the loop: a harmonic's amplitude or its phase, a search variable and a control of the play.
///
/// Harmonic order (clarification 3) is `harmonic0.amplitude`, `harmonic0.phase`, `harmonic1.amplitude`, …
/// Cost: O(1). Deterministic.
public enum LoopDial: Sendable, Hashable, Codable {
    /// The amplitude dial of harmonic `harmonic` (its allowed amplitudes, stopping at both ends).
    case amplitude(harmonic: Int)
    /// The phase dial of harmonic `harmonic` (a ring over its allowed phases).
    case phase(harmonic: Int)

    /// The harmonic the dial belongs to. Cost: O(1).
    public var harmonic: Int {
        switch self {
        case let .amplitude(harmonic): return harmonic
        case let .phase(harmonic): return harmonic
        }
    }

    /// The stable control id "harmonic<i>.amplitude" or "harmonic<i>.phase". Cost: O(1). Deterministic.
    public var controlID: String {
        switch self {
        case let .amplitude(harmonic): return "harmonic\(harmonic).amplitude"
        case let .phase(harmonic): return "harmonic\(harmonic).phase"
        }
    }

    /// The dial named by a control id "harmonic<i>.amplitude" or "harmonic<i>.phase", the index a canonical decimal
    /// (no sign, no leading zero except "0"); nil otherwise (for example "harmonic-1.phase", "harmonic01.phase" or
    /// "harmonic0.colour"). Whether harmonic i exists is the level's question. Cost: O(|id|). Deterministic.
    public init?(controlID: String) {
        if let index = Self.index(controlID, suffix: ".amplitude") {
            self = .amplitude(harmonic: index)
        } else if let index = Self.index(controlID, suffix: ".phase") {
            self = .phase(harmonic: index)
        } else {
            return nil
        }
    }

    /// The canonical integer between "harmonic" and `suffix` of `text`, or nil.
    private static func index(_ text: String, suffix: String) -> Int? {
        let prefix: String = "harmonic"
        guard text.hasPrefix(prefix), text.hasSuffix(suffix), text.count > prefix.count + suffix.count else {
            return nil
        }
        let start: String.Index = text.index(text.startIndex, offsetBy: prefix.count)
        let end: String.Index = text.index(text.endIndex, offsetBy: -suffix.count)
        return CurriculumText.canonicalInteger(text[start..<end])
    }
}

/// One sample of the loop: an integer point.
///
/// Range (for settings of a checked level): both coordinates within −512 … 512. Encodes as {x, y}. Cost: O(1).
/// Deterministic.
public struct LoopPoint: Sendable, Hashable, Codable {
    /// The x coordinate.
    public let x: Int
    /// The y coordinate.
    public let y: Int

    /// The point (`x`, `y`). Cost: O(1).
    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }
}

/// One harmonic as the loop shows it: its frequency, amplitude and phase at a setting and whether it is silent.
///
/// Cost: O(1). Deterministic.
public struct HarmonicReadout: Sendable, Hashable {
    /// The fixed frequency, −6 … 6 (not 0).
    public let frequency: Int
    /// The amplitude at the setting.
    public let amplitude: Int
    /// The phase at the setting, in 15° steps.
    public let phase: Int
    /// True when the amplitude is 0: the harmonic is not part of the loop (its phase changes nothing).
    public let isSilent: Bool

    /// The readout of a harmonic of `frequency` at `amplitude` and `phase`; silent when the amplitude is 0.
    /// Cost: O(1).
    public init(frequency: Int, amplitude: Int, phase: Int) {
        self.frequency = frequency
        self.amplitude = amplitude
        self.phase = phase
        self.isSilent = amplitude == 0
    }
}

/// One contact of the loop with a void: edge `edge` (joining samples edge and edge + 1) meets void `void`.
///
/// Cost: O(1). Deterministic.
public struct VoidContact: Sendable, Hashable {
    /// The void's index in stored order.
    public let void: Int
    /// The edge's index, 0 … 23.
    public let edge: Int

    /// The contact of `edge` with `void`. Cost: O(1).
    public init(void: Int, edge: Int) {
        self.void = void
        self.edge = edge
    }
}

/// What the loop shows at a setting: the harmonics, the 24 samples, the samples that meet the windows and every void
/// contact.
///
/// Cost: O(1) per member. Deterministic.
public struct LoopReadout: Sendable, Equatable {
    /// Every harmonic's frequency, amplitude, phase and silence, in harmonic order.
    public let harmonics: [HarmonicReadout]
    /// The 24 samples, in sample order.
    public let samples: [LoopPoint]
    /// The samples used by the first start in sample order that meets every window in order, one per window in
    /// window order; empty when no start does.
    public let windowSamples: [Int]
    /// The most windows any start meets in order (the window count when ``windowSamples`` is not empty).
    public let windowsMet: Int
    /// Every (void, edge) whose segment meets the void: voids in stored order, edges in sample order.
    public let contacts: [VoidContact]

    /// The readout of `harmonics`, `samples`, `windowSamples`, `windowsMet` and `contacts`, unchecked. Cost: O(1).
    public init(harmonics: [HarmonicReadout], samples: [LoopPoint], windowSamples: [Int], windowsMet: Int,
                contacts: [VoidContact]) {
        self.harmonics = harmonics
        self.samples = samples
        self.windowSamples = windowSamples
        self.windowsMet = windowsMet
        self.contacts = contacts
    }
}

/// The verdict on a setting: solved, the first failure in the order of decision 8, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum LoopJudgement: Sendable, Hashable {
    /// The loop meets every window in order and no edge touches a void.
    case solved
    /// No start meets every window in order; `window` is the first window no start reaches (the most windows any
    /// start meets in order).
    case missedWindow(window: Int)
    /// Edge `edge` (the first in sample order) touches void `void` (the first touched in stored order).
    case voidTouched(void: Int, edge: Int)
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "missedWindow:<window>", "voidTouched:<void>,<edge>" or "impossible" (for example
    /// "missedWindow:0" or "voidTouched:0,13"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .missedWindow(window):
            return "missedWindow:\(window)"
        case let .voidTouched(void, edge):
            return "voidTouched:\(void),\(edge)"
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact loop and judgement of a Sinewave Sculptor level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum SinewaveSculptorLoop {
    /// The most settings the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096
    /// The table entries between a cosine and its sine: a quarter of 24.
    static let quarterTurn: Int = 6

    /// The pinned cosine table C: `CyclicProfile.cosineTable(steps: 24, scale: 32)`, round-half-even(32 · cos(k ·
    /// 15°)) for k = 0 … 23 (decision 2): 32, 31, 28, 23, 16, 8, 0, −8, −16, −23, −28, −31, −32, −31, −28, −23, −16,
    /// −8, 0, 8, 16, 23, 28, 31. Computed once. Deterministic.
    public static let table: [Int] = {
        guard let values = CyclicProfile.cosineTable(steps: SinewaveSculptorLevel.sampleCount,
                                                     scale: SinewaveSculptorLevel.tableScale) else {
            preconditionFailure("24 steps at scale 32 are inside the table's ranges")
        }
        return values
    }()

    /// The 24 samples at `setting` (see the file header): x_j = Σ a · C[k], y_j = Σ a · C[k − 6], k = f · j + p
    /// taken onto the ring of 24. An entry missing from a short setting reads the start value.
    ///
    /// Range: for settings of a checked level every coordinate lies within ±32 · reach ⊆ −512 … 512.
    /// Cost: O(24 · harmonics). Deterministic.
    public static func samples(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> [LoopPoint] {
        var result: [LoopPoint] = []
        result.reserveCapacity(SinewaveSculptorLevel.sampleCount)
        for sample in 0..<SinewaveSculptorLevel.sampleCount {
            var x: Int = 0
            var y: Int = 0
            for index in 0..<level.harmonics.count {
                let part: LoopPoint = term(frequency: level.harmonics[index].frequency,
                                           amplitude: amplitude(level, setting, index),
                                           phase: phase(level, setting, index), sample: sample)
                x += part.x
                y += part.y
            }
            result.append(LoopPoint(x: x, y: y))
        }
        return result
    }

    /// The readout: every harmonic, the ``samples(_:_:)``, the window samples and best count of the in-order window
    /// match (`CyclicOrder.match`) and every void contact (voids in stored order, edges in sample order).
    ///
    /// Cost: O(24 · harmonics + 24² · windows + 24 · voids). Deterministic.
    public static func readout(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> LoopReadout {
        var harmonics: [HarmonicReadout] = []
        for index in 0..<level.harmonics.count {
            harmonics.append(HarmonicReadout(frequency: level.harmonics[index].frequency,
                                             amplitude: amplitude(level, setting, index),
                                             phase: phase(level, setting, index)))
        }
        let points: [LoopPoint] = samples(level, setting)
        let match: CyclicOrderMatch = windowMatch(level, points)
        var contacts: [VoidContact] = []
        for void in 0..<level.voids.count {
            for edge in 0..<SinewaveSculptorLevel.sampleCount where touches(level.voids[void], points, edge: edge) {
                contacts.append(VoidContact(void: void, edge: edge))
            }
        }
        let used: [Int] = match.start == nil ? [] : match.samples
        return LoopReadout(harmonics: harmonics, samples: points, windowSamples: used, windowsMet: match.best,
                           contacts: contacts)
    }

    /// The verdict on `setting`: ``LoopJudgement/impossible`` on a `certifiedImpossible` level (before the loop is
    /// read), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic.
    public static func judge(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> LoopJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the loop alone, ignoring `certifiedImpossible`, in the order of decision 8: windows first
    /// (missedWindow with the best in-order count), then each void in stored order with its first touching edge.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic.
    public static func physicalJudge(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> LoopJudgement {
        let points: [LoopPoint] = samples(level, setting)
        let match: CyclicOrderMatch = windowMatch(level, points)
        if match.start == nil { return .missedWindow(window: match.best) }
        for void in 0..<level.voids.count {
            for edge in 0..<SinewaveSculptorLevel.sampleCount where touches(level.voids[void], points, edge: edge) {
                return .voidTouched(void: void, edge: edge)
            }
        }
        return .solved
    }

    /// The number of constraints of the prefix form: 1 (the windows) + voids. Cost: O(1).
    public static func constraintCount(_ level: SinewaveSculptorLevel) -> Int {
        1 + level.voids.count
    }

    /// The search variables: the adjustable dials in harmonic order (clarification 3): for each harmonic i,
    /// `harmonic<i>.amplitude` when it has more than one allowed amplitude, then `harmonic<i>.phase` when it has more
    /// than one allowed phase.
    ///
    /// Cost: O(harmonics). Deterministic.
    public static func variables(_ level: SinewaveSculptorLevel) -> [LoopDial] {
        var result: [LoopDial] = []
        for index in 0..<level.harmonics.count {
            if level.harmonics[index].isAmplitudeAdjustable { result.append(.amplitude(harmonic: index)) }
            if level.harmonics[index].isPhaseAdjustable { result.append(.phase(harmonic: index)) }
        }
        return result
    }

    /// The values of `dial`: its harmonic's allowed amplitudes or allowed phases; empty for a harmonic outside the
    /// level. A prefix entry is an index into this list. Cost: O(|allowed|). Deterministic.
    public static func domain(_ level: SinewaveSculptorLevel, _ dial: LoopDial) -> [Int] {
        let index: Int = dial.harmonic
        guard index >= 0, index < level.harmonics.count else { return [] }
        switch dial {
        case .amplitude: return level.harmonics[index].allowedAmplitudes
        case .phase: return level.harmonics[index].allowedPhases
        }
    }

    /// The full setting whose i-th variable takes `domain(variables[i])[values[i]]`, fixed dials at their start; nil
    /// when `values` does not have one entry per variable or an entry lies outside its domain.
    ///
    /// Cost: O(variables + harmonics). Deterministic.
    public static func setting(_ level: SinewaveSculptorLevel, values: [Int]) -> LoopSetting? {
        let list: [LoopDial] = variables(level)
        guard values.count == list.count else { return nil }
        var result: LoopSetting = level.startSetting
        for position in 0..<list.count {
            let options: [Int] = domain(level, list[position])
            guard values[position] >= 0, values[position] < options.count else { return nil }
            assign(list[position], options[values[position]], in: &result)
        }
        return result
    }

    /// `setting` with `dial` moved one step in `direction`: an amplitude to the next (+1) or previous (−1) entry of
    /// its sorted allowed list, stopping at both ends; a phase to the next or previous allowed phase, cyclically
    /// (`RingTurns.stepped` over the list indices). Nil for a direction other than ±1, a setting without one amplitude
    /// and one phase per harmonic, a harmonic outside the level, a fixed dial (one allowed value), an amplitude step
    /// past either end of its list (amplitude stop), or a current value not in its allowed list.
    ///
    /// Cost: O(|allowed| + harmonics). Deterministic; never traps.
    public static func stepped(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, dial: LoopDial,
                               direction: Int) -> LoopSetting? {
        guard direction == 1 || direction == -1, hasShape(level, setting) else { return nil }
        let options: [Int] = domain(level, dial)
        guard options.count > 1 else { return nil }
        var result: LoopSetting = setting
        switch dial {
        case let .amplitude(harmonic):
            guard let position = options.firstIndex(of: setting.amplitudes[harmonic]) else { return nil }
            let next: Int = position + direction
            guard next >= 0, next < options.count else { return nil }
            result.amplitudes[harmonic] = options[next]
        case let .phase(harmonic):
            guard let position = options.firstIndex(of: setting.phases[harmonic]) else { return nil }
            result.phases[harmonic] = options[RingTurns.stepped(position, direction: direction, count: options.count)]
        }
        return result
    }

    /// The fewest ±1 dial steps that turn setting `from` into setting `to`: the sum over the harmonics of the
    /// difference of the amplitudes' indices in the allowed list (no wrap) and of `RingTurns.distance` between the
    /// phases' indices in the allowed list (a ring of |allowed| entries). Every dial moves on its own (decision 5),
    /// so this equals the shortest move count of the puzzle.
    ///
    /// Nil when either setting lacks one amplitude and one phase per harmonic, or a value is not in its allowed list
    /// (so a fixed dial that differs gives nil).
    ///
    /// Cost: O(harmonics · |allowed|). Deterministic; never traps.
    public static func dialSteps(_ level: SinewaveSculptorLevel, from: LoopSetting, to: LoopSetting) -> Int? {
        guard hasShape(level, from), hasShape(level, to) else { return nil }
        var steps: Int = 0
        for (index, harmonic) in level.harmonics.enumerated() {
            guard let startAmplitude = harmonic.allowedAmplitudes.firstIndex(of: from.amplitudes[index]),
                  let endAmplitude = harmonic.allowedAmplitudes.firstIndex(of: to.amplitudes[index]),
                  let startPhase = harmonic.allowedPhases.firstIndex(of: from.phases[index]),
                  let endPhase = harmonic.allowedPhases.firstIndex(of: to.phases[index]) else { return nil }
            steps += abs(endAmplitude - startAmplitude)
            steps += RingTurns.distance(from: startPhase, to: endPhase, count: harmonic.allowedPhases.count)
        }
        return steps
    }

    /// Whether constraint `constraint` (see the file header) fails at search prefix `prefix`: on a full prefix,
    /// whether it fails at that setting (0: no start meets the windows in order; 1 + v: an edge touches void v); on a
    /// partial prefix, true only for constraint 0 when no start's reach boxes overlap the windows in order. False for
    /// a constraint outside 0 ..< ``constraintCount(_:)``.
    ///
    /// Cost: O(variables + 24 · harmonics + 24² · windows + 24 · voids). Deterministic; never traps.
    public static func violates(_ level: SinewaveSculptorLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraintCount(level) else { return false }
        let partial: Partial = partialSetting(level, prefix: prefix)
        guard partial.isFull else { return constraint == 0 && reachRefutes(level, partial) }
        let points: [LoopPoint] = samples(level, partial.setting)
        if constraint == 0 { return windowMatch(level, points).start == nil }
        let box: SinewaveSculptorLevel.Box = level.voids[constraint - 1]
        for edge in 0..<SinewaveSculptorLevel.sampleCount where touches(box, points, edge: edge) { return true }
        return false
    }

    /// The first violated constraint of `prefix`: on a full prefix the constraint of the judgement's first failure
    /// (windows missed → 0; void v touched → 1 + v), nil exactly when the setting solves (`certifiedImpossible`
    /// ignored); on a partial prefix 0 when the reach boxes refute the windows, otherwise nil. Always the lowest
    /// constraint ``violates(_:prefix:constraint:)`` reports.
    ///
    /// Cost: as ``violates(_:prefix:constraint:)``. Deterministic; never traps.
    public static func firstViolation(_ level: SinewaveSculptorLevel, prefix: [Int]) -> Int? {
        let partial: Partial = partialSetting(level, prefix: prefix)
        guard partial.isFull else { return reachRefutes(level, partial) ? 0 : nil }
        switch physicalJudge(level, partial.setting) {
        case .missedWindow: return 0
        case let .voidTouched(void, _): return 1 + void
        case .solved, .impossible: return nil
        }
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the UTF-8 text "harmonics " + each
    /// harmonic as "<f>:<a>:<p>" joined by "," + LF + "samples " + each sample as "<x>,<y>" joined by ";" + LF +
    /// "windows " + the window samples joined by "," + LF + "met <windowsMet>" + LF + "contacts " + each contact as
    /// "<void>:<edge>" joined by "," + LF.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> String {
        let shown: LoopReadout = readout(level, setting)
        var harmonicText: [String] = []
        for item in shown.harmonics { harmonicText.append("\(item.frequency):\(item.amplitude):\(item.phase)") }
        var sampleText: [String] = []
        for point in shown.samples { sampleText.append("\(point.x),\(point.y)") }
        var contactText: [String] = []
        for contact in shown.contacts { contactText.append("\(contact.void):\(contact.edge)") }
        let text: String = "harmonics " + harmonicText.joined(separator: ",") + "\nsamples "
            + sampleText.joined(separator: ";") + "\nwindows " + CurriculumText.joined(shown.windowSamples)
            + "\nmet \(shown.windowsMet)\ncontacts " + contactText.joined(separator: ",") + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`, the
    /// successors of a setting every variable in ``variables(_:)`` order stepped +1, then −1, refused steps skipped):
    /// "<line> <judge canonicalText>" + LF. Nil as soon as more than 4,096 settings are reached.
    ///
    /// Cost: O(settings · variables · judge), at most 4,097 settings. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: SinewaveSculptorLevel) -> String? {
        let list: [LoopDial] = variables(level)
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { board in
            board.line + " " + judge(level, board).canonicalText + "\n"
        }, successors: { board in
            var next: [LoopSetting] = []
            for dial in list {
                if let up = stepped(level, board, dial: dial, direction: 1) { next.append(up) }
                if let down = stepped(level, board, dial: dial, direction: -1) { next.append(down) }
            }
            return next
        })
    }

    /// A short text of harmonic `harmonic` at `setting`: "harmonic <i>: frequency <f>, amplitude <a>, phase <p>
    /// (<15 · p> degrees), " + "sounding" or "silent" + "; amplitude " + "adjustable" or "fixed" + ", phase " +
    /// "adjustable" or "fixed"; "" for a harmonic outside the level. Readable without colour. Cost: O(harmonics).
    /// Deterministic.
    public static func describe(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, harmonic: Int) -> String {
        guard harmonic >= 0, harmonic < level.harmonics.count else { return "" }
        let item: SinewaveSculptorLevel.Harmonic = level.harmonics[harmonic]
        let shownAmplitude: Int = amplitude(level, setting, harmonic)
        let shownPhase: Int = phase(level, setting, harmonic)
        let sound: String = shownAmplitude == 0 ? "silent" : "sounding"
        let amplitudeState: String = item.isAmplitudeAdjustable ? "adjustable" : "fixed"
        let phaseState: String = item.isPhaseAdjustable ? "adjustable" : "fixed"
        return "harmonic \(harmonic): frequency \(item.frequency), amplitude \(shownAmplitude), phase \(shownPhase) "
            + "(\(shownPhase * 15) degrees), " + sound + "; amplitude " + amplitudeState + ", phase " + phaseState
    }

    /// A short text of window `window` at `setting`: "window <w>: x <xLo> to <xHi>, y <yLo> to <yHi>, " + "met by
    /// sample <s>" when the loop meets every window in order, otherwise "not met in order (<best> of <n> windows met
    /// in order)"; "" for a window outside the level. Cost: as ``readout(_:_:)``. Deterministic.
    public static func describe(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, window: Int) -> String {
        guard window >= 0, window < level.windows.count else { return "" }
        let box: SinewaveSculptorLevel.Box = level.windows[window]
        let match: CyclicOrderMatch = windowMatch(level, samples(level, setting))
        let state: String
        if match.start != nil, window < match.samples.count {
            state = "met by sample \(match.samples[window])"
        } else {
            state = "not met in order (\(match.best) of \(level.windows.count) windows met in order)"
        }
        return "window \(window): " + boxText(box) + ", " + state
    }

    /// A short text of void `void` at `setting`: "void <v>: x <xLo> to <xHi>, y <yLo> to <yHi>, " + "clear" or
    /// "touched by edge <e>" or "touched by edges <e>, <e>, …" (sample order); "" for a void outside the level.
    /// Cost: O(24 · harmonics + 24). Deterministic.
    public static func describe(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, void: Int) -> String {
        guard void >= 0, void < level.voids.count else { return "" }
        let box: SinewaveSculptorLevel.Box = level.voids[void]
        let points: [LoopPoint] = samples(level, setting)
        var edges: [Int] = []
        for edge in 0..<SinewaveSculptorLevel.sampleCount where touches(box, points, edge: edge) { edges.append(edge) }
        let state: String
        switch edges.count {
        case 0: state = "clear"
        case 1: state = "touched by edge \(edges[0])"
        default:
            var parts: [String] = []
            for edge in edges { parts.append(String(edge)) }
            state = "touched by edges " + parts.joined(separator: ", ")
        }
        return "void \(void): " + boxText(box) + ", " + state
    }

    // MARK: Helpers

    /// Harmonic `index`'s amplitude at `setting`; a missing entry reads the start value.
    private static func amplitude(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, _ index: Int) -> Int {
        index < setting.amplitudes.count ? setting.amplitudes[index] : level.harmonics[index].amplitude
    }

    /// Harmonic `index`'s phase at `setting`; a missing entry reads the start value.
    private static func phase(_ level: SinewaveSculptorLevel, _ setting: LoopSetting, _ index: Int) -> Int {
        index < setting.phases.count ? setting.phases[index] : level.harmonics[index].phase
    }

    /// One harmonic's contribution to sample `sample`: (a · C[k], a · C[k − 6]) with k = f · j + p on the ring of 24.
    private static func term(frequency: Int, amplitude: Int, phase: Int, sample: Int) -> LoopPoint {
        let count: Int = SinewaveSculptorLevel.sampleCount
        let cosine: Int = RingTurns.wrapped(frequency * sample + phase, count: count)
        let sine: Int = RingTurns.wrapped(cosine - quarterTurn, count: count)
        return LoopPoint(x: amplitude * table[cosine], y: amplitude * table[sine])
    }

    /// The in-order match of the level's windows on `points` ("sample inside window", inclusive).
    private static func windowMatch(_ level: SinewaveSculptorLevel, _ points: [LoopPoint]) -> CyclicOrderMatch {
        CyclicOrder.match(count: points.count, targets: level.windows.count) { sample, target in
            guard let box = level.windows[target].gridBox else { return false }
            return box.contains(x: points[sample].x, y: points[sample].y)
        }
    }

    /// Whether edge `edge` (sample edge to sample edge + 1 on the ring) meets `box` exactly. A box or point the shared
    /// test cannot judge (never for a checked level and its settings) counts as touching (fail closed).
    private static func touches(_ box: SinewaveSculptorLevel.Box, _ points: [LoopPoint], edge: Int) -> Bool {
        let from: LoopPoint = points[edge]
        let to: LoopPoint = points[RingTurns.stepped(edge, direction: 1, count: points.count)]
        guard let grid = box.gridBox,
              let meets = grid.meetsSegment(from: (x: from.x, y: from.y), to: (x: to.x, y: to.y)) else { return true }
        return meets
    }

    /// "x <xLo> to <xHi>, y <yLo> to <yHi>".
    private static func boxText(_ box: SinewaveSculptorLevel.Box) -> String {
        "x \(box.xLo) to \(box.xHi), y \(box.yLo) to \(box.yHi)"
    }

    /// Whether `setting` holds one amplitude and one phase per harmonic.
    private static func hasShape(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> Bool {
        setting.amplitudes.count == level.harmonics.count && setting.phases.count == level.harmonics.count
    }

    /// Writes `value` into the dial `dial` of `setting`.
    private static func assign(_ dial: LoopDial, _ value: Int, in setting: inout LoopSetting) {
        switch dial {
        case let .amplitude(harmonic): setting.amplitudes[harmonic] = value
        case let .phase(harmonic): setting.phases[harmonic] = value
        }
    }

    /// A search prefix read as a full setting (unassigned variables at their start), which amplitudes and phases are
    /// decided (fixed dials always), and whether every variable is assigned.
    private struct Partial {
        let setting: LoopSetting
        let amplitudeDecided: [Bool]
        let phaseDecided: [Bool]
        let isFull: Bool
    }

    /// The partial setting of `prefix` (see the file header).
    private static func partialSetting(_ level: SinewaveSculptorLevel, prefix: [Int]) -> Partial {
        let list: [LoopDial] = variables(level)
        var setting: LoopSetting = level.startSetting
        var amplitudeDecided: [Bool] = Array(repeating: true, count: level.harmonics.count)
        var phaseDecided: [Bool] = Array(repeating: true, count: level.harmonics.count)
        var assignedCount: Int = 0
        for position in 0..<list.count {
            let options: [Int] = domain(level, list[position])
            if position < prefix.count, prefix[position] >= 0, prefix[position] < options.count {
                assign(list[position], options[prefix[position]], in: &setting)
                assignedCount += 1
            } else {
                switch list[position] {
                case let .amplitude(harmonic): amplitudeDecided[harmonic] = false
                case let .phase(harmonic): phaseDecided[harmonic] = false
                }
            }
        }
        return Partial(setting: setting, amplitudeDecided: amplitudeDecided, phaseDecided: phaseDecided,
                       isFull: assignedCount == list.count)
    }

    /// Whether the reach boxes of a partial setting refute the windows (constraint 0; see the file header): the
    /// centres are the samples of the fully decided harmonics alone, the half-width is 32 · a for a decided amplitude
    /// a with an undecided phase and 32 · the largest allowed amplitude for an undecided amplitude.
    private static func reachRefutes(_ level: SinewaveSculptorLevel, _ partial: Partial) -> Bool {
        var exact: LoopSetting = partial.setting
        var radius: Int = 0
        for index in 0..<level.harmonics.count where !(partial.amplitudeDecided[index] && partial.phaseDecided[index]) {
            let widest: Int = partial.amplitudeDecided[index] ? partial.setting.amplitudes[index]
                : level.harmonics[index].largestAmplitude
            radius += SinewaveSculptorLevel.tableScale * widest
            exact.amplitudes[index] = 0
        }
        let centres: [LoopPoint] = samples(level, exact)
        let match: CyclicOrderMatch = CyclicOrder.match(count: centres.count, targets: level.windows.count) {
            sample, target in
            guard let box = level.windows[target].gridBox else { return true }
            let centre: LoopPoint = centres[sample]
            return box.overlaps(xRange: (centre.x - radius)...(centre.x + radius),
                                yRange: (centre.y - radius)...(centre.y + radius))
        }
        return match.start == nil
    }
}
