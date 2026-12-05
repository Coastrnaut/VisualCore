// GradientLocksmithLock — feature R03-G06-01 T-R03G0601-010 (FR-R03G0601-004 … 007, 011; SC-R03G0601-004, 007;
// clarifications 1 and 5; research D1 … D3, D5, D7, D8; analysis A1, A2; contract
// specs/r03-g06-01-domain-rules-normalized-action-cont/contracts/gradient-locksmith-core.md). The exact lock of a
// level at a setting of offsets: shown hues, turns with gear propagation, pins, the radial exclusion, the judgement and
// its prefix form, text descriptions, the readout hash and the judgement digest. CPU integer truth on the shared hue
// ring (`HueStep`), cell grid (`CellGrid`), drive tree (`DriveTree`) and ring arithmetic (`RingTurns`); the renderer
// only portrays it.
//
// Shown hue: wheel w at spoke p shows `hues[w][(p − r_w) mod S]` (the only sector index of the game, written once in
// `shown`). Turn: `level.drives.turned` with ring size S for every wheel (the turned wheel by ±1, each wheel geared on
// it by its relative sign, along the chain). Pin i holds when the outer wheel shows `pin.demand(inner:)`. Exclusion:
// every unpinned seam place (the south pairs of the level's grid, seam-major, then spoke) must show two different
// hues; east pairs (neighbouring sectors of one wheel) and diagonal places are never compared. Judgement: every pin's
// state in pin order, every conflict in seam-major, then spoke order, and the one reason of a closed lock: the first
// unmet pin, else the first conflict. Offsets of another length than the level's wheels give a closed judgement in
// which no pin holds (a missing offset reads as 0), never a trap.
//
// Prefix form (for `ProductSearch`): `firstViolation(throughWheel: k)` judges only the pins and seam places between
// wheels 0 … k; its constraint index is i for pin i and pins.count + s · S + p for seam place (s, p).
// `prefixOffsets` turns the values of the first free wheels (in wheel order) into offsets: each set free wheel moves
// from its start to its value with its followers; k is the next free wheel's index minus 1 (W − 1 when all are set).
//
// Readout hash: `StableHash.sha256Hex` of one byte per shown hue (raw value 0 … 11): spokes 0 … S − 1, and for each
// spoke the wheels core outward (`CellGrid.columnCells`). Judgement digest: breadth-first from the start offsets over
// the puzzle moves (each free wheel in wheel order, +1 then −1; each new board once), nil as soon as more than 4,096
// boards are reached; otherwise `StableHash.sha256Hex` of the UTF-8 text of one LF-terminated line per board in
// visiting order: `<offsets>|<pins>|<conflicts>|<reason>`, offsets comma-separated, each pin `<inner>.<outer>.<0|1>`
// comma-separated, conflicts `<seam>.<spoke>` joined by ";", the reason `pin.<seam>.<spoke>`,
// `conflict.<seam>.<spoke>` or `-` when open.
//
// Text: a pin reads "Pin 0, seam 0, spoke 0: needs 6 steps from hue 0 (circle, one mark) to hue 6 (square, one
// mark); shows hue 7 (square, two marks); unmet" (`HueStep.name` carries the glyph text); a wheel reads "Wheel 3,
// geared on wheel 1 against it, offset 5 of 6, 1 turn backward from its start", where the turns are the shorter way
// (`RingTurns.plan`, +1 "forward" on a tie, "at its start" for none).

import Foundation
import VisualCoreMath

/// Every wheel's offset, in wheel order: the puzzle state and the play's board.
///
/// Ranges (for boards of a level): one entry per wheel, each 0 … S − 1, wheel 0 always 0, geared wheels included
/// (clarification 5). The lock never traps on other values. Cost: O(W). Deterministic.
public struct LockOffsets: Sendable, Hashable, Codable {
    /// The offset r_w of every wheel w.
    public var wheels: [Int]

