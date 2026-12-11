// PhasePrismSceneTests — feature R03-G08-04 T-R03G0804-004, 006, 008 and 010 (agent B) (FR-R03G0804-001 … 012;
// SC-R03G0804-001 … 005, 007, 008; spec US1 … US4, edge cases and counterexamples 1 … 3; research D1 … D7;
// contracts/scene.md). The 100 curriculum levels are loaded once (`PrismCurriculum.load()`), and the 800 scenes
// (100 levels × start and target settings × tiers 0 … 3) are compiled once per process, in parallel, with
// `PhasePrismSceneCompiler.compile`, into a shared static of compact records (part keys, totals, the counted arm
// marks, light beads, rings, cage bars, harmonic marks and collars, closure problems and the mismatch lists of every
// check) that the count, mapping, light, chamber, source, ring, record, budget and closure tests reuse.
//
// Checked independently of the compiler, from the vertex positions alone (spec clarifications 1 and 2, research D1 …
// D3): lane l at x = l − (lanes − 1) ÷ 2, facet row k at y = 0.90 (layers ÷ 2 − k), packet p at z = 0.44 (p −
// (P − 1) ÷ 2), the back plane at z = −0.80. The frame is one guide box per lane (0.12 × (0.90 · layers + 0.60) ×
// 0.12) centred at (x_l, 0, −0.80). A chamber sits halfway between rows k − 1 and k between its lanes: a body 0.70 ×
// 0.16 × 0.16, `arm` mark spheres (radius 0.05) from y + 0.09 to y + 0.19, a hub sphere (adjustable) or a lock cube
// (fixed) at z + 0.16, and a pointer whose far end lies 0.16 from the hub centre in the dial's quarter-turn direction
// (up, right, down, left). A source: an emitter sphere of radius 0.10 at (x_source, y_0, z_p), `harmonic` mark spheres
// (radius 0.035) from y + 0.17 in steps of 0.09, and a collar band 0.12 … 0.15 × ±0.02 only when the packet has more
// than one allowed harmonic. Light: one sphere per facet with a non-zero numerator, its centre (the midpoint of the
// sphere's bounding box, not the vertex mean) at (x_lane, y_k, z_p) and its radius (half its height, pole to pole)
// 0.05 + 0.11 √n ÷ 2^k, both within 1e-9; none on a dark facet. Rings: one band 0.17 … 0.20 × y_k ± 0.03 per target
// bead around (x_lane, y_k, z_p). Cages: four capsule bars per trap at x ± 0.22, z = ± (0.44 (P − 1) ÷ 2 + 0.22),
// from y_k − 0.22 to y_k + 0.22. Spheres, bands and bars inside a merged part are found by splitting the part into
// runs of one shape's vertex count (built here with the shared builders at the row's segments) and matched to the
// expected centres in any order. Records equal `seenPhase`, `readout` and `judge`. Budgets: every scene fits
// `FamilyBudget.round3(.waveMathematics, tier:)`, tier 3 strictly below tier 0 with the same counts
// (`PROBE tier3-ratio`); a budget one vertex below the tier-0 count steps down one row; 100 vertices are refused with
// `.budget`. Every part validates closed, also on hand-built edge levels (the smallest, the rules maximum, the 1/64
// facet of analysis A1, arm 0 and arm 3, fixed and adjustable chambers, two packets on one facet, a
// `certifiedImpossible` level). Five digests are pinned ("RECORD" until two host runs agree; the test always prints
// `PROBE scene-digest <id> <hex>`); pp-061's moves give the same digest list twice; compiling leaves the play
// fingerprint unchanged; the cache equals `compile` and rebuilds per research D7; refusals carry "r3-g08.scene" in
// the order of research D6; `PROBE scene-compile-ms` for the largest curriculum scene (printed only, never asserted).
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import PhasePrismCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PhasePrismScene

/// The scene compiler tests of Phase Prism (R03-G08-04): counts, world mapping, light beads, chambers, sources, rings
/// and cages, records, tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite("PhasePrismScene")
struct PhasePrismSceneTests {
    typealias SceneCompiler = PhasePrismSceneCompiler
    typealias Level = PhasePrismLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias SceneError = PhasePrismSceneError
    typealias Entry = PrismCurriculumEntry
    typealias Crystal = PhasePrismCrystal
    typealias Puzzle = PhasePrismPuzzle

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g08.scene"
    /// The pinned scene digests of pp-001, pp-021, pp-041, pp-061 and pp-081 at their target settings, tier 0
    /// ("RECORD" until T-R03G0804-012 pins them after two agreeing host runs).
    static let pinnedDigests: [String: String] = [
        "pp-001": "1952a737150aed99dff60b94ee03ac01d0a7cc09199aca85bfdeafb77d823bb7",
        "pp-021": "5fb588a175e9f2ef3131cee89e7529b1a8a17548fb134687228a635203855726",
        "pp-041": "6822fbc41f7cde1c9b0c00164cae3cb917ce3e4ba9368863275d7476e0a56daf",
        "pp-061": "ebc945c94a6b2deecd2f0591d319d22ab620f31aabe208d7b9cf50acc4c34cab",
        "pp-081": "dcaa32728a463d31436594cf77c948babc2e61afb100a791b07d72ab6b17476d",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions and radii, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The detail rows of research D5: (tier, sphere, band, capsule, bevel segments).
    static let detailRows: [[Int]] = [[0, 6, 48, 4, 3], [1, 5, 36, 3, 2], [2, 4, 24, 3, 2], [3, 3, 16, 2, 1]]
    /// The world layout of spec clarification 1 (research D1).
    static let laneSpacing: Double = 1.00
    static let rowSpacing: Double = 0.90
    static let packetSpacing: Double = 0.44
    static let backPlane: Double = -0.80
    /// The chamber dimensions of spec clarification 2.
    static let bodyHalf: Vec3 = Vec3(0.35, 0.08, 0.08)
    static let hubOffset: Double = 0.16
    static let pointerLength: Double = 0.16
    static let pointerRadius: Double = 0.035
    static let markLift: Double = 0.14
    static let markRadius: Double = 0.05
    /// The source dimensions of spec clarification 2.
    static let emitterRadius: Double = 0.10
    static let harmonicStart: Double = 0.17
    static let harmonicStep: Double = 0.09
    static let harmonicRadius: Double = 0.035
    /// The ring and cage dimensions of spec clarification 2.
    static let ringInner: Double = 0.17
    static let ringOuter: Double = 0.20
    static let ringHalfHeight: Double = 0.03
    static let barOffset: Double = 0.22
    static let barRadius: Double = 0.025
    /// The quarter-turn pointer directions of dials 0 … 3 as seen from the front: up, right, down, left.
    static let dialDirections: [Vec3] = [Vec3(0, 1, 0), Vec3(1, 0, 0), Vec3(0, -1, 0), Vec3(-1, 0, 0)]

    // MARK: Shared catalog, references and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do throws(PrismCurriculumError) {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> PrismCurriculum {
        try loaded.get()
    }

    /// The vertex counts of one detail row's shapes, built here with the shared builders: a mark, hub, emitter or
    /// light sphere (one count for every radius), the ring and collar bands, the chamber body, the lock cube, the
    /// pointer and a cage bar.
    struct RowCounts: Sendable {
        let sphere: Int
        let ring: Int
        let collar: Int
        let body: Int
        let lock: Int
        let pointer: Int
        let bar: Int
        /// The guide box of a crystal of 1 … 8 layers, indexed by layers − 1.
        let guides: [Int]
    }

    /// The counts per detail row (empty when a reference shape does not build).
    static let rowCounts: [RowCounts] = buildRowCounts()

    /// Builds the reference counts of every detail row.
    static func buildRowCounts() -> [RowCounts] {
        var result: [RowCounts] = []
        for row in detailRows {
            guard let sphere = try? Mesh.sphere(centre: Vec3.zero, radius: markRadius, segments: row[1]),
                  let ring = try? Mesh.band(inner: ringInner, outer: ringOuter, bottom: -ringHalfHeight,
                                            top: ringHalfHeight, segments: row[2]),
                  let collar = try? Mesh.band(inner: 0.12, outer: 0.15, bottom: -0.02, top: 0.02, segments: row[2]),
                  let body = try? Mesh.bevelledBox(size: Vec3(0.70, 0.16, 0.16), radius: 0.04, segments: row[4]),
                  let lock = try? Mesh.bevelledBox(size: Vec3(0.12, 0.12, 0.12), radius: 0.03, segments: row[4]),
                  let pointer = try? Mesh.capsule(from: Vec3.zero, to: Vec3(0, pointerLength, 0),
                                                  radius: pointerRadius, segments: row[3]),
                  let bar = try? Mesh.capsule(from: Vec3(0, -barOffset, 0), to: Vec3(0, barOffset, 0),
                                              radius: barRadius, segments: row[3]) else { return [] }
            var guides: [Int] = []
            for layers in 1...8 {
                let height: Double = rowSpacing * Double(layers) + 0.60
                guard let guide = try? Mesh.bevelledBox(size: Vec3(0.12, height, 0.12), radius: 0.03,
                                                        segments: row[4]) else { return [] }
                guides.append(guide.positions.count)
            }
            result.append(RowCounts(sphere: sphere.positions.count, ring: ring.positions.count,
                                    collar: collar.positions.count, body: body.positions.count,
                                    lock: lock.positions.count, pointer: pointer.positions.count,
                                    bar: bar.positions.count, guides: guides))
        }
        return result
    }

    /// Everything one inspection of a snapshot found, by check.
    struct Inspection: Sendable {
        /// World mapping and frame mismatches.
        var mapping: [String] = []
        /// Light bead mismatches (count, centre, radius).
        var light: [String] = []
        /// Chamber mismatches (body, arm marks, hub or lock, pointer).
        var chambers: [String] = []
        /// Source mismatches (emitter, harmonic marks, collar).
        var sources: [String] = []
        /// Ring and cage mismatches.
        var rings: [String] = []
        /// Record mismatches against the crystal, and roles.
        var records: [String] = []
        /// Bounds and camera mismatches.
        var bounds: [String] = []
        /// Counted arm marks, light beads, rings, cage bars, harmonic marks and collars.
        var counts: [Int] = [0, 0, 0, 0, 0, 0]

