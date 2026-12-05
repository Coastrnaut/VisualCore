// GradientLocksmithLevel — feature R03-G06-01 T-R03G0601-008 (FR-R03G0601-001 … 006; SC-R03G0601-001, 002;
// clarifications 1 and 5; research D1 … D3, D9, D10; contract
// specs/r03-g06-01-domain-rules-normalized-action-cont/contracts/gradient-locksmith-core.md). An immutable, checked
// Gradient Locksmith level: a lock of W concentric wheels (row 0 the fixed core) painted with S sectors each, its
// pins on the seams between neighbouring wheels, the move budget and the hold length (8).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters; sectors S 3 … 12; wheels 2 … 6, innermost first, each
// with a painting of S hues 0 … 11 (sector 0 … S − 1; neighbouring sectors differ, sector S − 1 next to sector 0
// included; no turn of 1 … S − 1 maps the painting onto itself), a kind (fixed, free or geared), a driver and a sign
// ±1 exactly for a geared wheel, and a start 0 … S − 1 (0 for a fixed wheel); wheel 0 fixed and at least one free
// wheel; every driver a wheel of the lock with a smaller index that is not fixed, and gear chains of at most 4 links;
// pins 1 … 60, seam 0 … W − 2, spoke 0 … S − 1, delta 1 … 11, sorted by seam, then spoke, one per seam place; between
// two fixed wheels no unmet pin and no unpinned seam place showing one hue on both sides; budget 1 … 60; hold 8; the
// start offsets must not already open the lock.
//
// Validation order (plan §Fail-closed): schema, id, sectors, wheel count, each wheel in order (painting length, hues,
// neighbouring sectors, aperiodicity, kind, driver, sign, start), the core fixed, at least one free wheel, the drive
// tree (each geared wheel in order: driver range, nearer the core, not fixed; then each wheel's chain length in order),
// pins (the count, then per pin seam, spoke, delta, duplicate, order), fixed seams (seam-major, then spoke), budget,
// hold, and the start not already open. The first bad value throws a ``GradientLocksmithError`` whose `reasonCode` is
// "r3-g06." + its field.
//
// Gear chains: wheel 0 is fixed and a fixed wheel never drives, so with at most 6 wheels a chain has at most 4 links
// (free wheel 1 driving 2, 3, 4 and 5 in turn); the chain check is kept as a guard of the stated limit.
//
// Stored form: JSON schema 1 (`JSONEncoder` with `.sortedKeys`, no whitespace) plus one LF. Keys `budget`,
// `certifiedImpossible`, `hold`, `id`, `pins`, `schema`, `sectors`, `wheels`; a wheel is {hues, kind, start} plus
// `driver` and `sign` only for a geared wheel, with the kind's raw name and plain integer hues; a pin is {delta, seam,
// spoke}. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON →
// `encoding("unreadable")`; schema other than 1 → `schema(n)`; a missing or mistyped field → `encoding("unreadable")`;
// then the validation order above, where a hue outside 0 … 11 is `wheel(index, "hue")` and an unknown kind
// `wheel(index, "kind")`; bytes that differ from the canonical encoding of the decoded level (a `null` driver, an
// unknown key, whitespace, another key order or line ending) → `encoding("noncanonical")`. Modelled on Color Alchemy
// Spires (R03-G05-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The kind of one wheel: the fixed core or another wheel that never turns, a free wheel with a handle, or a geared
/// wheel that follows its driver.
///
/// Stored by its raw name. Cost: O(1). Deterministic.
public enum WheelKind: String, Sendable, Codable, CaseIterable {
    /// Never turns; its start is 0. Wheel 0 (the core) is always fixed.
    case fixed
    /// Has a handle: the player turns it by ±1, dragging every wheel geared on it.
    case free
    /// Has no handle: turns whenever its driver turns, by the driver's step times its sign.
    case geared
}