    /// The offsets `wheels`, unchecked. Cost: O(W).
    public init(wheels: [Int]) {
        self.wheels = wheels
    }
}

/// The one reason a lock is closed: the first unmet pin, else the first seam place in conflict.
///
/// Cost: O(1). Deterministic.
public enum LockReason: Sendable, Hashable, Codable {
    /// The pin at seam place (`seam`, `spoke`) is unmet (the first in pin order).
    case pinUnmet(seam: Int, spoke: Int)
    /// The unpinned seam place (`seam`, `spoke`) shows one hue on both sides (seam-major, then spoke order).
    case conflict(seam: Int, spoke: Int)
}

/// The state of one pin at a setting: the hues on both sides and whether it holds.
///
/// Cost: O(1). Deterministic.
public struct LockPinState: Sendable, Hashable {
    /// The pin's index in the level's pin order.
    public let pin: Int
    /// The hue the inner wheel (`seam`) shows at the pin's spoke.
    public let inner: HueStep
    /// The hue the outer wheel (`seam + 1`) shows at the pin's spoke.
    public let outer: HueStep
    /// Whether `outer` is the pin's demand of `inner`.
    public let holds: Bool

    /// The state of pin `pin`, unchecked. Cost: O(1).
    public init(pin: Int, inner: HueStep, outer: HueStep, holds: Bool) {
        self.pin = pin
        self.inner = inner
        self.outer = outer
        self.holds = holds
    }
}

/// The full judgement of one setting: every pin's state, every conflict and the reported reason.
///
/// Ranges: `pins` one entry per pin in pin order; `conflicts` every unpinned seam place showing one hue on both sides,
/// as ``LockReason/conflict(seam:spoke:)``, seam-major, then spoke. Cost: O(1) per property. Deterministic.
public struct LockJudgement: Sendable, Equatable {
    /// Every pin's state, in pin order.
    public let pins: [LockPinState]
    /// Every conflicting unpinned seam place, seam-major, then spoke.
    public let conflicts: [LockReason]
    /// The reported reason, or nil when the lock is open.
    public let reason: LockReason?

    /// The judgement of the given parts, unchecked. Cost: O(1).
    public init(pins: [LockPinState], conflicts: [LockReason], reason: LockReason?) {
        self.pins = pins
        self.conflicts = conflicts
        self.reason = reason
    }

    /// True when every pin holds and no unpinned seam place conflicts (no reason). Cost: O(1). Deterministic.
    public var isOpen: Bool { reason == nil }
}

/// The first violated constraint of a prefix judgement, with the stable integer index `ProductSearch` reports.
///
/// Ranges: `constraint` is i for pin i, and pins.count + s · S + p for the seam place (s, p). Cost: O(1).
/// Deterministic.
public struct LockViolation: Sendable, Hashable {
    /// The violated pin or seam place.
    public let reason: LockReason
    /// The constraint index: pin i → i; seam place (s, p) → pins.count + s · S + p.
    public let constraint: Int

    /// The violation of `reason` at index `constraint`, unchecked. Cost: O(1).
    public init(reason: LockReason, constraint: Int) {
        self.reason = reason
        self.constraint = constraint
    }
}

/// The exact lock of a Gradient Locksmith level: pure functions of the level and a setting of offsets.
public enum GradientLocksmithLock {
    /// The largest number of boards ``judgementDigest(_:)`` visits: 4,096.
    public static let digestLimit: Int = 4_096

    /// The hue wheel `wheel` shows at spoke `spoke`: `hues[w][(p − r_w) mod S]` with a non-negative remainder, r_w
    /// the wheel's entry of `offsets` (0 when `offsets` has no such entry).
    ///
    /// Range: `wheel` 0 ..< W (a precondition); any `spoke` and offset. Cost: O(1). Deterministic and exact.
    public static func shown(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int,
                             spoke: Int) -> HueStep {
        precondition(wheel >= 0 && wheel < level.wheels.count, "wheel \(wheel) outside the lock")
        let s: Int = level.sectors
        let offset: Int = wheel < offsets.wheels.count ? offsets.wheels[wheel] : 0
        var sector: Int = (spoke % s - offset % s) % s
        if sector < 0 { sector += s }
        return level.wheels[wheel].hues[sector]
    }

