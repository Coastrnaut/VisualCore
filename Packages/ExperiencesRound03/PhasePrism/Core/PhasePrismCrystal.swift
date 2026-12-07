// PhasePrismCrystal — feature R03-G08-01 T-R03G0801-009 (FR-R03G0801-004 … 007, 010, 011; SC-R03G0801-002 … 004;
// spec decisions 1 … 8; research P3, P4; contract specs/r03-g08-01-domain-rules-normalized-action-cont/contracts/
// phase-prism-core.md). The exact light of a level at a setting: the phase each packet sees in each chamber, its exact
// intensity on every facet through the shared quarter-turn optics (`QuarterTurnOptics`), the judgement with one
// reported reason, its sound prefix form for `ProductSearch` and `RefutationChecker`, the search variables and domains,
// one dial step, the readout hash and the judgement digest. CPU integer truth only; the renderer portrays it.
//
// Seen phase: (harmonic · arm + dial) mod 4 with a non-negative remainder (FR-R03G0801-005). Readout: per packet, layer
// k (1 … layers) holds one coupler per chamber of that layer at the packet's seen phase; amplitude 1 enters on the
// source lane; numerators over 4^k (`OpticsReadout`). Judgement (decision 8): packets in order; per packet its beads in
// order (the first not full → beadDim), then the traps in index order (the first not dark → trapLit); a
// `certifiedImpossible` level reports `impossible` for every setting; `physicalJudge` ignores the flag.
//
// Prefix form (research P4; plan §Prefix soundness): `prefix[i]` indexes the domain of the i-th variable (harmonics of
// adjustable packets in packet order, then adjustable chambers by layer, then lane); entries past the variable count
// are ignored and an entry outside its domain leaves its variable unassigned; unassigned variables read their start
// value. Packet p is judged when its harmonic is fixed or assigned and every adjustable chamber in its cone is
// assigned: a chamber at layer k on lane l is in the cone when k ≤ deep(p), l + 1 ≥ source − (k − 1) and
// l ≤ source + (k − 1), deep(p) the deepest layer of p's beads and of every trap. Light spreads by at most one lane per
// layer, so chambers outside the cone cannot change p's light on any facet it is judged on: a judged packet's verdict
// is final (sound), and with every variable assigned every packet is judged (exact). Constraint index = packet index.
//
// Dial steps: a chamber dial wraps over 0 … 3; a harmonic dial moves cyclically over the sorted allowed list. Digest:
// `ReachableDigest` from the start, successors per variable in order (+1, then −1), one line per board
// "<canonicalLine> <judgement canonicalText>" + LF, nil above 4,096 boards. Readout hash: `StableHash.sha256Hex` of the
// UTF-8 lines "packet <p> layer <k>: <n0>,<n1>,…" + LF for every packet and layer 1 … layers.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// One search variable of a level: the harmonic dial of an adjustable packet or the phase dial of an adjustable
/// chamber.
///
/// Cost: O(1). Deterministic.
public enum PrismVariable: Hashable, Sendable, Codable {
    /// The harmonic dial of packet `packet` (a packet with more than one allowed harmonic).
    case harmonic(packet: Int)
    /// The phase dial of the chamber with this index (an adjustable chamber).
    case chamber(Int)
}