        /// Every mismatch line.
        var all: [String] { mapping + light + chambers + sources + rings + records + bounds }
    }

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|target> tier <k>".
        let label: String
        /// The catalog index of the level.
        let entryIndex: Int
        /// 0 for the start setting, 1 for the target.
        let which: Int
        /// The requested tier.
        let tier: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part keys ("<kind> <index>") in order, and the expected ones.
        let keys: [String]
        let expectedKeys: [String]
        /// Whether the snapshot echoes its inputs (fingerprint, setting, tier).
        let echoesInputs: Bool
        /// The snapshot's totals and detail tier.
        let vertexCount: Int
        let drawCalls: Int
        let detailTier: Int
        /// The summed vertex count of the part meshes.
        let meshVertices: Int
        /// The parts whose mesh does not validate closed, with the first problem.
        let openParts: [String]
        /// The inspection of the snapshot.
        let inspection: Inspection
        /// The expected arm marks, light beads, rings, cage bars, harmonic marks and collars.
        let expectedCounts: [Int]
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Closure is checked once per
    /// distinct mesh key (the frame, rings and cages depend on the level and row only, a chamber on its dial, a source
    /// on its harmonic). Empty when the catalog does not load.
    static func buildSweep() -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = curriculum.entries
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            let level: Level = entry.level
            var checked: Set<String> = []
            let settings: [PrismSetting] = [level.startSetting, entry.target]
            let names: [String] = ["start", "target"]
            for which in 0..<2 {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(names[which]) tier \(tier)"
                    box.set(index * 8 + which * 4 + tier,
                            record(entry, setting: settings[which], which: which, tier: tier, label: label,
                                   checked: &checked))
                }
            }
        }
        let records: [SceneRecord] = box.all()
        print("PROBE scene-sweep-seconds \(seconds(clock.now - started)) scenes \(records.count)")
        return records
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class RecordBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [SceneRecord?]
        init(count: Int) { slots = [SceneRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: SceneRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [SceneRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [SceneRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// The record of one compile.
    static func record(_ entry: Entry, setting: PrismSetting, which: Int, tier: Int, label: String,
                       checked: inout Set<String>) -> SceneRecord {
        let level: Level = entry.level
        let expected: [String] = expectedKeys(level)
        let counts: [Int] = expectedCounts(level, setting: setting)
        let snapshot: Snapshot
        do throws(SceneError) {
            snapshot = try SceneCompiler.compile(level, setting: setting, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entry.index, which: which, tier: tier,
                               failure: "\(error)", keys: [], expectedKeys: expected, echoesInputs: false,
                               vertexCount: 0, drawCalls: 0, detailTier: -1, meshVertices: 0, openParts: [],
                               inspection: Inspection(), expectedCounts: counts)
        }
        var meshVertices: Int = 0
        for part in snapshot.parts { meshVertices += part.mesh.positions.count }
        let openParts: [String] = keyedOpenParts(snapshot, label: label, checked: &checked)
        let echoes: Bool = snapshot.levelFingerprint == level.fingerprint && snapshot.setting == setting
            && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entry.index, which: which, tier: tier, failure: nil,
                           keys: partKeys(snapshot), expectedKeys: expected, echoesInputs: echoes,
                           vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           inspection: inspect(level, snapshot, label: label), expectedCounts: counts)
    }

    /// The key of a part's mesh for the closure check: the frame, rings and cages by row; a chamber by its dial; a
    /// source by its harmonic; a light part by the whole setting.
    static func meshKey(_ part: PrismScenePart, setting: PrismSetting, row: Int) -> String {
        var key: String = "\(part.kind.rawValue) \(part.index) row \(row)"
        switch part.kind {
        case .frame, .rings, .cages:
            break
        case .chamber:
            if part.index >= 0 && part.index < setting.phases.count { key += " dial \(setting.phases[part.index])" }
        case .source:
            if part.index >= 0 && part.index < setting.harmonics.count {
                key += " harmonic \(setting.harmonics[part.index])"
            }
        case .light:
            key += " " + setting.canonicalLine
        }
        return key
    }

    /// The closure problems of the parts of `snapshot` whose mesh key was not checked yet.
    static func keyedOpenParts(_ snapshot: Snapshot, label: String, checked: inout Set<String>) -> [String] {
        var lines: [String] = []
        for part in snapshot.parts {
            let key: String = meshKey(part, setting: snapshot.setting, row: snapshot.detailTier)
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                lines.append("\(label) \(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        return lines
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        String(format: "%.3f", milliseconds(duration) / 1_000)
    }

    /// A duration in milliseconds.
    static func milliseconds(_ duration: Duration) -> Double {
        (Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18) * 1_000
    }

    /// The x of lane `lane` computed here: lane − (lanes − 1) ÷ 2.
    static func laneX(_ lane: Int, lanes: Int) -> Double {
        laneSpacing * (Double(lane) - Double(lanes - 1) / 2)
    }

    /// The y of facet row `row` computed here: 0.90 (layers ÷ 2 − row).
    static func rowY(_ row: Int, layers: Int) -> Double {
        rowSpacing * (Double(layers) / 2 - Double(row))
    }

    /// The z of packet `packet` computed here: 0.44 (packet − (P − 1) ÷ 2).
    static func packetZ(_ packet: Int, packets: Int) -> Double {
        packetSpacing * (Double(packet) - Double(packets - 1) / 2)
    }

    /// The light radius computed here (research D3): 0.05 + 0.11 √n ÷ 2^layer.
    static func lightRadius(_ numerator: Int, layer: Int) -> Double {
        0.05 + 0.11 * (Double(numerator).squareRoot() / Double(1 << layer))
    }

    /// The centre of chamber `chamber` of `level` computed here: between its lanes, halfway between rows k − 1 and k,
    /// on the back plane.
    static func chamberCentre(_ level: Level, _ chamber: PrismChamber) -> Vec3 {
        let x: Double = (laneX(chamber.lane, lanes: level.lanes) + laneX(chamber.lane + 1, lanes: level.lanes)) / 2
        let y: Double = (rowY(chamber.layer - 1, layers: level.layers) + rowY(chamber.layer, layers: level.layers)) / 2
        return Vec3(x, y, backPlane)
    }

    /// The z of the cage bars of a level with `packets` packets: 0.44 (P − 1) ÷ 2 + 0.22.
    static func cageDepth(packets: Int) -> Double {
        packetSpacing * Double(packets - 1) / 2 + barOffset
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: PrismPartKind) -> PrismColorRole {
        switch kind {
        case .frame: return .frame
        case .chamber: return .chamber
        case .source: return .source
        case .light: return .light
        case .rings: return .rings
        case .cages: return .cages
        }
    }

    /// The expected part keys of `level`: frame, chambers, sources, lights, rings, cages (only with traps).
    static func expectedKeys(_ level: Level) -> [String] {
        var keys: [String] = ["frame 0"]
        for chamber in 0..<level.chambers.count { keys.append("chamber \(chamber)") }
        for packet in 0..<level.packets.count { keys.append("source \(packet)") }
        for packet in 0..<level.packets.count { keys.append("light \(packet)") }
        keys.append("rings 0")
        if !level.traps.isEmpty { keys.append("cages 0") }
        return keys
    }

    /// The readouts of every packet of `level` at `setting`.
    static func readouts(_ level: Level, _ setting: PrismSetting) -> [OpticsReadout] {
        var result: [OpticsReadout] = []
        for packet in 0..<level.packets.count { result.append(Crystal.readout(level, setting, packet: packet)) }
        return result
    }

    /// The expected arm marks (Σ arm), light beads (lit facets of every packet), rings (Σ beads), cage bars
    /// (4 per trap), harmonic marks (Σ harmonic) and collars (packets with more than one allowed harmonic).
    static func expectedCounts(_ level: Level, setting: PrismSetting) -> [Int] {
        var arms: Int = 0
        for chamber in level.chambers { arms += chamber.arm }
        var lit: Int = 0
        for readout in readouts(level, setting) {
            for layer in 1...level.layers {
                for lane in 0..<level.lanes where readout.numerator(layer: layer, lane: lane) > 0 { lit += 1 }
            }
        }
        var beads: Int = 0
        var collars: Int = 0
        for packet in level.packets {
            beads += packet.beads.count
            if packet.allowed.count > 1 { collars += 1 }
        }
        var harmonics: Int = 0
        for harmonic in setting.harmonics { harmonics += harmonic }
        return [arms, lit, beads, 4 * level.traps.count, harmonics, collars]
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: PrismPartKind, _ index: Int) -> PrismScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The positions of the part of `kind` and `index` (empty when it is missing).
    static func positions(_ snapshot: Snapshot, _ kind: PrismPartKind, _ index: Int) -> [Vec3] {
        part(snapshot, kind, index)?.mesh.positions ?? []
    }

    /// The first problem of `mesh` validated with closure required, or nil when it is valid and closed.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid {
            if let problem = report.problems.first { return "\(problem)" }
            return "\(report.moreProblems) problems"
        }
        if !report.summary.isClosed { return "not closed" }
        return nil
    }

    /// The labelled closure problems of every part of `snapshot`.
    static func openParts(_ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        for part in snapshot.parts {
            if let problem = closureProblem(part.mesh) {
                lines.append("\(label) \(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        return lines
    }

    /// The reference counts of row `row`, or nil when they are missing.
    static func counts(_ row: Int) -> RowCounts? {
        row >= 0 && row < rowCounts.count ? rowCounts[row] : nil
    }

    /// Whether `a` and `b` agree within `tol`.
    static func near(_ a: Double, _ b: Double, _ tol: Double = PhasePrismSceneTests.tolerance) -> Bool {
        abs(a - b) <= tol
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = PhasePrismSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// The horizontal distance of `p` from the vertical line through `centre`.
    static func across(_ p: Vec3, from centre: Vec3) -> Double {
        let dx: Double = p.x - centre.x
        let dz: Double = p.z - centre.z
        return (dx * dx + dz * dz).squareRoot()
    }

    /// An axis-aligned bounding box.
    struct Box: Sendable {
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)

        /// Grows the box to hold `p`.
        mutating func add(_ p: Vec3) {
            lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
            hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
        }

        /// The midpoint of the box (the centre of a sphere, band or bar it holds).
        var mid: Vec3 { Vec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2) }

        /// Half the height of the box (a sphere's radius: its poles lie on the vertical axis).
        var halfHeight: Double { (hi.y - lo.y) / 2 }
    }

    /// The bounding boxes of consecutive runs of `size` positions; empty when `size` does not divide the count.
    static func boxes(_ positions: [Vec3], size: Int) -> [Box] {
        guard size > 0, positions.count % size == 0 else { return [] }
        var result: [Box] = []
        var start: Int = 0
        while start < positions.count {
            var box: Box = Box()
            for index in start..<(start + size) { box.add(positions[index]) }
            result.append(box)
            start += size
        }
        return result
    }

    /// Matches every box to an unused expected centre (and half height, when given) within the tolerance, in any
    /// order; one line per box that matches none.
    static func unmatched(_ found: [Box], centres: [Vec3], halfHeights: [Double]?, label: String) -> [String] {
        var used: [Bool] = [Bool](repeating: false, count: centres.count)
        var lines: [String] = []
        for (index, box) in found.enumerated() {
            var hit: Bool = false
            for candidate in 0..<centres.count where !used[candidate] && near(box.mid, centres[candidate]) {
                if let heights = halfHeights, candidate < heights.count, !near(box.halfHeight, heights[candidate]) {
                    continue
                }
                used[candidate] = true
                hit = true
                break
            }
            if !hit { lines.append("\(label) piece \(index): centre \(box.mid), half height \(box.halfHeight)") }
        }
        return lines
    }

    // MARK: Inspection (independent of the compiler)

    /// Inspects every part of `snapshot` and its records and bounds.
    static func inspect(_ level: Level, _ snapshot: Snapshot, label: String) -> Inspection {
        var found: Inspection = Inspection()
        let row: Int = snapshot.detailTier
        guard let reference = counts(row), level.layers >= 1, level.layers <= reference.guides.count else {
            found.mapping.append("\(label): no reference counts for row \(row)")
            return found
        }
        let setting: PrismSetting = snapshot.setting
        let lights: [OpticsReadout] = readouts(level, setting)
        for part in snapshot.parts {
            let name: String = "\(label) \(part.kind.rawValue) \(part.index)"
            if part.role != expectedRole(part.kind) { found.records.append("\(name): role \(part.role)") }
            switch part.kind {
            case .frame:
                inspectFrame(level, part: part, guide: reference.guides[level.layers - 1], label: name,
                             into: &found)
            case .chamber:
                guard part.index >= 0, part.index < level.chambers.count, part.index < setting.phases.count else {
                    found.chambers.append("\(name): no such chamber")
                    continue
                }
                inspectChamber(level, part: part, dial: setting.phases[part.index], reference: reference,
                               label: name, into: &found)
            case .source:
                guard part.index >= 0, part.index < level.packets.count, part.index < setting.harmonics.count else {
                    found.sources.append("\(name): no such packet")
                    continue
                }
                inspectSource(level, part: part, harmonic: setting.harmonics[part.index], reference: reference,
                              label: name, into: &found)
            case .light:
                guard part.index >= 0, part.index < lights.count else {
                    found.light.append("\(name): no such packet")
                    continue
                }
                inspectLight(level, part: part, readout: lights[part.index], sphere: reference.sphere, label: name,
                             into: &found)
            case .rings:
                inspectRings(level, part: part, band: reference.ring, label: name, into: &found)
            case .cages:
                inspectCages(level, part: part, bar: reference.bar, label: name, into: &found)
            }
        }
        found.records += recordMismatches(level, snapshot, readouts: lights, label: label)
        if let mismatch = boundsMismatch(snapshot) { found.bounds.append("\(label): \(mismatch)") }
        return found
    }

    /// The frame: one guide box per lane, centred at (x_l, 0, −0.80), 0.12 wide and deep, 0.90 · layers + 0.60 high.
    static func inspectFrame(_ level: Level, part: PrismScenePart, guide: Int, label: String,
                             into found: inout Inspection) {
        let positions: [Vec3] = part.mesh.positions
        guard positions.count == level.lanes * guide else {
            found.mapping.append("\(label): \(positions.count) vertices, \(level.lanes) guides of \(guide)")
            return
        }
        var centres: [Vec3] = []
        for lane in 0..<level.lanes { centres.append(Vec3(laneX(lane, lanes: level.lanes), 0, backPlane)) }
        let found0: [Box] = boxes(positions, size: guide)
        found.mapping += unmatched(found0, centres: centres, halfHeights: nil, label: label)
        let half: Double = (rowSpacing * Double(level.layers) + 0.60) / 2
        for (index, box) in found0.enumerated() {
            if !near(box.halfHeight, half) || !near((box.hi.x - box.lo.x) / 2, 0.06)
                || !near((box.hi.z - box.lo.z) / 2, 0.06) {
                found.mapping.append("\(label) guide \(index): \(box.lo) … \(box.hi)")
            }
        }
    }

    /// A chamber: the body on the back plane, `arm` mark spheres above it, a hub sphere (adjustable) or a lock cube
    /// (fixed) at z + 0.16 and a pointer reaching 0.16 from the hub centre in the dial's direction.
    static func inspectChamber(_ level: Level, part: PrismScenePart, dial: Int, reference: RowCounts, label: String,
                               into found: inout Inspection) {
        let chamber: PrismChamber = level.chambers[part.index]
        let c: Vec3 = chamberCentre(level, chamber)
        let hub: Vec3 = Vec3(c.x, c.y, c.z + hubOffset)
        let positions: [Vec3] = part.mesh.positions
        let wanted: Int = reference.body + chamber.arm * reference.sphere
            + (chamber.adjustable ? reference.sphere : reference.lock) + reference.pointer
        if positions.count != wanted {
            found.chambers.append("\(label): \(positions.count) vertices, expected \(wanted)")
        }
        // Front pieces (hub or lock and pointer) lie in front of the body's front face (z − 0.72); marks above its
        // top (y + 0.08, the marks start at y + 0.09); everything else is the body.
        let frontLimit: Double = c.z + 0.085
        var body: Box = Box()
        var marks: Box = Box()
        var markVertices: Int = 0
        var corner: Bool = false
        var reach: [Double] = [-Double.infinity, -Double.infinity, -Double.infinity, -Double.infinity]
        for p in positions {
            if p.z > frontLimit {
                let dx: Double = p.x - hub.x
                let dy: Double = p.y - hub.y
                let dz: Double = p.z - hub.z
                for (index, direction) in dialDirections.enumerated() {
                    reach[index] = max(reach[index], dx * direction.x + dy * direction.y + dz * direction.z)
                }
                if abs(dx) > 0.036 && abs(dy) > 0.036 && abs(dz) > 0.036 { corner = true }
            } else if p.y >= c.y + 0.085 {
                marks.add(p)
                markVertices += 1
            } else {
                body.add(p)
            }
        }
        if reference.sphere > 0 { found.counts[0] += markVertices / reference.sphere }
        if markVertices != chamber.arm * reference.sphere {
            found.chambers.append("\(label): \(markVertices) mark vertices for arm \(chamber.arm)")
        }
        let bodyLo: Vec3 = Vec3(c.x - bodyHalf.x, c.y - bodyHalf.y, c.z - bodyHalf.z)
        let bodyHi: Vec3 = Vec3(c.x + bodyHalf.x, c.y + bodyHalf.y, c.z + bodyHalf.z)
        if !near(body.lo, bodyLo) || !near(body.hi, bodyHi) {
            found.chambers.append("\(label): body \(body.lo) … \(body.hi), expected \(bodyLo) … \(bodyHi)")
        }
        if chamber.arm > 0 {
            let low: Double = c.y + markLift - markRadius
            let high: Double = c.y + markLift + markRadius
            if !near(marks.lo.y, low) || !near(marks.hi.y, high) || !near(marks.mid.x, c.x)
                || !near(marks.mid.z, c.z) {
                found.chambers.append("\(label): marks \(marks.lo) … \(marks.hi)")
            }
            let span: Double = 0.15 * Double(chamber.arm - 1) / 2 + markRadius
            if marks.hi.x > c.x + span + tolerance || marks.lo.x < c.x - span - tolerance {
                found.chambers.append("\(label): marks spread \(marks.lo.x) … \(marks.hi.x), at most ±\(span)")
            }
        }
        guard dial >= 0, dial < 4 else {
            found.chambers.append("\(label): dial \(dial) outside 0 … 3")
            return
        }
        // The pointer's far pole lies at hub + (0.16 + 0.035) · direction; the hub, the lock and the pointer's
        // sides reach at most 0.07 in the other three directions.
        if !near(reach[dial] - pointerRadius, pointerLength) {
            found.chambers.append("\(label): dial \(dial) pointer reaches \(reach[dial] - pointerRadius)")
        }
        for other in 0..<4 where other != dial && reach[other] > 0.07 {
            found.chambers.append("\(label): dial \(dial) also reaches \(reach[other]) towards \(other)")
        }
        if corner == chamber.adjustable {
            let shape: String = corner ? "a lock cube" : "a hub sphere"
            found.chambers.append("\(label): \(chamber.adjustable ? "adjustable" : "fixed") chamber shows \(shape)")
        }
    }

    /// A source: the emitter sphere at (x_source, y_0, z_p), `harmonic` marks stacked from y + 0.17, a collar only
    /// when the packet's harmonic may change.
    static func inspectSource(_ level: Level, part: PrismScenePart, harmonic: Int, reference: RowCounts,
                              label: String, into found: inout Inspection) {
        let packet: PrismPacket = level.packets[part.index]
        let collared: Bool = packet.allowed.count > 1
        let e: Vec3 = Vec3(laneX(packet.source, lanes: level.lanes), rowY(0, layers: level.layers),
                           packetZ(part.index, packets: level.packets.count))
        let positions: [Vec3] = part.mesh.positions
        let wanted: Int = reference.sphere + harmonic * reference.sphere + (collared ? reference.collar : 0)
        if positions.count != wanted {
            found.sources.append("\(label): \(positions.count) vertices, expected \(wanted)")
        }
        var all: Box = Box()
        var marks: Box = Box()
        var markVertices: Int = 0
        var collarVertices: Int = 0
        for p in positions {
            all.add(p)
            if p.y >= e.y + 0.12 {
                marks.add(p)
                markVertices += 1
            } else if abs(p.y - e.y) <= 0.0201 && across(p, from: e) >= 0.1199 {
                collarVertices += 1
            }
        }
        if reference.sphere > 0 { found.counts[4] += markVertices / reference.sphere }
        if collarVertices > 0 { found.counts[5] += 1 }
        if markVertices != harmonic * reference.sphere {
            found.sources.append("\(label): \(markVertices) mark vertices for harmonic \(harmonic)")
        }
        if collarVertices != (collared ? reference.collar : 0) {
            found.sources.append("\(label): \(collarVertices) collar vertices, allowed \(packet.allowed)")
        }
        if !near(all.lo.y, e.y - emitterRadius) || !near(all.mid.x, e.x) || !near(all.mid.z, e.z) {
            found.sources.append("\(label): source \(all.lo) … \(all.hi), emitter at \(e)")
        }
        if harmonic > 0 {
            let low: Double = e.y + harmonicStart - harmonicRadius
            let high: Double = e.y + harmonicStart + harmonicStep * Double(harmonic - 1) + harmonicRadius
            if !near(marks.lo.y, low) || !near(marks.hi.y, high) || !near(marks.mid.x, e.x)
                || !near(marks.mid.z, e.z) {
                found.sources.append("\(label): marks \(marks.lo) … \(marks.hi), expected y \(low) … \(high)")
            }
        }
    }

    /// A light part: one sphere per facet with a non-zero numerator, centred on the facet at the packet's depth with
    /// the radius of research D3; none on a dark facet.
    static func inspectLight(_ level: Level, part: PrismScenePart, readout: OpticsReadout, sphere: Int, label: String,
                             into found: inout Inspection) {
        let z: Double = packetZ(part.index, packets: level.packets.count)
        var centres: [Vec3] = []
        var radii: [Double] = []
        for layer in 1...level.layers {
            for lane in 0..<level.lanes {
                let n: Int = readout.numerator(layer: layer, lane: lane)
                guard n > 0 else { continue }
                centres.append(Vec3(laneX(lane, lanes: level.lanes), rowY(layer, layers: level.layers), z))
                radii.append(lightRadius(n, layer: layer))
            }
        }
        let positions: [Vec3] = part.mesh.positions
        guard positions.count == centres.count * sphere else {
            found.light.append("\(label): \(positions.count) vertices for \(centres.count) lit facets of \(sphere)")
            return
        }
        found.counts[1] += centres.count
        found.light += unmatched(boxes(positions, size: sphere), centres: centres, halfHeights: radii, label: label)
    }

    /// The ring part: one band 0.17 … 0.20 × ±0.03 around each target bead at its packet's depth.
    static func inspectRings(_ level: Level, part: PrismScenePart, band: Int, label: String,
                             into found: inout Inspection) {
        var centres: [Vec3] = []
        for (packet, prism) in level.packets.enumerated() {
            for bead in prism.beads {
                centres.append(Vec3(laneX(bead.lane, lanes: level.lanes), rowY(bead.layer, layers: level.layers),
                                    packetZ(packet, packets: level.packets.count)))
            }
        }
        let positions: [Vec3] = part.mesh.positions
        guard positions.count == centres.count * band else {
            found.rings.append("\(label): \(positions.count) vertices for \(centres.count) rings of \(band)")
            return
        }
        found.counts[2] += centres.count
        let found0: [Box] = boxes(positions, size: band)
        found.rings += unmatched(found0, centres: centres, halfHeights: nil, label: label)
        var start: Int = 0
        for (index, box) in found0.enumerated() {
            var stray: Int = 0
            for p in positions[start..<(start + band)] {
                let r: Double = across(p, from: box.mid)
                let onWall: Bool = near(r, ringInner) || near(r, ringOuter)
                let onFace: Bool = near(p.y, box.mid.y - ringHalfHeight) || near(p.y, box.mid.y + ringHalfHeight)
                if !onWall || !onFace { stray += 1 }
            }
            if stray > 0 { found.rings.append("\(label) ring \(index): \(stray) vertices off the band") }
            start += band
        }
    }

    /// The cage part: four bars per trap at x ± 0.22 and z ± (0.44 (P − 1) ÷ 2 + 0.22), from y − 0.22 to y + 0.22.
    static func inspectCages(_ level: Level, part: PrismScenePart, bar: Int, label: String,
                             into found: inout Inspection) {
        let depth: Double = cageDepth(packets: level.packets.count)
        var centres: [Vec3] = []
        for trap in level.traps {
            let x: Double = laneX(trap.lane, lanes: level.lanes)
            let y: Double = rowY(trap.layer, layers: level.layers)
            for sx in [-1.0, 1.0] {
                for sz in [-1.0, 1.0] { centres.append(Vec3(x + sx * barOffset, y, sz * depth)) }
            }
        }
        let positions: [Vec3] = part.mesh.positions
        guard positions.count == centres.count * bar else {
            found.rings.append("\(label): \(positions.count) vertices for \(centres.count) bars of \(bar)")
            return
        }
        found.counts[3] += centres.count
        let found0: [Box] = boxes(positions, size: bar)
        found.rings += unmatched(found0, centres: centres, halfHeights: nil, label: label)
        for (index, box) in found0.enumerated() where !near(box.halfHeight, barOffset + barRadius) {
            found.rings.append("\(label) bar \(index): half height \(box.halfHeight)")
        }
        let deepest: Double = packetZ(level.packets.count - 1, packets: level.packets.count) + 0.16
        if depth - barRadius < deepest {
            found.rings.append("\(label): bars at ±\(depth) do not span the packets' depth")
        }
    }

    /// The record mismatches against `seenPhase`, `readout` and `judge` (US4 AC3, SC-004).
    static func recordMismatches(_ level: Level, _ snapshot: Snapshot, readouts lights: [OpticsReadout],
                                 label: String) -> [String] {
        var lines: [String] = []
        let setting: PrismSetting = snapshot.setting
        let judgement: String = Crystal.judge(level, setting).canonicalText
        if snapshot.judgement != judgement { lines.append("\(label): judgement \(snapshot.judgement), \(judgement)") }
        if snapshot.chambers.count != level.chambers.count {
            lines.append("\(label): \(snapshot.chambers.count) chamber records for \(level.chambers.count)")
        } else {
            for index in 0..<level.chambers.count {
                let record: PrismChamberRecord = snapshot.chambers[index]
                var seen: [Int] = []
                for packet in 0..<level.packets.count {
                    seen.append(Crystal.seenPhase(level, setting, chamber: index, packet: packet))
                }
                if record.chamber != index || record.dial != setting.phases[index] || record.seen != seen {
                    lines.append("\(label) chamber \(index): record \(record), seen \(seen)")
                }
            }
        }
        if snapshot.lights.count != level.packets.count {
            lines.append("\(label): \(snapshot.lights.count) light records for \(level.packets.count) packets")
        } else {
            for packet in 0..<level.packets.count {
                let record: PrismLightRecord = snapshot.lights[packet]
                var numerators: [Int] = []
                for layer in 1...level.layers {
                    for lane in 0..<level.lanes {
                        numerators.append(lights[packet].numerator(layer: layer, lane: lane))
                    }
                }
                if record.packet != packet || record.harmonic != setting.harmonics[packet]
                    || record.numerators != numerators {
                    lines.append("\(label) light \(packet): record differs from the readout")
                }
            }
        }
        var rings: [PrismRingRecord] = []
        for (packet, prism) in level.packets.enumerated() {
            for bead in prism.beads {
                let n: Int = lights[packet].numerator(layer: bead.layer, lane: bead.lane)
                let full: Bool = lights[packet].isFull(layer: bead.layer, lane: bead.lane)
                rings.append(PrismRingRecord(packet: packet, layer: bead.layer, lane: bead.lane, numerator: n,
                                             full: full))
                if full != (n == 1 << (2 * bead.layer)) { lines.append("\(label): full differs from n = 4^layer") }
            }
        }
        if snapshot.rings != rings { lines.append("\(label): ring records \(snapshot.rings), expected \(rings)") }
        var cages: [PrismCageRecord] = []
        for (index, trap) in level.traps.enumerated() {
            var first: Int = -1
            for packet in 0..<lights.count where lights[packet].numerator(layer: trap.layer, lane: trap.lane) > 0 {
                first = packet
                break
            }
            cages.append(PrismCageRecord(trap: index, layer: trap.layer, lane: trap.lane, lit: first >= 0,
                                         packet: first))
        }
        if snapshot.cages != cages { lines.append("\(label): cage records \(snapshot.cages), expected \(cages)") }
        return lines
    }

    /// Why the bounds are not `MeshBounds.sphere(enclosing:)` of the parts or the camera not their authored framing;
    /// nil when both are.
    static func boundsMismatch(_ snapshot: Snapshot) -> String? {
        var meshes: [Mesh] = []
        for part in snapshot.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        if !near(snapshot.boundsCentre, sphere.centre) { return "centre \(snapshot.boundsCentre), \(sphere.centre)" }
        if abs(snapshot.boundsRadius - sphere.radius) > tolerance {
            return "radius \(snapshot.boundsRadius), expected \(sphere.radius)"
        }
        let framing: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
        if SceneCompiler.camera(snapshot) != framing { return "the camera does not frame the bounds" }
        return nil
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, setting: PrismSetting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try SceneCompiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, setting: PrismSetting, budget: FamilyBudget) -> SceneError? {
        do throws(SceneError) {
            _ = try SceneCompiler.compile(level, setting: setting, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, setting: PrismSetting, tier: Int) -> SceneError? {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        do throws(SceneError) {
            _ = try cache.snapshot(setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Hand-built levels (each valid under PhasePrismLevel's rules)

    /// A chamber in `layer` joining `lane` and `lane + 1`.
    static func chamber(layer: Int, lane: Int, arm: Int, phase: Int, adjustable: Bool) -> PrismChamber {
        PrismChamber(lane: lane, layer: layer, arm: arm, phase: phase, adjustable: adjustable)
    }

    /// The facets of (layer, lane) pairs.
    static func facets(_ pairs: [[Int]]) -> [PrismFacet] {
        var result: [PrismFacet] = []
        for pair in pairs where pair.count == 2 { result.append(PrismFacet(layer: pair[0], lane: pair[1])) }
        return result
    }

    /// The smallest level, pp-001's shape: 2 lanes, 2 layers, one adjustable arm-0 chamber (lane 0, layer 1, phase
    /// 1), one packet from lane 1 at harmonic 1 (allowed [1]) with the bead (2, 0), no trap: 5 parts.
    static func smallestLevel() throws(PhasePrismError) -> Level {
        try Level(id: "pp-edge-smallest", lanes: 2, layers: 2,
                  chambers: [chamber(layer: 1, lane: 0, arm: 0, phase: 1, adjustable: true)],
                  packets: [PrismPacket(source: 1, harmonic: 1, allowed: [1], beads: facets([[2, 0]]))],
                  traps: [], budget: 5)
    }

    /// The rules maximum: 6 lanes, 8 layers, 24 chambers of arm 3 (lanes 0, 2 and 4 of every layer; the first 6
    /// adjustable, so 4⁶ · 4³ = 262,144 settings), 3 packets from lanes 0, 2 and 3 at harmonics 1, 2 and 4 over
    /// [1, 2, 3, 4], each with 8 beads (one per layer on lanes 0, 1 and 2), 12 traps (lane 5 of every layer, lane 4
    /// of layers 1 … 4). 33 parts.
    static func maximumLevel() throws(PhasePrismError) -> Level {
        var chambers: [PrismChamber] = []
        for layer in 1...8 {
            for lane in stride(from: 0, through: 4, by: 2) {
                chambers.append(chamber(layer: layer, lane: lane, arm: 3, phase: (layer + lane) % 4,
                                        adjustable: chambers.count < 6))
            }
        }
        let sources: [Int] = [0, 2, 3]
        let harmonics: [Int] = [1, 2, 4]
        var packets: [PrismPacket] = []
        for packet in 0..<3 {
            var beads: [PrismFacet] = []
            for layer in 1...8 { beads.append(PrismFacet(layer: layer, lane: packet)) }
            packets.append(PrismPacket(source: sources[packet], harmonic: harmonics[packet], allowed: [1, 2, 3, 4],
                                       beads: beads))
        }
        var traps: [PrismFacet] = []
        for layer in 1...8 { traps.append(PrismFacet(layer: layer, lane: 5)) }
        for layer in 1...4 { traps.append(PrismFacet(layer: layer, lane: 4)) }
        return try Level(id: "pp-edge-maximum", lanes: 6, layers: 8, chambers: chambers, packets: packets,
                         traps: traps, budget: 60)
    }

    /// The dim facet of analysis A1: 4 lanes, 8 layers, source lane 1, fixed arm-0 chambers (layer, lane, phase)
    /// (1, 1, 3), (2, 0, 0), (2, 2, 0), (3, 2, 3), (4, 1, 1), (5, 0, 3), (6, 1, 1), (7, 0, 2), (8, 0, 3); lane 0 after
    /// layer 8 reads 1,024 / 65,536 = 1/64. The packet's harmonic turns over [1, 2] (arm 0: the light is unchanged),
    /// so one move exists; its bead is the dim facet (8, 0).
    static func dimLevel() throws(PhasePrismError) -> Level {
        let rows: [[Int]] = [[1, 1, 3], [2, 0, 0], [2, 2, 0], [3, 2, 3], [4, 1, 1], [5, 0, 3], [6, 1, 1], [7, 0, 2],
                             [8, 0, 3]]
        var chambers: [PrismChamber] = []
        for row in rows {
            chambers.append(chamber(layer: row[0], lane: row[1], arm: 0, phase: row[2], adjustable: false))
        }
        return try Level(id: "pp-edge-dim", lanes: 4, layers: 8, chambers: chambers,
                         packets: [PrismPacket(source: 1, harmonic: 1, allowed: [1, 2], beads: facets([[8, 0]]))],
                         traps: [], budget: 10)
    }

    /// Arm 0 and arm 3, fixed and adjustable: 4 lanes, 2 layers; chambers 0 (layer 1, lanes 0–1, arm 0, phase 1,
    /// fixed), 1 (layer 1, lanes 2–3, arm 3, phase 2, adjustable), 2 (layer 2, lanes 1–2, arm 1, phase 0,
    /// adjustable); packet 0 from lane 1 at harmonic 2 (allowed [2], no collar) with bead (2, 1), packet 1 from lane 0
    /// at harmonic 1 over [1, 3] (a collar) with beads (1, 0), (2, 2); a trap at (1, 3). Also the refusal level.
    static func kindsLevel() throws(PhasePrismError) -> Level {
        let chambers: [PrismChamber] = [chamber(layer: 1, lane: 0, arm: 0, phase: 1, adjustable: false),
                                        chamber(layer: 1, lane: 2, arm: 3, phase: 2, adjustable: true),
                                        chamber(layer: 2, lane: 1, arm: 1, phase: 0, adjustable: true)]
        let packets: [PrismPacket] = [PrismPacket(source: 1, harmonic: 2, allowed: [2], beads: facets([[2, 1]])),
                                      PrismPacket(source: 0, harmonic: 1, allowed: [1, 3],
                                                  beads: facets([[1, 0], [2, 2]]))]
        return try Level(id: "pp-edge-kinds", lanes: 4, layers: 2, chambers: chambers, packets: packets,
                         traps: facets([[1, 3]]), budget: 10)
    }

    /// Two packets on one facet: 3 lanes, 1 layer, one adjustable arm-1 chamber on lanes 1–2 (phase 0); packets 0
    /// and 1 from lane 0 (no coupler there, so both light (1, 0) fully; packet 1 over [1, 2]), packet 2 from lane 2
    /// (seen phase 1 at the start: half its light reaches the trap at (1, 1)).
    static func sharedFacetLevel() throws(PhasePrismError) -> Level {
        let packets: [PrismPacket] = [PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: facets([[1, 0]])),
                                      PrismPacket(source: 0, harmonic: 1, allowed: [1, 2], beads: facets([[1, 0]])),
                                      PrismPacket(source: 2, harmonic: 1, allowed: [1], beads: facets([[1, 2]]))]
        return try Level(id: "pp-edge-shared", lanes: 3, layers: 1,
                         chambers: [chamber(layer: 1, lane: 1, arm: 1, phase: 0, adjustable: true)],
                         packets: packets, traps: facets([[1, 1]]), budget: 6)
    }

    /// The `certifiedImpossible` level (core counterexample 1, r03-g08-cx-one-harmonic): 2 lanes, 1 layer, one
    /// adjustable arm-1 chamber (phase 0); packets A and B from lane 0 at harmonic 1 (fixed) with beads (1, 0) and
    /// (1, 1). The judgement is "impossible" at every setting.
    static func impossibleLevel() throws(PhasePrismError) -> Level {
        let packets: [PrismPacket] = [PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: facets([[1, 0]])),
                                      PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: facets([[1, 1]]))]
        return try Level(id: "pp-edge-impossible", lanes: 2, layers: 1,
                         chambers: [chamber(layer: 1, lane: 0, arm: 1, phase: 0, adjustable: true)],
                         packets: packets, traps: [], budget: 6, certifiedImpossible: true)
    }

    /// One edge level with the settings it is compiled at.
    struct EdgeCase {
        let level: Level
        let settings: [PrismSetting]
    }

    /// The edge levels with the settings each is compiled at: the start, then every distinct setting one legal move
    /// away, in move order.
    static func edgeCases() throws -> [EdgeCase] {
        let levels: [Level] = [try smallestLevel(), try maximumLevel(), try dimLevel(), try kindsLevel(),
                               try sharedFacetLevel(), try impossibleLevel()]
        var result: [EdgeCase] = []
        for level in levels {
            let puzzle: Puzzle = Puzzle(level: level)
            var settings: [PrismSetting] = [level.startSetting]
            for move in puzzle.moves(in: level.startSetting) {
                if let next = puzzle.apply(move, to: level.startSetting), !settings.contains(next) {
                    settings.append(next)
                }
            }
            result.append(EdgeCase(level: level, settings: settings))
        }
        return result
    }

    // MARK: T-R03G0804-004 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        #expect(Self.rowCounts.count == 4, "the reference shapes build")
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            #expect(record.keys == record.expectedKeys, "\(record.label): parts \(record.keys)")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
            #expect(record.inspection.counts == record.expectedCounts,
                    "\(record.label): marks, beads, rings, bars, harmonic marks, collars \(record.inspection.counts)")
            #expect(record.inspection.bounds.isEmpty, "\(record.inspection.bounds.prefix(2))")
        }
        let kinds: [PrismPartKind] = PrismPartKind.allCases
        let expectedKinds: [PrismPartKind] = [.frame, .chamber, .source, .light, .rings, .cages]
        #expect(kinds == expectedKinds)
        let raw: [String] = ["frame", "chamber", "source", "light", "rings", "cages"]
        for (offset, kind) in kinds.enumerated() where offset < raw.count {
            #expect(kind.rawValue == raw[offset], "the digest names kind \(offset)")
        }
        var withTraps: Int = 0
        for entry in curriculum.entries where !entry.level.traps.isEmpty { withTraps += 1 }
        print("PROBE scene-levels-with-traps \(withTraps)")
    }

    @Test func worldMappingIsExact() throws {
        for lanes in 2...6 {
            for lane in 0..<lanes {
                let x: Double = SceneCompiler.laneX(lane, lanes: lanes)
                #expect(Self.near(x, Self.laneX(lane, lanes: lanes), 1e-12), "lane \(lane) of \(lanes)")
            }
            #expect(Self.near(SceneCompiler.laneX(0, lanes: lanes) + SceneCompiler.laneX(lanes - 1, lanes: lanes), 0,
                              1e-12), "\(lanes) lanes centred on x = 0")
        }
        for layers in 1...8 {
            for row in 0...layers {
                let y: Double = SceneCompiler.rowY(row, layers: layers)
                #expect(Self.near(y, Self.rowY(row, layers: layers), 1e-12), "row \(row) of \(layers)")
            }
        }
        #expect(Self.near(SceneCompiler.rowY(0, layers: 8), 3.6, 1e-12), "the entry row of 8 layers at y 3.60")
        for packets in 1...3 {
            for packet in 0..<packets {
                let z: Double = SceneCompiler.packetZ(packet, packets: packets)
                #expect(Self.near(z, Self.packetZ(packet, packets: packets), 1e-12), "packet \(packet) of \(packets)")
            }
        }
        #expect(SceneCompiler.packetZ(0, packets: 1) == 0, "one packet at z = 0")
        #expect(Self.near(SceneCompiler.packetZ(2, packets: 3), 0.44, 1e-12))
        for layer in 1...8 {
            let denominator: Int = 1 << (2 * layer)
            #expect(Self.near(SceneCompiler.lightRadius(numerator: denominator, layer: layer), 0.16, 1e-12),
                    "a full facet of layer \(layer) has radius 0.16")
            var n: Int = 1
            while n <= denominator {
                let radius: Double = SceneCompiler.lightRadius(numerator: n, layer: layer)
                #expect(Self.near(radius, Self.lightRadius(n, layer: layer), 1e-12), "n \(n) layer \(layer)")
                #expect(radius > 0.05, "at least the 0.05 floor")
                n *= 2
            }
        }
        #expect(Self.near(SceneCompiler.lightRadius(numerator: 1_024, layer: 8), 0.05 + 0.11 / 8, 1e-12),
                "the 1/64 facet")
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.mapping }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    @Test func lightBeadsSitOnLitFacetsOnly() throws {
        var lines: [String] = []
        var beads: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.light
            beads += record.inspection.counts[1]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(beads > 0, "the curriculum shows light beads")
        // Counterexamples 1 and 3: a dark facet gets no bead, the dimmest lit facet still one of radius ≥ 0.05.
        let smallest: Level = try Self.smallestLevel()
        for phase in 0...3 {
            let board: PrismSetting = PrismSetting(phases: [phase], harmonics: [1])
            let snapshot: Snapshot = try SceneCompiler.compile(smallest, setting: board, tier: 0)
            let readout: OpticsReadout = Crystal.readout(smallest, board, packet: 0)
            var lit: Int = 0
            for layer in 1...2 {
                for lane in 0..<2 where readout.numerator(layer: layer, lane: lane) > 0 { lit += 1 }
            }
            let sphere: Int = Self.counts(0)?.sphere ?? -1
            #expect(Self.positions(snapshot, .light, 0).count == lit * sphere, "phase \(phase): \(lit) beads")
            let inspection: Inspection = Self.inspect(smallest, snapshot, label: "smallest phase \(phase)")
            #expect(inspection.light.isEmpty, "\(inspection.light.prefix(3))")
        }
        print("PROBE scene-light-beads \(beads)")
    }

    @Test func chambersShowArmDialAndKind() throws {
        var lines: [String] = []
        var marks: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.chambers
            marks += record.inspection.counts[0]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // Every dial of the arm-3 adjustable chamber, beside the arm-0 fixed one (a lock, no marks).
        let level: Level = try Self.kindsLevel()
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        for dial in 0...3 {
            let board: PrismSetting = PrismSetting(phases: [1, dial, 0], harmonics: [2, 1])
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 0)
            let inspection: Inspection = Self.inspect(level, snapshot, label: "kinds dial \(dial)")
            #expect(inspection.chambers.isEmpty, "\(inspection.chambers.prefix(3))")
            #expect(inspection.counts[0] == 0 + 3 + 1, "arm marks 0 + 3 + 1")
            #expect(Self.positions(snapshot, .chamber, 0).count == reference.body + reference.lock + reference.pointer,
                    "arm 0, fixed: body, lock and pointer only")
            #expect(Self.positions(snapshot, .chamber, 1).count
                    == reference.body + 3 * reference.sphere + reference.sphere + reference.pointer,
                    "arm 3, adjustable: body, three marks, hub and pointer")
            if snapshot.chambers.count == 3 { #expect(snapshot.chambers[1].dial == dial) }
        }
        print("PROBE scene-arm-marks \(marks)")
    }

    @Test func sourcesShowHarmonicAndKind() throws {
        var lines: [String] = []
        var marks: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.sources
            marks += record.inspection.counts[4]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(marks > 0)
        // Counterexample 2: the collar is shape, not colour; packet 0 (allowed [2]) has none, packet 1 ([1, 3]) one.
        let level: Level = try Self.kindsLevel()
        guard let reference = Self.counts(0) else {
            Issue.record("no reference counts")
            return
        }
        for harmonic in [1, 3] {
            let board: PrismSetting = PrismSetting(phases: [1, 2, 0], harmonics: [2, harmonic])
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: 0)
            let inspection: Inspection = Self.inspect(level, snapshot, label: "kinds harmonic \(harmonic)")
            #expect(inspection.sources.isEmpty, "\(inspection.sources.prefix(3))")
            #expect(inspection.counts[4] == 2 + harmonic && inspection.counts[5] == 1)
            #expect(Self.positions(snapshot, .source, 0).count == 3 * reference.sphere, "emitter and two marks")
            #expect(Self.positions(snapshot, .source, 1).count
                    == (1 + harmonic) * reference.sphere + reference.collar, "emitter, marks and collar")
        }
    }

    @Test func ringsAndCagesSitOnTheirFacets() throws {
        var lines: [String] = []
        var rings: Int = 0
        var bars: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.rings
            rings += record.inspection.counts[2]
            bars += record.inspection.counts[3]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(rings > 0)
        // Two rings on one facet at two depths, one cage spanning all three packets.
        let level: Level = try Self.sharedFacetLevel()
        let snapshot: Snapshot = try SceneCompiler.compile(level, setting: level.startSetting, tier: 0)
        let inspection: Inspection = Self.inspect(level, snapshot, label: "shared")
        #expect(inspection.rings.isEmpty, "\(inspection.rings.prefix(3))")
        #expect(inspection.counts[2] == 3 && inspection.counts[3] == 4)
        #expect(snapshot.cages.count == 1)
        if let cage = snapshot.cages.first {
            #expect(cage.lit && cage.packet == 2, "the trap at (1, 1) is lit first by packet 2: \(cage)")
        }
        print("PROBE scene-rings \(rings) cage-bars \(bars)")
    }

    @Test func recordsEqualTheCrystal() throws {
        var lines: [String] = []
        var checked: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.records
            checked += 1
        }
        #expect(checked == 800)
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    @Test func oneStepChangesOnlyItsParts() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var steps: Int = 0
        var harmonicSteps: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let puzzle: Puzzle = Puzzle(level: level)
            var setting: PrismSetting = level.startSetting
            var previous: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("\(level.id) move \(move) refused")
                    break
                }
                setting = next
                let current: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 3)
                steps += 1
                #expect(Self.partKeys(previous) == Self.partKeys(current))
                var stepped: Int = -1
                var packet: Int = -1
                switch move.variable {
                case .chamber(let index): stepped = index
                case .harmonic(packet: let index): packet = index
                }
                if packet >= 0 { harmonicSteps += 1 }
                for index in 0..<min(previous.parts.count, current.parts.count) {
                    let before: PrismScenePart = previous.parts[index]
                    let after: PrismScenePart = current.parts[index]
                    let name: String = "\(level.id) move \(steps): \(before.kind.rawValue) \(before.index)"
                    switch before.kind {
                    case .frame, .rings, .cages:
                        #expect(before.mesh == after.mesh, "\(name) keeps its mesh")
                    case .chamber:
                        #expect((before.mesh != after.mesh) == (before.index == stepped),
                                "\(name) changes only when turned")
                    case .source:
                        #expect((before.mesh != after.mesh) == (before.index == packet),
                                "\(name) changes only with its harmonic")
                    case .light:
                        break
                    }
                }
                previous = current
            }
            #expect(setting == entry.target, "\(level.id): the moves reach the target")
        }
        #expect(steps > 0)
        print("PROBE scene-one-step \(steps) harmonic-steps \(harmonicSteps)")
    }

    // MARK: T-R03G0804-006 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(PrismSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < PrismSceneDetail.table.count {
            let detail: PrismSceneDetail = PrismSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.sphereSegments, detail.bandSegments, detail.capsuleSegments,
                                 detail.bevelSegments]
            #expect(actual == row, "detail row \(index) (research D5)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.waveMathematics, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls <= budget.maxDrawCalls, "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.drawCalls == record.keys.count, "\(record.label): one draw call per part")
            #expect(record.vertexCount == record.meshVertices, "\(record.label): the plan counts every mesh vertex")
        }
        var largestRatio: Double = 0
        var group: Int = 0
        while group + 3 < records.count {
            let tier0: SceneRecord = records[group]
            let tier3: SceneRecord = records[group + 3]
            group += 4
            guard tier0.failure == nil, tier3.failure == nil, tier0.vertexCount > 0 else { continue }
            #expect(tier0.tier == 0 && tier3.tier == 3)
            let ratio: Double = Double(tier3.vertexCount) / Double(tier0.vertexCount)
            largestRatio = max(largestRatio, ratio)
            #expect(tier3.vertexCount < tier0.vertexCount,
                    "\(tier3.label): \(tier3.vertexCount) vs \(tier0.vertexCount) at tier 0")
            #expect(tier3.keys == tier0.keys, "\(tier3.label): same parts")
            #expect(tier3.inspection.counts == tier0.inspection.counts,
                    "\(tier3.label): same chamber marks, light beads, rings and cages")
        }
        print("PROBE tier3-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.chambers == full.chambers && stepped.lights == full.lights, "the records are kept")
        #expect(stepped.rings == full.rings && stepped.cages == full.cages && stepped.judgement == full.judgement)
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        let inspection: Inspection = Self.inspect(entry.level, stepped, label: "stepped")
        #expect(inspection.all.isEmpty, "\(inspection.all.prefix(3))")
        #expect(inspection.counts == Self.expectedCounts(entry.level, setting: entry.target),
                "no mark, bead, ring or bar dropped")
        let tier1: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, setting: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0, "the refusal names the requested tier")
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G0804-008 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.keys.count
            for line in record.openParts { open.append(line) }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts \(parts)")
    }

    @Test func edgeLevelsAreClosed() throws {
        var open: [String] = []
        var mismatches: [String] = []
        var maximumTier3: Int = 0
        let tier3: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 3)
        for edge in try Self.edgeCases() {
            let level: Level = edge.level
            #expect(edge.settings.count >= 2, "\(level.id): a legal move exists")
            var checked: Set<String> = []
            for (which, board) in edge.settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) setting \(which) tier \(tier)"
                    let snapshot: Snapshot = try SceneCompiler.compile(level, setting: board, tier: tier)
                    #expect(Self.partKeys(snapshot) == Self.expectedKeys(level), "\(label): parts")
                    let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
                    #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                    #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                    #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                    open += Self.keyedOpenParts(snapshot, label: label, checked: &checked)
                    let inspection: Inspection = Self.inspect(level, snapshot, label: label)
                    mismatches += inspection.all
                    #expect(inspection.counts == Self.expectedCounts(level, setting: board),
                            "\(label): \(inspection.counts)")
                    if level.id == "pp-edge-maximum" && tier == 3 {
                        maximumTier3 = max(maximumTier3, snapshot.vertexCount)
                    }
                    if level.id == "pp-edge-impossible" {
                        #expect(snapshot.judgement == "impossible", "\(label): \(snapshot.judgement)")
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The smallest level: 5 parts. The rules maximum: 33 parts within tier 3's budget.
        let smallest: Level = try Self.smallestLevel()
        #expect(Self.expectedKeys(smallest) == ["frame 0", "chamber 0", "source 0", "light 0", "rings 0"])
        let maximum: Level = try Self.maximumLevel()
        #expect(Self.expectedKeys(maximum).count == 33)
        #expect(maximum.chambers.count == 24 && maximum.packets.count == 3 && maximum.traps.count == 12)
        #expect(maximumTier3 > 0 && maximumTier3 <= tier3.maxVertices, "\(maximumTier3) vertices at tier 3")
        // The 1/64 facet: lane 0 after layer 8 reads 1,024 / 65,536; its bead has radius 0.05 + 0.11 ÷ 8.
        let dim: Level = try Self.dimLevel()
        let readout: OpticsReadout = Crystal.readout(dim, dim.startSetting, packet: 0)
        #expect(readout.numerator(layer: 8, lane: 0) == 1_024 && readout.denominator(layer: 8) == 65_536)
        let dimScene: Snapshot = try SceneCompiler.compile(dim, setting: dim.startSetting, tier: 0)
        if let light = dimScene.lights.first, light.numerators.count == 32 {
            #expect(light.numerators[7 * 4 + 0] == 1_024, "the record keeps the 1/64 numerator")
        }
        let sphere: Int = Self.counts(0)?.sphere ?? -1
        let centre: Vec3 = Vec3(Self.laneX(0, lanes: 4), Self.rowY(8, layers: 8), 0)
        var dimBeads: Int = 0
        for box in Self.boxes(Self.positions(dimScene, .light, 0), size: sphere) where Self.near(box.mid, centre) {
            dimBeads += 1
            #expect(Self.near(box.halfHeight, 0.05 + 0.11 / 8), "the dim bead's radius \(box.halfHeight)")
        }
        #expect(dimBeads == 1, "one bead on the 1/64 facet")
        // Arm 0: no mark (the kinds level's chamber 0 at tier 0).
        let kinds: Level = try Self.kindsLevel()
        let kindsScene: Snapshot = try SceneCompiler.compile(kinds, setting: kinds.startSetting, tier: 0)
        if let reference = Self.counts(0) {
            #expect(Self.positions(kindsScene, .chamber, 0).count
                    == reference.body + reference.lock + reference.pointer, "arm 0: no mark")
        }
        // Two packets on one facet: beads at (1, 0) on the depths of packets 0 and 1.
        let shared: Level = try Self.sharedFacetLevel()
        let sharedScene: Snapshot = try SceneCompiler.compile(shared, setting: shared.startSetting, tier: 0)
        for packet in 0..<2 {
            let facet: Vec3 = Vec3(Self.laneX(0, lanes: 3), Self.rowY(1, layers: 1), Self.packetZ(packet, packets: 3))
            var hits: Int = 0
            for box in Self.boxes(Self.positions(sharedScene, .light, packet), size: sphere)
            where Self.near(box.mid, facet) {
                hits += 1
                #expect(Self.near(box.halfHeight, 0.16), "packet \(packet): a full bead")
            }
            #expect(hits == 1, "packet \(packet) lights (1, 0) at its own depth")
        }
        #expect(sharedScene.rings.count == 3 && sharedScene.rings[0].full && sharedScene.rings[1].full)
        print("PROBE scene-maximum-vertices tier3 \(maximumTier3)")
    }

    // MARK: T-R03G0804-010 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "pp-%03d", index + 1))
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(digest.count == 64)
            var hex: Bool = true
            for character in digest where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): lowercase hex")
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == again.digest)
            seen.insert(digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned != "RECORD" {
                #expect(digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
        // The digest names the tier and the setting.
        let entry: Entry = curriculum.entries[0]
        let target: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        let coarse: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 3)
        let start: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.level.startSetting, tier: 0)
        #expect(target.digest != coarse.digest && target.digest != start.digest)
    }

    @Test func replayGivesOneDigestPerMove() throws {
        let entry: Entry = try Self.catalog().entries[60]
        #expect(entry.level.id == "pp-061")
        let puzzle: Puzzle = Puzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var setting: PrismSetting = puzzle.start
            var digests: [String] = []
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: setting) else {
                    Issue.record("pp-061 move \(move) refused")
                    break
                }
                setting = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: setting, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(setting == entry.target, "pp-061's moves reach its target")
            passes.append(digests)
        }
        #expect(!entry.moves.isEmpty)
        #expect(passes[0].count == entry.moves.count, "one digest per move")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-moves \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: PhasePrismPlay = PhasePrismPlay(level: entry.level)
        if let move = entry.moves.first {
            switch move.variable {
            case .chamber(let chamber):
                _ = play.apply(.phase(chamber: chamber, direction: move.direction, tick: 1))
            case .harmonic(packet: let packet):
                _ = play.apply(.harmonic(packet: packet, direction: move.direction, tick: 1))
            }
        }
        let before: PrismPlayState = play.state
        let fingerprint: String = play.state.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        #expect(play.state.moves == (entry.moves.isEmpty ? 0 : 1), "the move was taken")
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, setting: play.state.setting, tier: tier)
        }
        var cache: PrismSceneCache = PrismSceneCache(level: play.level)
        _ = try cache.snapshot(setting: play.state.setting, tier: 0)
        _ = try cache.snapshot(setting: entry.target, tier: 0)
        _ = Self.compileRefusal(play.level, setting: play.state.setting, tier: 4)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    /// T-R03G0804-022 (FR-R03G0804-010, research D7): after one dial step of the first adjustable chamber of pp-061,
    /// the cache builds exactly one chamber part (the new (row, chamber, dial) key) and every other chamber part keeps
    /// its mesh digest.
    @Test func unchangedChamberPartIsReused() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.level.id == "pp-061" {
            chosen = entry
        }
        guard let entry = chosen else {
            Issue.record("pp-061 is missing")
            return
        }
        let level: Level = entry.level
        var target: Int = -1
        for (index, chamber) in level.chambers.enumerated() where chamber.adjustable && target < 0 {
            target = index
        }
        #expect(target >= 0, "pp-061 has an adjustable chamber")
        if target < 0 { return }
        let start: PrismSetting = level.startSetting
        var phases: [Int] = start.phases
        phases[target] = (phases[target] + 1) % 4
        let stepped: PrismSetting = PrismSetting(phases: phases, harmonics: start.harmonics)
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        let before: Snapshot = try cache.snapshot(setting: start, tier: 0)
        let builds: Int = cache.chamberBuilds
        let after: Snapshot = try cache.snapshot(setting: stepped, tier: 0)
        #expect(cache.chamberBuilds == builds + 1, "exactly one new chamber part")
        var compared: Int = 0
        for index in 0..<min(before.parts.count, after.parts.count) {
            let old: PrismScenePart = before.parts[index]
            let new: PrismScenePart = after.parts[index]
            guard old.kind == .chamber, new.kind == .chamber else { continue }
            if old.index == target {
                #expect(old.mesh.digest != new.mesh.digest, "the stepped chamber's pointer turns")
            } else {
                #expect(old.mesh.digest == new.mesh.digest, "chamber \(old.index) keeps its mesh")
                compared += 1
            }
        }
        #expect(compared == level.chambers.count - 1)
    }

    /// T-R03G0804-023 (FR-R03G0804-011): the closing judgement line of the digest separates a `certifiedImpossible`
    /// level from its physical twin, whose parts are equal.
    @Test func impossibleLevelDigestsApart() throws {
        let impossible: Level = try Self.impossibleLevel()
        let twin: Level = try Level(id: impossible.id, lanes: impossible.lanes, layers: impossible.layers,
                                    chambers: impossible.chambers, packets: impossible.packets,
                                    traps: impossible.traps, budget: impossible.budget, certifiedImpossible: false)
        let setting: PrismSetting = impossible.startSetting
        let a: Snapshot = try SceneCompiler.compile(impossible, setting: setting, tier: 0)
        let b: Snapshot = try SceneCompiler.compile(twin, setting: setting, tier: 0)
        #expect(a.parts == b.parts, "the light is physical: equal parts")
        #expect(a.lights == b.lights, "equal light records")
        #expect(a.judgement != b.judgement, "the judgements differ")
        #expect(a.digest != b.digest, "the digests differ")
        print("PROBE scene-judgement impossible \(a.judgement) twin \(b.judgement)")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        // pp-061, or the first later level whose moves number at least 3.
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 60 && entry.moves.count >= 3 {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level from pp-061 on has 3 or more moves")
            return
        }
        let level: Level = entry.level
        let packets: Int = level.packets.count
        let puzzle: Puzzle = Puzzle(level: level)
        // The build keys of research D7: a chamber part per (row, chamber, dial), a source per (row, packet,
        // harmonic), the light parts per snapshot.
        var chamberKeys: Set<String> = []
        var sourceKeys: Set<String> = []
        var snapshots: Int = 0
        func note(_ setting: PrismSetting, row: Int) {
            for (chamber, dial) in setting.phases.enumerated() { chamberKeys.insert("\(row) \(chamber) \(dial)") }
            for (packet, harmonic) in setting.harmonics.enumerated() {
                sourceKeys.insert("\(row) \(packet) \(harmonic)")
            }
            snapshots += 1
        }
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        var setting: PrismSetting = level.startSetting
        let first: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.chamberBuilds == level.chambers.count, "one chamber part per chamber")
        #expect(cache.sourceBuilds == packets, "one source part per packet")
        #expect(cache.lightBuilds == packets, "the light parts of one snapshot")
        let again: Snapshot = try cache.snapshot(setting: setting, tier: 0)
        note(setting, row: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.chamberBuilds == level.chambers.count && cache.sourceBuilds == packets,
                "a repeat builds no level part, chamber or source")
        #expect(cache.lightBuilds == snapshots * packets, "the light parts are built per snapshot")
        var previous: Snapshot = first
        for change in 0..<3 {
            let move: PrismMove = entry.moves[change]
            guard let next = puzzle.apply(move, to: setting) else {
                Issue.record("\(level.id) move \(change) refused")
                return
            }
            setting = next
            note(setting, row: 0)
            let cached: Snapshot = try cache.snapshot(setting: setting, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.chamberBuilds == chamberKeys.count, "change \(change): only new (chamber, dial) pairs")
            #expect(cache.sourceBuilds == sourceKeys.count, "change \(change): only new (packet, harmonic) pairs")
            #expect(cache.lightBuilds == snapshots * packets, "change \(change): P light parts per snapshot")
            for index in 0..<min(previous.parts.count, cached.parts.count) {
                let before: PrismScenePart = previous.parts[index]
                let after: PrismScenePart = cached.parts[index]
                if before.kind == .frame || before.kind == .rings || before.kind == .cages {
                    #expect(before.mesh == after.mesh, "change \(change): \(before.kind.rawValue) keeps its mesh")
                }
            }
            previous = cached
        }
        // Back to the start setting: every chamber and source part is cached already.
        let chambers: Int = cache.chamberBuilds
        let sources: Int = cache.sourceBuilds
        let back: Snapshot = try cache.snapshot(setting: level.startSetting, tier: 0)
        note(level.startSetting, row: 0)
        #expect(back == first, "back at the start setting")
        #expect(cache.chamberBuilds == chambers && cache.sourceBuilds == sources && cache.levelBuilds == 1,
                "settings seen before are reused")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            note(entry.target, row: tier)
            let cached: Snapshot = try cache.snapshot(setting: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
            #expect(cache.chamberBuilds == chamberKeys.count, "tier \(tier): chamber parts per row")
            #expect(cache.sourceBuilds == sourceKeys.count, "tier \(tier): source parts per row")
            #expect(cache.lightBuilds == snapshots * packets, "tier \(tier): P light parts per snapshot")
        }
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) chamberBuilds \(cache.chamberBuilds) "
              + "sourceBuilds \(cache.sourceBuilds) lightBuilds \(cache.lightBuilds)")
    }

    @Test func refusals() throws {
        let level: Level = try Self.kindsLevel()
        // Chambers: 0 fixed at phase 1, 1 and 2 adjustable; packets: 0 over [2], 1 over [1, 3].
        let phases: [Int] = [1, 2, 0]
        let harmonics: [Int] = [2, 1]
        struct Case {
            let label: String
            let phases: [Int]
            let harmonics: [Int]
            let tier: Int
            let expected: PhasePrismSceneError
        }
        let phaseCount: PhasePrismSceneError = .setting(reason: "phase count")
        let harmonicCount: PhasePrismSceneError = .setting(reason: "harmonic count")
        let cases: [Case] = [
            Case(label: "tier -1", phases: phases, harmonics: harmonics, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", phases: phases, harmonics: harmonics, tier: 4, expected: .tier(4)),
            Case(label: "tier before the setting", phases: [1], harmonics: harmonics, tier: 4, expected: .tier(4)),
            Case(label: "too few phases", phases: [1, 2], harmonics: harmonics, tier: 0, expected: phaseCount),
            Case(label: "too many phases", phases: [1, 2, 0, 0], harmonics: harmonics, tier: 0, expected: phaseCount),
            Case(label: "too few harmonics", phases: phases, harmonics: [2], tier: 0, expected: harmonicCount),
            Case(label: "too many harmonics", phases: phases, harmonics: [2, 1, 1], tier: 0, expected: harmonicCount),
            Case(label: "phase count before harmonic count", phases: [1], harmonics: [2], tier: 0,
                 expected: phaseCount),
            Case(label: "counts before values", phases: [2, 4], harmonics: [2, 2], tier: 0, expected: phaseCount),
            Case(label: "moved fixed chamber", phases: [2, 2, 0], harmonics: harmonics, tier: 0,
                 expected: .setting(reason: "fixed chamber 0")),
            Case(label: "dial 4", phases: [1, 4, 0], harmonics: harmonics, tier: 0,
                 expected: .setting(reason: "dial 1")),
            Case(label: "dial -1", phases: [1, 2, -1], harmonics: harmonics, tier: 0,
                 expected: .setting(reason: "dial 2")),
            Case(label: "harmonic outside the allowed list", phases: phases, harmonics: [2, 2], tier: 0,
                 expected: .setting(reason: "harmonic 1")),
            Case(label: "locked harmonic moved", phases: phases, harmonics: [1, 1], tier: 0,
                 expected: .setting(reason: "harmonic 0")),
            Case(label: "chamber before harmonic", phases: [1, 4, 0], harmonics: [2, 2], tier: 0,
                 expected: .setting(reason: "dial 1")),
            Case(label: "fixed chamber before a later dial", phases: [3, 2, 7], harmonics: harmonics, tier: 0,
                 expected: .setting(reason: "fixed chamber 0")),
        ]
        for check in cases {
            let candidate: PrismSetting = PrismSetting(phases: check.phases, harmonics: check.harmonics)
            let refusal: SceneError? = Self.compileRefusal(level, setting: candidate, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, setting: candidate, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
        }
        #expect(cases.count >= 5)
        let turnedBoard: PrismSetting = PrismSetting(phases: [1, 3, 3], harmonics: [2, 3])
        let turned: SceneError? = Self.compileRefusal(level, setting: turnedBoard, tier: 0)
        #expect(turned == nil, "a board with every adjustable dial turned compiles: \(String(describing: turned))")
        let start: SceneError? = Self.compileRefusal(level, setting: level.startSetting, tier: 3)
        #expect(start == nil, "the start setting compiles: \(String(describing: start))")
        let mesh: SceneError = .mesh(part: "chamber 0", reason: "open")
        #expect(mesh.reasonCode == Self.reasonCode)
        let budget: SceneError = .budget(tier: 3, vertices: 60_000)
        #expect(budget.reasonCode == Self.reasonCode)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        // The largest scene: the most tier-0 vertices at a target setting in the sweep (the first on a tie).
        var largest: Int = 0
        var most: Int = -1
        for record in Self.sweep where record.failure == nil && record.which == 1 && record.tier == 0 {
            if record.vertexCount > most {
                most = record.vertexCount
                largest = record.entryIndex
            }
        }
        let entry: Entry = curriculum.entries[largest]
        _ = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try SceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", Self.milliseconds(elapsed))) "
              + "vertices \(snapshot.vertexCount) lanes \(entry.level.lanes) layers \(entry.level.layers) "
              + "chambers \(entry.level.chambers.count) packets \(entry.level.packets.count)")
        #expect(snapshot.parts.count == Self.expectedKeys(entry.level).count)
    }
}