    /// The offsets after wheel `wheel` turns by `direction`: `level.drives.turned` with ring size S for every wheel,
    /// so every wheel geared on it (along the chain) moves by its relative sign times `direction`, all reduced into
    /// 0 … S − 1. The play and the puzzle turn only free wheels by ±1; this function does not refuse other wheels.
    /// Returns `offsets` unchanged for a wheel outside the lock or offsets of another length.
    ///
    /// Range: |direction| below Int.max / 2. Cost: O(W · depth), at most 6 offsets touched. Deterministic; never
    /// traps.
    public static func turned(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int,
                              by direction: Int) -> LockOffsets {
        guard offsets.wheels.count == level.wheels.count, wheel >= 0, wheel < level.wheels.count else {
            return offsets
        }
        return LockOffsets(wheels: level.drives.turned(offsets.wheels, node: wheel, by: direction,
                                                       moduli: level.moduli))
    }

    /// The judgement of `offsets`: every pin's state, every conflict and the reported reason (the first unmet pin in
    /// pin order, else the first conflict). Offsets of another length than the level's wheels give a closed
    /// judgement in which no pin holds.
    ///
    /// Cost: O(pins + W · S), at most 60 pins and 60 seam places. Deterministic; depends only on the level and the
    /// offsets; never traps.
    public static func judge(_ level: GradientLocksmithLevel, offsets: LockOffsets) -> LockJudgement {
        let whole: Bool = offsets.wheels.count == level.wheels.count
        var states: [LockPinState] = []
        states.reserveCapacity(level.pins.count)
        var reason: LockReason? = nil
        for index in 0..<level.pins.count {
            let pin: LockPin = level.pins[index]
            let inner: HueStep = shown(level, offsets: offsets, wheel: pin.seam, spoke: pin.spoke)
            let outer: HueStep = shown(level, offsets: offsets, wheel: pin.seam + 1, spoke: pin.spoke)
            let holds: Bool = whole && outer == pin.demand(inner: inner)
            states.append(LockPinState(pin: index, inner: inner, outer: outer, holds: holds))
            if !holds, reason == nil { reason = .pinUnmet(seam: pin.seam, spoke: pin.spoke) }
        }
        var found: [LockReason] = []
        for pair in level.seamPairs where level.pinAtCell[pair.first] == nil {
            let seam: Int = level.grid.row(of: pair.first)
            let spoke: Int = level.grid.column(of: pair.first)
            if shown(level, offsets: offsets, wheel: seam, spoke: spoke)
                == shown(level, offsets: offsets, wheel: seam + 1, spoke: spoke) {
                found.append(.conflict(seam: seam, spoke: spoke))
            }
        }
        if reason == nil, let first = found.first { reason = first }
        return LockJudgement(pins: states, conflicts: found, reason: reason)
    }

