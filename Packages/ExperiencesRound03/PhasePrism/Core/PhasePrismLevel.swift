// PhasePrismLevel — feature R03-G08-01 T-R03G0801-007 (FR-R03G0801-001 … 003, 005; SC-R03G0801-001; data-model.md;
// contract specs/r03-g08-01-domain-rules-normalized-action-cont/contracts/phase-prism-core.md). An immutable, checked
// Phase Prism level: a crystal of 2 … 6 lanes and 1 … 8 layers, the chambers that join two neighbouring lanes in one
// layer (arm length and start phase dial, fixed or adjustable), the light packets (source lane, start harmonic, allowed
// harmonics and the beads they must light in order), the trap facets no packet may light, the move budget and the
// `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); lanes 2 … 6; layers 1 … 8;
// chambers 1 … 24, each on lanes lane and lane + 1 with lane 0 … lanes − 2, in layer 1 … layers, arm 0 … 3 and start
// phase 0 … 3, no two chambers of one layer sharing a lane, at most 8 adjustable; packets 1 … 3, each with a source
// lane 0 … lanes − 1, a start harmonic in its allowed list, allowed harmonics sorted, distinct, within 1 … 4 (1 … 4
// entries) and 1 … 8 beads in layers 1 … layers, lanes 0 … lanes − 1, strictly increasing layer; traps 0 … 12, in
// range, distinct and on no packet's bead; budget 1 … 60; `certifiedImpossible` only with at least one adjustable
// chamber or packet; at most 1,000,000 settings (4 per adjustable chamber times |allowed| per adjustable packet).
//
// Validation order (API.md, FR-R03G0801-003): version, id, lanes, layers, chamberCount, chamberPlace, arm, phase,
// overlap, adjustableCount, packetCount, source, harmonic, allowed, beads, trapCount, trap, budget, impossibleFlag,
// settings; each code is checked over every item in index order before the next code. The first bad value throws a
// ``PhasePrismError`` whose `reasonCode` is "r3-g08." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `chambers`, `id`, `lanes`, `layers`, `packets`, `traps`, `version`; a chamber
// is {adjustable, arm, lane, layer, phase}, a packet {allowed, beads, harmonic, source}, a facet {lane, layer}. The
// fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → "encoding"
// ("unreadable"); a version other than 1 → "version"; a missing or mistyped field → "encoding" ("unreadable"); the
// validation order above; bytes that differ from the canonical encoding of the decoded level (an unknown key,
// whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on Bessel Fountain
// (R03-G07-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// One facet of the crystal: the light leaving lane `lane` after layer `layer` (a bead or a trap).
///
/// Ranges (checked by the level): `layer` 1 … layers, `lane` 0 … lanes − 1. Encodes as {lane, layer}. Cost: O(1).
/// Deterministic.
public struct PrismFacet: Hashable, Sendable, Codable {
    /// The layer the facet sits under, 1 (the first layer) … layers.
    public let layer: Int
    /// The lane of the facet, 0 … lanes − 1.
    public let lane: Int

    /// The facet under layer `layer` on lane `lane`, unchecked (levels check it). Cost: O(1).
    public init(layer: Int, lane: Int) {
        self.layer = layer
        self.lane = lane
    }
}

/// One chamber: in layer `layer` it joins lanes `lane` and `lane + 1`; a packet of harmonic h sees the phase
/// (h · arm + dial) mod 4 there.
///
/// Ranges (checked by the level): `lane` 0 … lanes − 2, `layer` 1 … layers, `arm` 0 … 3, `phase` 0 … 3 (the start of
/// the dial). Encodes as {adjustable, arm, lane, layer, phase}. Cost: O(1). Deterministic.
public struct PrismChamber: Hashable, Sendable, Codable {
    /// The lower of the two joined lanes, 0 … lanes − 2.
    public let lane: Int
    /// The layer of the chamber, 1 … layers.
    public let layer: Int
    /// The fixed arm length, 0 … 3: the factor of the packet's harmonic in the seen phase.
    public let arm: Int
    /// The start of the phase dial, 0 … 3 quarter turns.
    public let phase: Int
    /// Whether the player may turn the phase dial.
    public let adjustable: Bool