/// One wheel of the lock: its painting, kind, gear link and starting offset.
///
/// Ranges (checked by the level): `hues` S entries (sector 0 … S − 1); `driver` and `sign` (±1) present exactly for a
/// geared wheel, the driver a smaller wheel index that is not fixed; `start` 0 … S − 1, 0 for a fixed wheel. Encodes
/// as {driver?, hues, kind, sign?, start} with plain integer hues; `driver` and `sign` are omitted when nil.
/// Cost: O(S). Deterministic.
public struct LockWheel: Sendable, Equatable, Codable {
    /// The painting: the hue of sector 0 … S − 1.
    public let hues: [HueStep]
    /// The wheel's kind.
    public let kind: WheelKind
    /// The wheel this geared wheel follows, or nil for a fixed or free wheel.
    public let driver: Int?
    /// The gear sign σ (+1 with the driver, −1 against it) of a geared wheel, or nil for a fixed or free wheel.
    public let sign: Int?
    /// The starting offset, 0 … S − 1 (0 for a fixed wheel).
    public let start: Int

    /// The wheel painted `hues` of `kind`, following `driver` with `sign` (geared only), starting at `start`,
    /// unchecked (levels check it). Cost: O(S).
    public init(hues: [HueStep], kind: WheelKind, driver: Int? = nil, sign: Int? = nil, start: Int = 0) {
        self.hues = hues
        self.kind = kind
        self.driver = driver
        self.sign = sign
        self.start = start
    }
}

/// One pin: a lit notch on seam `seam` (between wheel `seam` and wheel `seam + 1`) at spoke `spoke`, holding when the
/// outer wheel shows the inner wheel's hue plus `delta` on the shared hue ring.
///
/// Ranges (checked by the level): `seam` 0 … W − 2, `spoke` 0 … S − 1, `delta` 1 … 11 (11 is a turn of −1).
/// Encodes as {delta, seam, spoke}. Cost: O(1). Deterministic.
public struct LockPin: Sendable, Equatable, Codable {
    /// The seam index: the pin sits between wheel `seam` and wheel `seam + 1`.
    public let seam: Int
    /// The spoke index, 0 … S − 1.
    public let spoke: Int
    /// The transfer δ in hue steps, 1 … 11.
    public let delta: Int

    /// The pin on `seam` at `spoke` with transfer `delta`, unchecked (levels check it). Cost: O(1).
    public init(seam: Int, spoke: Int, delta: Int) {
        self.seam = seam
        self.spoke = spoke
        self.delta = delta
    }

    /// The hue the outer wheel must show when the inner wheel shows `inner`: `inner.adding(delta)` on the shared hue
    /// ring (any `delta`, reduced modulo 12). Cost: O(1). Deterministic.
    public func demand(inner: HueStep) -> HueStep {
        inner.adding(delta)
    }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
public enum GradientLocksmithError: ReasonCodedError, Sendable, Equatable {
    /// The schema is not 1 (the value found).
    case schema(Int)
    /// The id is not a lowercase slug [a-z0-9-] of 1 … 64 characters (the id found).
    case id(String)
    /// The sector count is outside 3 … 12 (the value found).
    case sectors(Int)
    /// The wheel count is outside 2 … 6 (the value found).
    case wheels(Int)
    /// Wheel `index` is refused: "length" (a painting of other than S hues), "hue" (a hue outside 0 … 11),
    /// "neighbours" (two neighbouring sectors, sector S − 1 and sector 0 included, carry one hue), "periodic" (a turn
    /// of 1 … S − 1 maps the painting onto itself), "kind" (an unknown stored kind), "driver" (a driver on a wheel that
    /// is not geared, or none on a geared wheel), "sign" (a sign on a wheel that is not geared, or a geared wheel's
    /// sign missing or not ±1) or "start" (outside 0 … S − 1, or not 0 on a fixed wheel).
    case wheel(index: Int, reason: String)
    /// Wheel 0 (the core) is not fixed.
    case core
    /// No wheel is free (nothing can be turned).
    case noFreeWheel
    /// The drive of geared wheel `wheel` is refused: "range" (the driver is not a wheel of the lock), "nearer" (the
    /// driver's index is not smaller than the wheel's, itself included), "fixed" (the driver is fixed: a jammed train)
    /// or "chain" (more than 4 links from the wheel to its free root).
    case drive(wheel: Int, reason: String)
    /// Pin `index` is refused (the pin count itself for "count"): "count" (not 1 … 60 pins), "seam" (outside
    /// 0 … W − 2), "spoke" (outside 0 … S − 1), "delta" (outside 1 … 11), "duplicate" (the seam place of the previous
    /// pin) or "order" (before the previous pin in seam, then spoke order).
    case pin(index: Int, reason: String)
    /// Between two fixed wheels, seam place (`seam`, `spoke`) holds an unmet pin or shows one hue on both sides
    /// unpinned (an unwinnable lock).
    case fixedSeam(seam: Int, spoke: Int)
    /// The budget is outside 1 … 60 (the value found).
    case budget(Int)
    /// The hold is not 8 (the value found).
    case hold(Int)
    /// The start offsets already open the lock (nothing to do).
    case startSolved
    /// The stored bytes are unreadable ("unreadable") or not canonical ("noncanonical").
    case encoding(String)