    /// The first violated pin or seam place among wheels 0 … `k` (pins and seam places whose outer wheel is at most
    /// `k`): the first unmet pin in pin order, else the first conflict in seam-major, then spoke order; nil when none
    /// is violated. At k ≥ W − 1 its reason equals ``judge(_:offsets:)``'s reason. Offsets of another length make
    /// every pin in range unmet.
    ///
    /// Range: any `k` (below 1 nothing is judged). Cost: O(pins + W · S). Deterministic; never traps.
    public static func firstViolation(_ level: GradientLocksmithLevel, offsets: LockOffsets,
                                      throughWheel k: Int) -> LockViolation? {
        let whole: Bool = offsets.wheels.count == level.wheels.count
        for index in 0..<level.pins.count {
            let pin: LockPin = level.pins[index]
            guard pin.seam + 1 <= k else { break }
            let inner: HueStep = shown(level, offsets: offsets, wheel: pin.seam, spoke: pin.spoke)
            let outer: HueStep = shown(level, offsets: offsets, wheel: pin.seam + 1, spoke: pin.spoke)
            if !whole || outer != pin.demand(inner: inner) {
                return LockViolation(reason: .pinUnmet(seam: pin.seam, spoke: pin.spoke), constraint: index)
            }
        }
        for pair in level.seamPairs {
            let seam: Int = level.grid.row(of: pair.first)
            guard seam + 1 <= k else { break }
            guard level.pinAtCell[pair.first] == nil else { continue }
            let spoke: Int = level.grid.column(of: pair.first)
            if shown(level, offsets: offsets, wheel: seam, spoke: spoke)
                == shown(level, offsets: offsets, wheel: seam + 1, spoke: spoke) {
                return LockViolation(reason: .conflict(seam: seam, spoke: spoke),
                                     constraint: level.pins.count + pair.first)
            }
        }
        return nil
    }

    /// The offsets fixed by a search prefix and the last wheel they decide: `values[i]` is the offset of the i-th free
    /// wheel (wheel order); each set free wheel moves from its start to its value (reduced into 0 … S − 1) and drags
    /// its followers by their signs; every other wheel keeps its start. `throughWheel` is the next free wheel's index
    /// minus 1, or W − 1 when every free wheel is set; every wheel up to it is exact (drivers are nearer the core).
    /// Values beyond the free wheel count are ignored.
    ///
    /// Range: values with |value| below Int.max / 4. Cost: O(free · W · depth). Deterministic.
    public static func prefixOffsets(_ level: GradientLocksmithLevel,
                                     free values: [Int]) -> (offsets: LockOffsets, throughWheel: Int) {
        let free: [Int] = level.freeWheels
        let set: Int = min(values.count, free.count)
        var offsets: [Int] = level.startOffsets.wheels
        for index in 0..<set {
            let wheel: Int = free[index]
            offsets = level.drives.turned(offsets, node: wheel, by: values[index] - offsets[wheel],
                                          moduli: level.moduli)
        }
        let through: Int = set < free.count ? free[set] - 1 : level.wheels.count - 1
        return (offsets: LockOffsets(wheels: offsets), throughWheel: through)
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of one byte per shown hue: spokes
    /// 0 … S − 1, each spoke's wheels from the core outward.
    ///
    /// Cost: O(W · S), at most 72 bytes. Deterministic and identical on every platform.
    public static func readoutHash(_ level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(level.grid.count)
        for spoke in 0..<level.sectors {
            for cell in level.grid.columnCells(spoke) {
                let hue: HueStep = shown(level, offsets: offsets, wheel: level.grid.row(of: cell), spoke: spoke)
                bytes.append(UInt8(hue.rawValue))
            }
        }
        return StableHash.sha256Hex(bytes)
    }

    /// The SHA-256 of the canonical text of every board reachable from the start by puzzle moves (each free wheel in
    /// wheel order, +1 then −1; breadth-first, each new board once; see the file header for the line format); nil as
    /// soon as more than ``digestLimit`` (4,096) boards are reached.
    ///
    /// Cost: O(boards · free · (W · depth + pins + W · S)), at most 4,097 boards. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: GradientLocksmithLevel) -> String? {
        var moves: [(wheel: Int, direction: Int)] = []
        for wheel in level.freeWheels {
            moves.append((wheel: wheel, direction: 1))
            moves.append((wheel: wheel, direction: -1))
        }
        let start: LockOffsets = level.startOffsets
        var seen: Set<LockOffsets> = [start]
        var queue: [LockOffsets] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let board: LockOffsets = queue[head]
            head += 1
            text += digestLine(offsets: board, judgement: judge(level, offsets: board))
            for move in moves {
                let next: LockOffsets = turned(level, offsets: board, wheel: move.wheel, by: move.direction)
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > digestLimit { return nil }
                queue.append(next)
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The text of pin `pin` at `offsets`: its index, seam, spoke and δ, the inner hue and the demanded hue, the hue
    /// the outer wheel shows (each with `HueStep.name`, which spells out the glyph) and "holds" or "unmet"; "No pin
    /// <pin>" for an index outside the pins. See the file header for an example.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public static func describe(_ level: GradientLocksmithLevel, offsets: LockOffsets, pin: Int) -> String {
        guard pin >= 0, pin < level.pins.count else { return "No pin \(pin)" }
        let state: LockPinState = judge(level, offsets: offsets).pins[pin]
        let lockPin: LockPin = level.pins[pin]
        let demand: HueStep = lockPin.demand(inner: state.inner)
        return "Pin \(pin), seam \(lockPin.seam), spoke \(lockPin.spoke): needs \(lockPin.delta) steps from "
            + "\(state.inner.name) to \(demand.name); shows \(state.outer.name); "
            + (state.holds ? "holds" : "unmet")
    }

    /// The text of wheel `wheel` at `offsets`: its index, kind ("fixed", "free" or "geared on wheel <d> with it" /
    /// "against it"), its offset of S, and the shorter-way turns from its start (`RingTurns.plan`: "<n> turn(s)
    /// forward" for +1, "backward" for −1, "at its start" for none); "No wheel <wheel>" for a wheel outside the lock
    /// or offsets of another length. See the file header for an example.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public static func describe(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int) -> String {
        guard wheel >= 0, wheel < level.wheels.count, offsets.wheels.count == level.wheels.count else {
            return "No wheel \(wheel)"
        }
        let lockWheel: LockWheel = level.wheels[wheel]
        let offset: Int = offsets.wheels[wheel]
        let kind: String
        switch lockWheel.kind {
        case .fixed: kind = "fixed"
        case .free: kind = "free"
        case .geared:
            let side: String = lockWheel.sign == -1 ? "against it" : "with it"
            kind = "geared on wheel \(lockWheel.driver ?? 0) \(side)"
        }
        let plan: (delta: Int, count: Int) = RingTurns.plan(from: lockWheel.start, to: offset, count: level.sectors)
        let turns: String
        if plan.count == 0 {
            turns = "at its start"
        } else {
            let noun: String = plan.count == 1 ? "turn" : "turns"
            let way: String = plan.delta == 1 ? "forward" : "backward"
            turns = "\(plan.count) \(noun) \(way) from its start"
        }
        return "Wheel \(wheel), \(kind), offset \(offset) of \(level.sectors), \(turns)"
    }