    /// The chamber joining `lane` and `lane + 1` in `layer` with `arm`, start `phase` and the `adjustable` flag,
    /// unchecked (levels check it). Cost: O(1).
    public init(lane: Int, layer: Int, arm: Int, phase: Int, adjustable: Bool) {
        self.lane = lane
        self.layer = layer
        self.arm = arm
        self.phase = phase
        self.adjustable = adjustable
    }
}

/// One light packet: it enters at the top of lane `source` with a harmonic from `allowed` and must light every bead
/// of `beads` at full intensity, in order.
///
/// Ranges (checked by the level): `source` 0 … lanes − 1; `allowed` sorted, distinct, within 1 … 4, 1 … 4 entries;
/// `harmonic` one of `allowed`; `beads` 1 … 8 facets in strictly increasing layer. Encodes as
/// {allowed, beads, harmonic, source}. Cost: O(|allowed| + |beads|). Deterministic.
public struct PrismPacket: Hashable, Sendable, Codable {
    /// The lane the packet enters on, 0 … lanes − 1.
    public let source: Int
    /// The start harmonic, one of `allowed`.
    public let harmonic: Int
    /// The harmonics the dial cycles over, sorted, distinct, within 1 … 4.
    public let allowed: [Int]
    /// The beads to light at full intensity, in strictly increasing layer.
    public let beads: [PrismFacet]

    /// The packet from lane `source` at start `harmonic` over `allowed` with `beads`, unchecked (levels check it).
    /// Cost: O(|allowed| + |beads|).
    public init(source: Int, harmonic: Int, allowed: [Int], beads: [PrismFacet]) {
        self.source = source
        self.harmonic = harmonic
        self.allowed = allowed
        self.beads = beads
    }