    /// The stable reason code: "r3-g06.schema", "r3-g06.id", "r3-g06.sectors", "r3-g06.wheels", "r3-g06.wheel",
    /// "r3-g06.core", "r3-g06.free", "r3-g06.drive", "r3-g06.pin", "r3-g06.fixed", "r3-g06.budget", "r3-g06.hold",
    /// "r3-g06.start" or "r3-g06.encoding". Cost: O(1). Deterministic.
    public var reasonCode: String {
        switch self {
        case .schema: "r3-g06.schema"
        case .id: "r3-g06.id"
        case .sectors: "r3-g06.sectors"
        case .wheels: "r3-g06.wheels"
        case .wheel: "r3-g06.wheel"
        case .core: "r3-g06.core"
        case .noFreeWheel: "r3-g06.free"
        case .drive: "r3-g06.drive"
        case .pin: "r3-g06.pin"
        case .fixedSeam: "r3-g06.fixed"
        case .budget: "r3-g06.budget"
        case .hold: "r3-g06.hold"
        case .startSolved: "r3-g06.start"
        case .encoding: "r3-g06.encoding"
        }
    }
}

/// A checked Gradient Locksmith level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct GradientLocksmithLevel: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The opening glow in ticks an open lock is shown for: 8 (reported, never waited for).
    public static let hold: Int = 8
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The longest gear chain: 4 links from a geared wheel to its free root.
    public static let maxChain: Int = 4
    /// The sector count range: 3 … 12.
    public static let sectorRange: ClosedRange<Int> = 3...12
    /// The wheel count range: 2 … 6 (the core included).
    public static let wheelRange: ClosedRange<Int> = 2...6
    /// The pin count range: 1 … 60.
    public static let pinRange: ClosedRange<Int> = 1...60
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60
    /// The pin transfer range in hue steps: 1 … 11.
    static let deltaRange: ClosedRange<Int> = 1...11

    /// The stored-form schema of this level: always 1.
    public let schema: Int
    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The sector count S, 3 … 12, the same for every wheel (and the number of spokes).
    public let sectors: Int
    /// The wheels, innermost (the fixed core) first, 2 … 6.
    public let wheels: [LockWheel]
    /// The pins, 1 … 60, sorted by seam, then spoke (the order of the reported reason).
    public let pins: [LockPin]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// The hold length: always 8.
    public let hold: Int
    /// True only in negative fixtures: a solver proved that no setting of the turnable wheels opens the lock.
    public let certifiedImpossible: Bool
    /// The lock face as a shared cell grid: rows = wheels (row 0 the core), columns = spokes; cell = wheel · S + spoke.
    public let grid: CellGrid
    /// The gear train: a geared wheel follows its driver with its sign; fixed and free wheels are roots (+1).
    public let drives: DriveTree
    /// The seam places as the south pairs of `grid.pairs` (seam-major, then spoke); pair.first is seam · S + spoke.
    let seamPairs: [CellPair]
    /// For each cell of `grid`, the index of the pin whose inner side it is, or nil (no pin at that seam place).
    let pinAtCell: [Int?]
    /// The ring size of every wheel (S, one entry per wheel), the moduli of `drives.turned`.
    let moduli: [Int]

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(W · S² + pins + W · S) plus one judgement of the start. Deterministic.
    /// - Throws: the first ``GradientLocksmithError`` in that order.
    public init(id: String, sectors: Int, wheels: [LockWheel], pins: [LockPin], budget: Int,
                certifiedImpossible: Bool = false, hold: Int = 8, schema: Int = 1) throws(GradientLocksmithError) {
        var rawWheels: [StoredWheel] = []
        for wheel in wheels { rawWheels.append(StoredWheel(wheel)) }
        let checked: (grid: CellGrid, drives: DriveTree) = try Self.check(
            schema: schema, id: id, sectors: sectors, wheels: rawWheels, pins: pins, budget: budget, hold: hold)
        self.schema = schema
        self.id = id
        self.sectors = sectors
        self.wheels = wheels
        self.pins = pins
        self.budget = budget
        self.hold = hold
        self.certifiedImpossible = certifiedImpossible
        self.grid = checked.grid
        self.drives = checked.drives
        self.seamPairs = Self.southPairs(checked.grid)
        var pinAtCell: [Int?] = Array(repeating: nil, count: checked.grid.count)
        for index in 0..<pins.count {
            if let cell = checked.grid.index(row: pins[index].seam, column: pins[index].spoke) {
                pinAtCell[cell] = index
            }
        }
        self.pinAtCell = pinAtCell
        self.moduli = Array(repeating: sectors, count: wheels.count)
        if GradientLocksmithLock.judge(self, offsets: startOffsets).isOpen { throw .startSolved }
    }