    /// One LF-terminated digest line of a board and its judgement (see the file header for the format).
    static func digestLine(offsets: LockOffsets, judgement: LockJudgement) -> String {
        var pinTexts: [String] = []
        for state in judgement.pins {
            pinTexts.append("\(state.inner.rawValue).\(state.outer.rawValue).\(state.holds ? 1 : 0)")
        }
        var conflictTexts: [String] = []
        for conflict in judgement.conflicts { conflictTexts.append(placeText(conflict)) }
        let reason: String
        switch judgement.reason {
        case .none: reason = "-"
        case let .pinUnmet(seam, spoke)?: reason = "pin.\(seam).\(spoke)"
        case let .conflict(seam, spoke)?: reason = "conflict.\(seam).\(spoke)"
        }
        var offsetTexts: [String] = []
        for offset in offsets.wheels { offsetTexts.append(String(offset)) }
        return offsetTexts.joined(separator: ",") + "|" + pinTexts.joined(separator: ",") + "|"
            + conflictTexts.joined(separator: ";") + "|" + reason + "\n"
    }

    /// The digest text of a seam place: `<seam>.<spoke>`.
    private static func placeText(_ reason: LockReason) -> String {
        switch reason {
        case let .pinUnmet(seam, spoke): "\(seam).\(spoke)"
        case let .conflict(seam, spoke): "\(seam).\(spoke)"
        }
    }
}