    /// Whether the harmonic dial turns: more than one allowed harmonic. Cost: O(1).
    public var isAdjustable: Bool { allowed.count > 1 }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct PhasePrismError: ReasonCodedError, Sendable, Equatable {
    /// The stable reason code "r3-g08.<code>", the code one of version, id, lanes, layers, chamberCount,
    /// chamberPlace, arm, phase, overlap, adjustableCount, packetCount, source, harmonic, allowed, beads, trapCount,
    /// trap, budget, impossibleFlag, settings or encoding.
    public let reasonCode: String
    /// A short human-readable account of the refused value (for example "chamber 2" or "noncanonical").
    public let detail: String

    /// The error of `code` (without its prefix) with `detail`; the reason code becomes "r3-g08." + `code`.
    /// Cost: O(|code|).
    public init(code: String, detail: String) {
        reasonCode = "r3-g08." + code
        self.detail = detail
    }
}

/// A checked Phase Prism level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct PhasePrismLevel: Hashable, Sendable {
    /// The stored-form version: 1.
    public static let version: Int = 1
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The lane count range: 2 … 6.
    public static let laneRange: ClosedRange<Int> = 2...6
    /// The layer count range: 1 … 8.
    public static let layerRange: ClosedRange<Int> = 1...8
    /// The chamber count range: 1 … 24.
    public static let chamberRange: ClosedRange<Int> = 1...24
    /// The most adjustable chambers: 8.
    public static let maxAdjustableChambers: Int = 8
    /// The packet count range: 1 … 3.
    public static let packetRange: ClosedRange<Int> = 1...3
    /// The bead count range of one packet: 1 … 8.
    public static let beadRange: ClosedRange<Int> = 1...8
    /// The most traps: 12.
    public static let maxTraps: Int = 12
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60
    /// The most settings a level may have: 1,000,000 (`FairnessBudget.maxNodes`).
    public static let maxSettings: Int = 1_000_000
    /// The range of an arm length and a phase dial: 0 … 3 (four quarter turns).
    static let quarterRange: ClosedRange<Int> = 0...3
    /// The range of an allowed harmonic: 1 … 4.
    static let harmonicRange: ClosedRange<Int> = 1...4

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The lane count, 2 … 6.
    public let lanes: Int
    /// The layer count, 1 … 8.
    public let layers: Int
    /// The chambers, 1 … 24, at most 8 adjustable, no two of one layer sharing a lane.
    public let chambers: [PrismChamber]
    /// The packets, 1 … 3.
    public let packets: [PrismPacket]
    /// The trap facets, 0 … 12, distinct and on no bead.
    public let traps: [PrismFacet]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(chambers² + packets · (|allowed| + |beads|) + traps · (traps + beads)). Deterministic.
    /// - Throws: the first ``PhasePrismError`` in that order.
    public init(id: String, lanes: Int, layers: Int, chambers: [PrismChamber], packets: [PrismPacket],
                traps: [PrismFacet], budget: Int, certifiedImpossible: Bool = false,
                version: Int = 1) throws(PhasePrismError) {
        try Self.check(version: version, id: id, lanes: lanes, layers: layers, chambers: chambers, packets: packets,
                       traps: traps, budget: budget, certifiedImpossible: certifiedImpossible)
        self.version = version
        self.id = id
        self.lanes = lanes
        self.layers = layers
        self.chambers = chambers
        self.packets = packets
        self.traps = traps
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// Every chamber's start phase and every packet's start harmonic, fixed ones included. Cost: O(chambers +
    /// packets). Deterministic.
    public var startSetting: PrismSetting {
        var phases: [Int] = []
        phases.reserveCapacity(chambers.count)
        for chamber in chambers { phases.append(chamber.phase) }
        var harmonics: [Int] = []
        harmonics.reserveCapacity(packets.count)
        for packet in packets { harmonics.append(packet.harmonic) }
        return PrismSetting(phases: phases, harmonics: harmonics)
    }

    /// The number of settings: 4 per adjustable chamber times |allowed| per adjustable packet; 1 when nothing turns.
    /// At most 1,000,000 for a checked level. Cost: O(chambers + packets). Deterministic.
    public var settingCount: Int {
        Self.settingCount(chambers: chambers, packets: packets)
    }

    /// The canonical stored form: `CanonicalJSON.data` (`.sortedKeys`, no whitespace, then one LF).
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        do {
            return try CanonicalJSON.data(Stored(level: self))
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, version, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a ``PhasePrismError`` with reason code "r3-g08.encoding" (detail "unreadable" or "noncanonical"),
    ///   "r3-g08.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(PhasePrismError) -> PhasePrismLevel {
        let probe: Probe
        do {
            probe = try JSONDecoder().decode(Probe.self, from: data)
        } catch {
            throw PhasePrismError(code: "encoding", detail: "unreadable")
        }
        guard probe.version == version else {
            throw PhasePrismError(code: "version", detail: "version \(probe.version)")
        }
        let stored: Stored
        do {
            stored = try JSONDecoder().decode(Stored.self, from: data)
        } catch {
            throw PhasePrismError(code: "encoding", detail: "unreadable")
        }
        let level: PhasePrismLevel = try PhasePrismLevel(
            id: stored.id, lanes: stored.lanes, layers: stored.layers, chambers: stored.chambers,
            packets: stored.packets, traps: stored.traps, budget: stored.budget,
            certifiedImpossible: stored.certifiedImpossible, version: stored.version)
        guard level.canonicalData() == data else { throw PhasePrismError(code: "encoding", detail: "noncanonical") }
        return level
    }

    // MARK: Stored form

    /// The version alone, read first.
    private struct Probe: Decodable {
        let version: Int
    }

    /// Every stored field, keyed by the public field names.
    private struct Stored: Codable {
        let version: Int
        let id: String
        let lanes: Int
        let layers: Int
        let chambers: [PrismChamber]
        let packets: [PrismPacket]
        let traps: [PrismFacet]
        let budget: Int
        let certifiedImpossible: Bool

        init(level: PhasePrismLevel) {
            version = level.version
            id = level.id
            lanes = level.lanes
            layers = level.layers
            chambers = level.chambers
            packets = level.packets
            traps = level.traps
            budget = level.budget
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Validation

    /// Every rule of the file header's order.
    private static func check(version: Int, id: String, lanes: Int, layers: Int, chambers: [PrismChamber],
                              packets: [PrismPacket], traps: [PrismFacet], budget: Int,
                              certifiedImpossible: Bool) throws(PhasePrismError) {
        guard version == Self.version else { throw PhasePrismError(code: "version", detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw PhasePrismError(code: "id", detail: "id \(id)")
        }
        guard laneRange.contains(lanes) else { throw PhasePrismError(code: "lanes", detail: "lanes \(lanes)") }
        guard layerRange.contains(layers) else { throw PhasePrismError(code: "layers", detail: "layers \(layers)") }
        try checkChambers(chambers, lanes: lanes, layers: layers)
        try checkPackets(packets, lanes: lanes, layers: layers)
        try checkTraps(traps, packets: packets, lanes: lanes, layers: layers)
        guard budgetRange.contains(budget) else { throw PhasePrismError(code: "budget", detail: "budget \(budget)") }
        if certifiedImpossible {
            var turns: Bool = false
            for chamber in chambers where chamber.adjustable { turns = true }
            for packet in packets where packet.isAdjustable { turns = true }
            guard turns else {
                throw PhasePrismError(code: "impossibleFlag", detail: "no adjustable chamber or packet")
            }
        }
        let count: Int = settingCount(chambers: chambers, packets: packets)
        guard count <= maxSettings else { throw PhasePrismError(code: "settings", detail: "settings \(count)") }
    }

    /// Refuses, in this order over every chamber in index order per code: the chamber count outside 1 … 24
    /// ("chamberCount"); a lane outside 0 … lanes − 2 or a layer outside 1 … layers ("chamberPlace"); an arm outside
    /// 0 … 3 ("arm"); a start phase outside 0 … 3 ("phase"); a chamber sharing a lane with an earlier chamber of its
    /// layer ("overlap"); more than 8 adjustable chambers ("adjustableCount").
    private static func checkChambers(_ chambers: [PrismChamber], lanes: Int,
                                      layers: Int) throws(PhasePrismError) {
        guard chamberRange.contains(chambers.count) else {
            throw PhasePrismError(code: "chamberCount", detail: "chambers \(chambers.count)")
        }
        for index in 0..<chambers.count {
            let chamber: PrismChamber = chambers[index]
            guard chamber.lane >= 0, chamber.lane <= lanes - 2, chamber.layer >= 1, chamber.layer <= layers else {
                throw PhasePrismError(code: "chamberPlace", detail: "chamber \(index)")
            }
        }
        for index in 0..<chambers.count where !quarterRange.contains(chambers[index].arm) {
            throw PhasePrismError(code: "arm", detail: "chamber \(index)")
        }
        for index in 0..<chambers.count where !quarterRange.contains(chambers[index].phase) {
            throw PhasePrismError(code: "phase", detail: "chamber \(index)")
        }
        for index in 0..<chambers.count {
            for earlier in 0..<index {
                let sameLayer: Bool = chambers[earlier].layer == chambers[index].layer
                if sameLayer && abs(chambers[earlier].lane - chambers[index].lane) <= 1 {
                    throw PhasePrismError(code: "overlap", detail: "chamber \(index) shares a lane with \(earlier)")
                }
            }
        }
        var adjustable: Int = 0
        for chamber in chambers where chamber.adjustable { adjustable += 1 }
        guard adjustable <= maxAdjustableChambers else {
            throw PhasePrismError(code: "adjustableCount", detail: "adjustable \(adjustable)")
        }
    }

    /// Refuses, in this order over every packet in index order per code: the packet count outside 1 … 3
    /// ("packetCount"); a source outside 0 … lanes − 1 ("source"); a start harmonic not in its allowed list
    /// ("harmonic"); an allowed list that is empty, longer than 4, outside 1 … 4, unsorted or repeated ("allowed");
    /// a bead count outside 1 … 8, a bead outside layers 1 … layers or lanes 0 … lanes − 1, or bead layers not
    /// strictly increasing ("beads").
    private static func checkPackets(_ packets: [PrismPacket], lanes: Int, layers: Int) throws(PhasePrismError) {
        guard packetRange.contains(packets.count) else {
            throw PhasePrismError(code: "packetCount", detail: "packets \(packets.count)")
        }
        for index in 0..<packets.count where packets[index].source < 0 || packets[index].source >= lanes {
            throw PhasePrismError(code: "source", detail: "packet \(index)")
        }
        for index in 0..<packets.count where !packets[index].allowed.contains(packets[index].harmonic) {
            throw PhasePrismError(code: "harmonic", detail: "packet \(index)")
        }
        for index in 0..<packets.count where !allowedIsValid(packets[index].allowed) {
            throw PhasePrismError(code: "allowed", detail: "packet \(index)")
        }
        for index in 0..<packets.count {
            guard beadsAreValid(packets[index].beads, lanes: lanes, layers: layers) else {
                throw PhasePrismError(code: "beads", detail: "packet \(index)")
            }
        }
    }

    /// Whether `allowed` has 1 … 4 entries, each in 1 … 4, strictly increasing.
    private static func allowedIsValid(_ allowed: [Int]) -> Bool {
        guard allowed.count >= 1, allowed.count <= harmonicRange.count else { return false }
        for value in allowed where !harmonicRange.contains(value) { return false }
        for position in 1..<allowed.count where allowed[position] <= allowed[position - 1] { return false }
        return true
    }

    /// Whether `beads` has 1 … 8 facets, each in range, in strictly increasing layer.
    private static func beadsAreValid(_ beads: [PrismFacet], lanes: Int, layers: Int) -> Bool {
        guard beadRange.contains(beads.count) else { return false }
        for bead in beads where !inRange(bead, lanes: lanes, layers: layers) { return false }
        for position in 1..<beads.count where beads[position].layer <= beads[position - 1].layer { return false }
        return true
    }

    /// Refuses more than 12 traps ("trapCount"); then per trap in index order a facet out of range, equal to an
    /// earlier trap or equal to any packet's bead ("trap").
    private static func checkTraps(_ traps: [PrismFacet], packets: [PrismPacket], lanes: Int,
                                   layers: Int) throws(PhasePrismError) {
        guard traps.count <= maxTraps else { throw PhasePrismError(code: "trapCount", detail: "traps \(traps.count)") }
        var beads: Set<PrismFacet> = []
        for packet in packets { for bead in packet.beads { beads.insert(bead) } }
        for index in 0..<traps.count {
            let trap: PrismFacet = traps[index]
            guard inRange(trap, lanes: lanes, layers: layers) else {
                throw PhasePrismError(code: "trap", detail: "trap \(index) out of range")
            }
            for earlier in 0..<index where traps[earlier] == trap {
                throw PhasePrismError(code: "trap", detail: "trap \(index) repeats trap \(earlier)")
            }
            guard !beads.contains(trap) else { throw PhasePrismError(code: "trap", detail: "trap \(index) on a bead") }
        }
    }

    /// Whether `facet` lies in layers 1 … layers and lanes 0 … lanes − 1.
    private static func inRange(_ facet: PrismFacet, lanes: Int, layers: Int) -> Bool {
        facet.layer >= 1 && facet.layer <= layers && facet.lane >= 0 && facet.lane < lanes
    }

    /// The product of the adjustable domains: 4 per adjustable chamber, |allowed| per packet with more than one
    /// allowed harmonic. Checked levels have at most 8 adjustable chambers and 3 packets of at most 4 harmonics, so the
    /// product of the checked input stays below 4¹¹ (no overflow). Cost: O(chambers + packets).
    static func settingCount(chambers: [PrismChamber], packets: [PrismPacket]) -> Int {
        var count: Int = 1
        for chamber in chambers where chamber.adjustable { count *= quarterRange.count }
        for packet in packets where packet.isAdjustable { count *= packet.allowed.count }
        return count
    }
}

/// A setting of the crystal: every chamber's phase dial and every packet's harmonic, fixed ones at their start.
///
/// Ranges (for settings of a level): one phase 0 … 3 per chamber and one allowed harmonic per packet. The crystal
/// never traps on other values. Encodes as {harmonics, phases}. Cost: O(chambers + packets). Deterministic.
public struct PrismSetting: Hashable, Sendable, Codable {
    /// One phase dial per chamber, in chamber order (fixed chambers at their start phase).
    public var phases: [Int]
    /// One harmonic per packet, in packet order.
    public var harmonics: [Int]

    /// The setting of `phases` and `harmonics`, unchecked. Cost: O(chambers + packets).
    public init(phases: [Int], harmonics: [Int]) {
        self.phases = phases
        self.harmonics = harmonics
    }

    /// The canonical text line for digests: "p=" + the phases joined by "," + ";h=" + the harmonics joined by ","
    /// (for example "p=3,2,3;h=1,2"). Cost: O(chambers + packets). Deterministic.
    public var canonicalLine: String {
        var phaseText: [String] = []
        for phase in phases { phaseText.append(String(phase)) }
        var harmonicText: [String] = []
        for harmonic in harmonics { harmonicText.append(String(harmonic)) }
        return "p=" + phaseText.joined(separator: ",") + ";h=" + harmonicText.joined(separator: ",")
    }
}