    /// Every wheel's starting offset, in wheel order (wheel 0 always 0). Cost: O(W). Deterministic.
    public var startOffsets: LockOffsets {
        var result: [Int] = []
        result.reserveCapacity(wheels.count)
        for wheel in wheels { result.append(wheel.start) }
        return LockOffsets(wheels: result)
    }

    /// The indices of the free wheels, ascending (at least one). Cost: O(W). Deterministic.
    public var freeWheels: [Int] {
        var result: [Int] = []
        for index in 0..<wheels.count where wheels[index].kind == .free { result.append(index) }
        return result
    }

    /// The canonical stored form: `JSONEncoder` with `.sortedKeys` (no whitespace) followed by one LF.
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        var data: Data
        do {
            data = try Self.encoder.encode(Stored(level: self))
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, schema, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus one judgement of the start. Deterministic.
    /// - Throws: ``GradientLocksmithError/encoding(_:)`` with "unreadable" or "noncanonical",
    ///   ``GradientLocksmithError/schema(_:)`` or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(GradientLocksmithError) -> GradientLocksmithLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .encoding("unreadable") }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .encoding("unreadable") }
        _ = try check(schema: stored.schema, id: stored.id, sectors: stored.sectors, wheels: stored.wheels,
                      pins: stored.pins, budget: stored.budget, hold: stored.hold)
        var wheels: [LockWheel] = []
        for raw in stored.wheels {
            guard let kind = WheelKind(rawValue: raw.kind) else {
                preconditionFailure("a checked wheel kind is always known")
            }
            var hues: [HueStep] = []
            for value in raw.hues {
                guard let hue = HueStep(value) else { preconditionFailure("a checked hue is always 0 … 11") }
                hues.append(hue)
            }
            wheels.append(LockWheel(hues: hues, kind: kind, driver: raw.driver, sign: raw.sign, start: raw.start))
        }
        let level: GradientLocksmithLevel = try GradientLocksmithLevel(
            id: stored.id, sectors: stored.sectors, wheels: wheels, pins: stored.pins, budget: stored.budget,
            certifiedImpossible: stored.certifiedImpossible, hold: stored.hold, schema: stored.schema)
        guard level.canonicalData() == data else { throw .encoding("noncanonical") }
        return level
    }

    // MARK: Stored form