/// The verdict on a setting: solved, the first failure in packet order, or impossible on a certified level.
///
/// Intensities are exact: a numerator over the layer's denominator 4^layer. Cost: O(1). Deterministic.
public enum PrismJudgement: Hashable, Sendable {
    /// Every packet lights each of its beads at full intensity and no packet lights a trap.
    case solved
    /// Packet `packet` reaches its bead under `layer` on `lane` at `numerator` / `denominator`, below full.
    case beadDim(packet: Int, layer: Int, lane: Int, numerator: Int, denominator: Int)
    /// Packet `packet` lights trap `trap` at `numerator` / `denominator`, above zero.
    case trapLit(trap: Int, packet: Int, numerator: Int, denominator: Int)
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "beadDim:<packet>,<layer>,<lane>,<n>/<d>", "trapLit:<trap>,<packet>,<n>/<d>" or
    /// "impossible". Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .beadDim(packet, layer, lane, numerator, denominator):
            return "beadDim:\(packet),\(layer),\(lane),\(numerator)/\(denominator)"
        case let .trapLit(trap, packet, numerator, denominator):
            return "trapLit:\(trap),\(packet),\(numerator)/\(denominator)"
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact optics and judgement of a Phase Prism level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum PhasePrismCrystal {
    /// The most boards the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096

    /// The phase packet `packet` sees in chamber `chamber`: (harmonic · arm + dial) mod 4, in 0 … 3.
    ///
    /// The dial is `setting.phases[chamber]` and the harmonic `setting.harmonics[packet]`; an entry missing from a
    /// short setting reads the level's start value. 0 for a chamber or packet outside the level. Cost: O(1).
    /// Deterministic; never traps.
    public static func seenPhase(_ level: PhasePrismLevel, _ setting: PrismSetting, chamber: Int, packet: Int) -> Int {
        guard chamber >= 0, chamber < level.chambers.count, packet >= 0, packet < level.packets.count else { return 0 }
        let dial: Int = chamber < setting.phases.count ? setting.phases[chamber] : level.chambers[chamber].phase
        let harmonic: Int = packet < setting.harmonics.count
            ? setting.harmonics[packet] : level.packets[packet].harmonic
        return quarter(quarter(harmonic) * level.chambers[chamber].arm + quarter(dial))
    }

    /// The exact intensities of packet `packet` on every facet, layers 1 … layers: `QuarterTurnOptics.propagate` from
    /// its source with, in each layer, one coupler per chamber of that layer (chamber order) at the packet's seen
    /// phase (``seenPhase(_:_:chamber:packet:)``).
    ///
    /// Precondition: `packet` in 0 … packets − 1. Cost: O(layers · (lanes + chambers)). Deterministic.
    public static func readout(_ level: PhasePrismLevel, _ setting: PrismSetting, packet: Int) -> OpticsReadout {
        precondition(packet >= 0 && packet < level.packets.count, "a packet of the level")
        var layers: [[Coupling]] = []
        layers.reserveCapacity(level.layers)
        for layer in 1...level.layers {
            var couplers: [Coupling] = []
            for index in 0..<level.chambers.count where level.chambers[index].layer == layer {
                let phase: Int = seenPhase(level, setting, chamber: index, packet: packet)
                couplers.append(Coupling(lane: level.chambers[index].lane, phase: phase))
            }
            layers.append(couplers)
        }
        guard let readout = QuarterTurnOptics.propagate(lanes: level.lanes, source: level.packets[packet].source,
                                                        layers: layers) else {
            preconditionFailure("a checked level always propagates")
        }
        return readout
    }

    /// The verdict on `setting`: ``PrismJudgement/impossible`` on a `certifiedImpossible` level, otherwise
    /// ``physicalJudge(_:_:)``.
    ///
    /// Cost: O(packets · layers · (lanes + chambers) + packets · (beads + traps)). Deterministic.
    public static func judge(_ level: PhasePrismLevel, _ setting: PrismSetting) -> PrismJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the light alone, ignoring `certifiedImpossible`: in packet order, the packet's first bead not
    /// at full intensity (beadDim), then the first trap in index order it lights (trapLit); solved when none fails.
    ///
    /// Cost: as ``judge(_:_:)``. Deterministic.
    public static func physicalJudge(_ level: PhasePrismLevel, _ setting: PrismSetting) -> PrismJudgement {
        for packet in 0..<level.packets.count {
            if let failure = packetFailure(level, setting, packet: packet) { return failure }
        }
        return .solved
    }

    /// The search variables: the harmonic of every packet with more than one allowed harmonic, in packet order, then
    /// every adjustable chamber sorted by (layer, lane). Cost: O(packets + chambers · log chambers). Deterministic.
    public static func variables(_ level: PhasePrismLevel) -> [PrismVariable] {
        var result: [PrismVariable] = []
        for index in 0..<level.packets.count where level.packets[index].isAdjustable {
            result.append(.harmonic(packet: index))
        }
        var adjustable: [Int] = []
        for index in 0..<level.chambers.count where level.chambers[index].adjustable { adjustable.append(index) }
        adjustable.sort { left, right in
            let a: PrismChamber = level.chambers[left]
            let b: PrismChamber = level.chambers[right]
            return a.layer != b.layer ? a.layer < b.layer : a.lane < b.lane
        }
        for index in adjustable { result.append(.chamber(index)) }
        return result
    }

    /// The values of `variable`: the packet's allowed harmonics, or [0, 1, 2, 3] for a chamber; empty for a packet or
    /// chamber outside the level. Cost: O(|allowed|). Deterministic.
    public static func domain(_ level: PhasePrismLevel, _ variable: PrismVariable) -> [Int] {
        switch variable {
        case let .harmonic(packet):
            guard packet >= 0, packet < level.packets.count else { return [] }
            return level.packets[packet].allowed
        case let .chamber(chamber):
            guard chamber >= 0, chamber < level.chambers.count else { return [] }
            return [0, 1, 2, 3]
        }
    }

    /// The full setting whose i-th variable takes `domain(variables[i])[values[i]]`, fixed dials at their start; nil
    /// when `values` does not have one entry per variable or an entry lies outside its domain.
    ///
    /// Cost: O(variables + chambers + packets). Deterministic.
    public static func setting(_ level: PhasePrismLevel, values: [Int]) -> PrismSetting? {
        let list: [PrismVariable] = variables(level)
        guard values.count == list.count else { return nil }
        var result: PrismSetting = level.startSetting
        for index in 0..<list.count {
            let options: [Int] = domain(level, list[index])
            guard values[index] >= 0, values[index] < options.count else { return nil }
            assign(list[index], options[values[index]], in: &result)
        }
        return result
    }

    /// `setting` with `variable` turned one step in `direction`: a chamber dial wraps over 0 … 3, a harmonic moves to
    /// the next (+1) or previous (−1) entry of the sorted allowed list, cyclically. Nil for a fixed chamber, a packet
    /// with one allowed harmonic, a variable outside the level, a direction other than ±1, a setting of another
    /// length than the level's, or a harmonic not in its allowed list.
    ///
    /// Cost: O(|allowed| + chambers + packets). Deterministic; never traps.
    public static func stepped(_ level: PhasePrismLevel, _ setting: PrismSetting, variable: PrismVariable,
                               direction: Int) -> PrismSetting? {
        guard direction == 1 || direction == -1 else { return nil }
        guard setting.phases.count == level.chambers.count, setting.harmonics.count == level.packets.count else {
            return nil
        }
        var result: PrismSetting = setting
        switch variable {
        case let .chamber(chamber):
            guard chamber >= 0, chamber < level.chambers.count, level.chambers[chamber].adjustable else { return nil }
            result.phases[chamber] = quarter(quarter(setting.phases[chamber]) + direction)
        case let .harmonic(packet):
            guard packet >= 0, packet < level.packets.count, level.packets[packet].isAdjustable else { return nil }
            let allowed: [Int] = level.packets[packet].allowed
            guard let position = allowed.firstIndex(of: setting.harmonics[packet]) else { return nil }
            result.harmonics[packet] = allowed[RingTurns.stepped(position, direction: direction, count: allowed.count)]
        }
        return result
    }

    /// The fewest ±1 dial steps that turn setting `from` into setting `to`: the sum over the adjustable chambers of
    /// `RingTurns.distance` on the ring of 4 phases, plus the sum over the adjustable packets of `RingTurns.distance`
    /// between the two harmonics' indices in the sorted allowed list (a ring of |allowed| entries). Every variable
    /// turns on its own, so this equals the shortest move count of ``PhasePrismPuzzle`` between the two settings.
    ///
    /// Nil when either setting has another length than the level's, a fixed chamber or a one-harmonic packet differs
    /// between them, or a harmonic is not in its allowed list. Phases are taken modulo 4.
    ///
    /// Cost: O(chambers + packets · |allowed|). Deterministic; never traps.
    public static func dialSteps(_ level: PhasePrismLevel, from: PrismSetting, to: PrismSetting) -> Int? {
        let chambers: Int = level.chambers.count
        let packets: Int = level.packets.count
        guard from.phases.count == chambers, to.phases.count == chambers,
              from.harmonics.count == packets, to.harmonics.count == packets else { return nil }
        var steps: Int = 0
        for (index, chamber) in level.chambers.enumerated() {
            let start: Int = quarter(from.phases[index])
            let end: Int = quarter(to.phases[index])
            if chamber.adjustable {
                steps += RingTurns.distance(from: start, to: end, count: 4)
            } else if start != end {
                return nil
            }
        }
        for (index, packet) in level.packets.enumerated() {
            guard let start = packet.allowed.firstIndex(of: from.harmonics[index]),
                  let end = packet.allowed.firstIndex(of: to.harmonics[index]) else { return nil }
            if packet.isAdjustable {
                steps += RingTurns.distance(from: start, to: end, count: packet.allowed.count)
            } else if start != end {
                return nil
            }
        }
        return steps
    }

    /// Whether packet `constraint` is judged by the search prefix `prefix` (see the file header) and fails there.
    /// False for a constraint outside the packets.
    ///
    /// Cost: O(variables + chambers + one packet's readout). Deterministic; never traps.
    public static func violates(_ level: PhasePrismLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < level.packets.count else { return false }
        let partial: Partial = partialSetting(level, prefix: prefix)
        guard isJudged(level, packet: constraint, assigned: partial.assigned) else { return false }
        return packetFailure(level, partial.setting, packet: constraint) != nil
    }

    /// The lowest packet that ``violates(_:prefix:constraint:)`` reports, or nil when none does.
    ///
    /// Cost: O(packets · (variables + chambers + one packet's readout)). Deterministic; never traps.
    public static func firstViolation(_ level: PhasePrismLevel, prefix: [Int]) -> Int? {
        let partial: Partial = partialSetting(level, prefix: prefix)
        for packet in 0..<level.packets.count where isJudged(level, packet: packet, assigned: partial.assigned) {
            if packetFailure(level, partial.setting, packet: packet) != nil { return packet }
        }
        return nil
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the UTF-8 text of one line per packet and
    /// layer, packets in order and layers 1 … layers: "packet <p> layer <k>: " + the numerators of lanes 0 … lanes − 1
    /// joined by "," + LF.
    ///
    /// Cost: O(packets · layers · (lanes + chambers)). Deterministic and identical on every platform.
    public static func readoutHash(_ level: PhasePrismLevel, _ setting: PrismSetting) -> String {
        var text: String = ""
        for packet in 0..<level.packets.count {
            let light: OpticsReadout = readout(level, setting, packet: packet)
            for layer in 1...level.layers {
                var values: [String] = []
                for lane in 0..<level.lanes { values.append(String(light.numerator(layer: layer, lane: lane))) }
                text += "packet \(packet) layer \(layer): " + values.joined(separator: ",") + "\n"
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per board reachable from the start (breadth-first through `ReachableDigest`, the
    /// successors of a board every variable in ``variables(_:)`` order stepped +1, then −1):
    /// "<canonicalLine> <judge canonicalText>" + LF. Nil as soon as more than 4,096 boards are reached.
    ///
    /// Cost: O(boards · variables · judge), at most 4,097 boards. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: PhasePrismLevel) -> String? {
        let list: [PrismVariable] = variables(level)
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { board in
            board.canonicalLine + " " + judge(level, board).canonicalText + "\n"
        }, successors: { board in
            var next: [PrismSetting] = []
            for variable in list {
                if let up = stepped(level, board, variable: variable, direction: 1) { next.append(up) }
                if let down = stepped(level, board, variable: variable, direction: -1) { next.append(down) }
            }
            return next
        })
    }

    // MARK: Helpers

    /// `value` mod 4 with a non-negative remainder.
    private static func quarter(_ value: Int) -> Int {
        RingTurns.wrapped(value, count: 4)
    }

    /// The first failure of packet `packet` alone (its beads in order, then the traps in index order), or nil.
    private static func packetFailure(_ level: PhasePrismLevel, _ setting: PrismSetting,
                                      packet: Int) -> PrismJudgement? {
        let light: OpticsReadout = readout(level, setting, packet: packet)
        for bead in level.packets[packet].beads where !light.isFull(layer: bead.layer, lane: bead.lane) {
            return .beadDim(packet: packet, layer: bead.layer, lane: bead.lane,
                            numerator: light.numerator(layer: bead.layer, lane: bead.lane),
                            denominator: light.denominator(layer: bead.layer))
        }
        for index in 0..<level.traps.count {
            let trap: PrismFacet = level.traps[index]
            if !light.isDark(layer: trap.layer, lane: trap.lane) {
                return .trapLit(trap: index, packet: packet, numerator: light.numerator(layer: trap.layer,
                                                                                     lane: trap.lane),
                                denominator: light.denominator(layer: trap.layer))
            }
        }
        return nil
    }

    /// Writes `value` into the dial of `variable` in `setting`.
    private static func assign(_ variable: PrismVariable, _ value: Int, in setting: inout PrismSetting) {
        switch variable {
        case let .harmonic(packet): setting.harmonics[packet] = value
        case let .chamber(chamber): setting.phases[chamber] = value
        }
    }

    /// A search prefix read as a full setting (unassigned variables at their start) and the assigned variables.
    private struct Partial {
        let setting: PrismSetting
        let assigned: Set<PrismVariable>
    }

    /// The partial setting of `prefix` (see the file header).
    private static func partialSetting(_ level: PhasePrismLevel, prefix: [Int]) -> Partial {
        let list: [PrismVariable] = variables(level)
        var setting: PrismSetting = level.startSetting
        var assigned: Set<PrismVariable> = []
        for index in 0..<min(prefix.count, list.count) {
            let options: [Int] = domain(level, list[index])
            let value: Int = prefix[index]
            guard value >= 0, value < options.count else { continue }
            assign(list[index], options[value], in: &setting)
            assigned.insert(list[index])
        }
        return Partial(setting: setting, assigned: assigned)
    }

    /// Whether packet `packet` is judged: its harmonic fixed or assigned and every adjustable chamber of its cone
    /// assigned.
    private static func isJudged(_ level: PhasePrismLevel, packet: Int, assigned: Set<PrismVariable>) -> Bool {
        let light: PrismPacket = level.packets[packet]
        if light.isAdjustable && !assigned.contains(.harmonic(packet: packet)) { return false }
        var deep: Int = 0
        for bead in light.beads { deep = max(deep, bead.layer) }
        for trap in level.traps { deep = max(deep, trap.layer) }
        for index in 0..<level.chambers.count where level.chambers[index].adjustable {
            let chamber: PrismChamber = level.chambers[index]
            let reach: Int = chamber.layer - 1
            let inCone: Bool = chamber.layer <= deep && chamber.lane + 1 >= light.source - reach
                && chamber.lane <= light.source + reach
            if inCone && !assigned.contains(.chamber(index)) { return false }
        }
        return true
    }
}