    /// The canonical encoder: sorted keys, no whitespace.
    static var encoder: JSONEncoder {
        let e: JSONEncoder = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// The schema alone, read first.
    private struct Probe: Decodable {
        let schema: Int
    }

    /// A wheel in its stored form {driver?, hues, kind, sign?, start}, hues and kind unchecked.
    struct StoredWheel: Codable, Equatable {
        let hues: [Int]
        let kind: String
        let driver: Int?
        let sign: Int?
        let start: Int

        init(_ wheel: LockWheel) {
            var values: [Int] = []
            for hue in wheel.hues { values.append(hue.rawValue) }
            hues = values
            kind = wheel.kind.rawValue
            driver = wheel.driver
            sign = wheel.sign
            start = wheel.start
        }
    }

    /// Every stored field.
    private struct Stored: Codable {
        let schema: Int
        let id: String
        let sectors: Int
        let wheels: [StoredWheel]
        let pins: [LockPin]
        let budget: Int
        let hold: Int
        let certifiedImpossible: Bool

        init(level: GradientLocksmithLevel) {
            schema = level.schema
            id = level.id
            sectors = level.sectors
            var rawWheels: [StoredWheel] = []
            for wheel in level.wheels { rawWheels.append(StoredWheel(wheel)) }
            wheels = rawWheels
            pins = level.pins
            budget = level.budget
            hold = level.hold
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Validation

    /// Every rule of the file header's order except the open start (which needs the built level); returns the lock's
    /// grid and drive tree.
    private static func check(schema: Int, id: String, sectors: Int, wheels: [StoredWheel], pins: [LockPin],
                              budget: Int,
                              hold: Int) throws(GradientLocksmithError) -> (grid: CellGrid, drives: DriveTree) {
        guard schema == Self.schema else { throw .schema(schema) }
        try checkID(id)
        guard sectorRange.contains(sectors) else { throw .sectors(sectors) }
        guard wheelRange.contains(wheels.count) else { throw .wheels(wheels.count) }
        for index in 0..<wheels.count { try checkWheel(wheels[index], index: index, sectors: sectors) }
        guard wheels[0].kind == WheelKind.fixed.rawValue else { throw .core }
        var free: Bool = false
        for wheel in wheels where wheel.kind == WheelKind.free.rawValue { free = true }
        guard free else { throw .noFreeWheel }
        let drives: DriveTree = try checkDrives(wheels)
        guard let grid = CellGrid(rows: wheels.count, columns: sectors) else {
            preconditionFailure("2 … 6 wheels of 3 … 12 sectors always form a grid")
        }
        try checkPins(pins, wheels: wheels.count, sectors: sectors)
        try checkFixedSeams(wheels, pins: pins, grid: grid)
        guard budgetRange.contains(budget) else { throw .budget(budget) }
        guard hold == Self.hold else { throw .hold(hold) }
        return (grid: grid, drives: drives)
    }

    /// Refuses an id that is not 1 … 64 characters of [a-z0-9-].
    private static func checkID(_ id: String) throws(GradientLocksmithError) {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxIDLength else { throw .id(id) }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { throw .id(id) }
        }
    }

    /// Refuses, for wheel `index`: a painting of other than `sectors` hues, a hue outside 0 … 11, equal neighbouring
    /// sectors (S − 1 next to 0 included), a periodic painting, an unknown kind, a driver or sign where the kind does
    /// not allow one (or a geared wheel without them, or a sign not ±1), a start outside 0 … S − 1 or not 0 when fixed.
    private static func checkWheel(_ wheel: StoredWheel, index: Int,
                                   sectors: Int) throws(GradientLocksmithError) {
        let hues: [Int] = wheel.hues
        guard hues.count == sectors else { throw .wheel(index: index, reason: "length") }
        for value in hues where HueStep(value) == nil { throw .wheel(index: index, reason: "hue") }
        for sector in 0..<sectors {
            let next: Int = sector + 1 < sectors ? sector + 1 : 0
            guard hues[sector] != hues[next] else { throw .wheel(index: index, reason: "neighbours") }
        }
        for turn in 1..<sectors {
            let rotated: [Int] = Array(hues[turn...]) + Array(hues[..<turn])
            guard rotated != hues else { throw .wheel(index: index, reason: "periodic") }
        }
        guard let kind = WheelKind(rawValue: wheel.kind) else { throw .wheel(index: index, reason: "kind") }
        if kind == .geared {
            guard wheel.driver != nil else { throw .wheel(index: index, reason: "driver") }
            guard let sign = wheel.sign, sign == 1 || sign == -1 else { throw .wheel(index: index, reason: "sign") }
        } else {
            guard wheel.driver == nil else { throw .wheel(index: index, reason: "driver") }
            guard wheel.sign == nil else { throw .wheel(index: index, reason: "sign") }
        }
        guard wheel.start >= 0, wheel.start < sectors else { throw .wheel(index: index, reason: "start") }
        if kind == .fixed, wheel.start != 0 { throw .wheel(index: index, reason: "start") }
    }

    /// Refuses, for each geared wheel in order, a driver outside the lock, a driver not nearer the core (itself
    /// included) or a fixed driver; then, for each wheel in order, a chain of more than 4 links. Returns the tree.
    private static func checkDrives(_ wheels: [StoredWheel]) throws(GradientLocksmithError) -> DriveTree {
        var parents: [Int?] = []
        var signs: [Int] = []
        for index in 0..<wheels.count {
            let wheel: StoredWheel = wheels[index]
            guard wheel.kind == WheelKind.geared.rawValue, let driver = wheel.driver, let sign = wheel.sign else {
                parents.append(nil)
                signs.append(1)
                continue
            }
            guard driver >= 0, driver < wheels.count else { throw .drive(wheel: index, reason: "range") }
            guard driver < index else { throw .drive(wheel: index, reason: "nearer") }
            guard wheels[driver].kind != WheelKind.fixed.rawValue else { throw .drive(wheel: index, reason: "fixed") }
            parents.append(driver)
            signs.append(sign)
        }
        guard let tree = DriveTree(parents: parents, signs: signs) else {
            preconditionFailure("checked drivers always form a drive tree")
        }
        for index in 0..<wheels.count where tree.depth(of: index) > maxChain {
            throw .drive(wheel: index, reason: "chain")
        }
        return tree
    }

    /// Refuses a pin count outside 1 … 60; per pin a seam outside 0 … W − 2, a spoke outside 0 … S − 1, a delta
    /// outside 1 … 11, the previous pin's seam place ("duplicate") or a place before it ("order").
    private static func checkPins(_ pins: [LockPin], wheels: Int, sectors: Int) throws(GradientLocksmithError) {
        guard pinRange.contains(pins.count) else { throw .pin(index: pins.count, reason: "count") }
        for index in 0..<pins.count {
            let pin: LockPin = pins[index]
            guard pin.seam >= 0, pin.seam <= wheels - 2 else { throw .pin(index: index, reason: "seam") }
            guard pin.spoke >= 0, pin.spoke < sectors else { throw .pin(index: index, reason: "spoke") }
            guard deltaRange.contains(pin.delta) else { throw .pin(index: index, reason: "delta") }
            if index > 0 {
                let previous: LockPin = pins[index - 1]
                if previous.seam == pin.seam, previous.spoke == pin.spoke {
                    throw .pin(index: index, reason: "duplicate")
                }
                if pin.seam < previous.seam || (pin.seam == previous.seam && pin.spoke < previous.spoke) {
                    throw .pin(index: index, reason: "order")
                }
            }
        }
    }

    /// Refuses, between two fixed wheels (both at offset 0), the first seam place in seam-major, then spoke order
    /// that holds an unmet pin or shows one hue on both sides unpinned.
    private static func checkFixedSeams(_ wheels: [StoredWheel], pins: [LockPin],
                                        grid: CellGrid) throws(GradientLocksmithError) {
        var deltaAtCell: [Int?] = Array(repeating: nil, count: grid.count)
        for pin in pins {
            if let cell = grid.index(row: pin.seam, column: pin.spoke) { deltaAtCell[cell] = pin.delta }
        }
        let fixed: String = WheelKind.fixed.rawValue
        for pair in southPairs(grid) {
            let seam: Int = grid.row(of: pair.first)
            let spoke: Int = grid.column(of: pair.first)
            guard wheels[seam].kind == fixed, wheels[seam + 1].kind == fixed else { continue }
            let inner: Int = wheels[seam].hues[spoke]
            let outer: Int = wheels[seam + 1].hues[spoke]
            if let delta = deltaAtCell[pair.first] {
                guard let hue = HueStep(inner), hue.adding(delta).rawValue == outer else {
                    throw .fixedSeam(seam: seam, spoke: spoke)
                }
            } else if inner == outer {
                throw .fixedSeam(seam: seam, spoke: spoke)
            }
        }
    }

    /// The south pairs of `grid.pairs` (second = first + columns), in their grid order: seam-major, then spoke.
    static func southPairs(_ grid: CellGrid) -> [CellPair] {
        var result: [CellPair] = []
        for pair in grid.pairs where pair.second - pair.first == grid.columns { result.append(pair) }
        return result
    }
}
