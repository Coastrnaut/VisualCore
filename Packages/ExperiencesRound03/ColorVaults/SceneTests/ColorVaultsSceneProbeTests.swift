// ColorVaultsSceneProbeTests — feature R03-G16-04 T-R03G1604-008 (phase 1) and T-R03G1604-021 (phase 2, lead)
// (FR-R03G1604-010; contracts/scene.md §5; research D3, D4, D6; checklist CHK002, CHK003, CHK017, CHK018, CHK024,
// CHK032). A non-failing probe: it asserts nothing and only prints PROBE lines; a thrown error is printed as
// `PROBE error <text>`.
//
// Phase 2 (through the compiler): the pieces and the rules maximum are built by `ColorVaultsSceneCompiler` on its own
// `layout`, from `VaultSceneFixtures.rulesMaximum()` and two one-target piece levels; the scene lines read the shared
// `ColorVaultsSceneTests.sweep` (800 scenes compiled once per process, never a second sweep) and compile only the
// three fixtures of `VaultSceneFixtures`. Lines, in order:
//   PROBE piece row <r> tile <v> <t> gate-turn <v> <t> gate-pinned <v> <t> floor <v> <t> tube <v> <t> bar <v> <t>
//         beacon-circle3 <v> <t> star <v> <t>                                     (r = 0 … 3, as phase 1)
//   PROBE rules-max row <r> vertices <v> parts 15                                 (r = 0 … 3, as phase 1)
//   PROBE scene <id> <start|target> parts <n> <kinds> r0 <v> <t> r1 <v> <t> r2 <v> <t> r3 <v> <t> records <16 hex>
//         judge <text>                                     (the 200 curriculum scenes, then the 3 fixtures' starts)
//   PROBE rows-sum <r> <sum>, PROBE largest <r> <id> <label> <v>, PROBE least <r> <id> <label> <v>
//   PROBE still <id> parts <kind><index>:<v>/<t> …                (the five stills at their targets, row 0)
//   PROBE counterexample 1 <n> targets <m>, … 2 <n> targets <m>, … 3 <n> levels <m>   (from the compiled records)
//   PROBE gate-builds <id> <n> per level and PROBE gate-builds-total <n>   (`VaultSceneCache`, row 3, witness replay)
//   PROBE records-digest-200 <hex>, PROBE counts-digest-200 <hex>                         (research D3)
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import ColorVaultsScene

/// The probe of the Color Vaults scene compiler (non-failing; see the file header).
@Suite("ColorVaultsSceneProbeTests")
struct ColorVaultsSceneProbeTests {
    typealias Compiler = ColorVaultsSceneCompiler
    typealias Level = ColorVaultsLevel
    typealias Scenes = ColorVaultsSceneTests

    /// "<vertices> <triangles>" of `mesh`. Cost: O(1).
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count) \(mesh.triangleCount)"
    }

    /// A piece level: chamber 0 with one or two children (chamber 1 at (0, −2.0), radius 1.52, the phase-1 room),
    /// source 0, every shift and filter 0, gate 2 (when present) pinned, one target on chamber 1. Throws the level's
    /// `ColorVaultsError`.
    static func pieceLevel(id: String, chambers: Int, target: Int) throws(ColorVaultsError) -> Level {
        var parents: [Int] = [-1]
        var targets: [Int] = [Level.noTarget]
        var pinned: [Int] = []
        for chamber in 1..<chambers {
            parents.append(0)
            targets.append(chamber == 1 ? target : Level.noTarget)
            if chamber >= 2 { pinned.append(chamber) }
        }
        return try Level(id: id, parents: parents, source: 0, shifts: Array(repeating: 0, count: chambers),
                         filterStarts: Array(repeating: 0, count: chambers),
                         filterWidths: Array(repeating: 0, count: chambers), pinned: pinned, targets: targets,
                         budget: 1)
    }

    /// One tile of a gate wheel (tile 0, north) of `room` at `detail`, from the compiler's ring constants. Throws
    /// `MeshError`.
    static func tile(_ room: VaultRoom, detail: VaultSceneDetail) throws(MeshError) -> Mesh {
        let half: Double = Compiler.tileShare * (2 * Double.pi / Double(Compiler.tileCount)) / 2
        let north: Double = Compiler.hueAngle(0)
        let outline: [Vec2] = try MeshOutline.annularSector(inner: Compiler.ringInner * room.radius,
                                                            outer: Compiler.ringOuter * room.radius,
                                                            from: north - half, to: north + half,
                                                            steps: detail.arcSteps)
        let height: Double = Compiler.openHeight * room.radius
        return try Mesh.flatPrism(outline: outline, depth: height,
                                  centre: Vec3(room.x, room.bottom + height / 2, room.z))
    }

    /// Prints the pieces and the rules maximum per detail row through the compiler; never fails.
    @Test func piecesAndRulesMaximum() {
        let pieces: Level
        let star: Level
        let maximum: Level
        do throws(ColorVaultsError) {
            pieces = try Self.pieceLevel(id: "r03-g16-probe-pieces", chambers: 3, target: 2)
            star = try Self.pieceLevel(id: "r03-g16-probe-star", chambers: 2, target: Level.darkTarget)
            maximum = try VaultSceneFixtures.rulesMaximum()
        } catch {
            print("PROBE error piece levels \(error.reasonCode) \(error.detail)")
            return
        }
        let rooms: [VaultRoom] = Compiler.layout(pieces)
        let starRooms: [VaultRoom] = Compiler.layout(star)
        var lit: [Int] = []
        lit.append(1)
        var walls: [[Int]] = []
        walls.append([0, 1])
        var floors: [VaultRoom] = []
        floors.append(rooms[1])
        for (row, detail) in VaultSceneDetail.table.enumerated() {
            do throws(MeshError) {
                let tile: Mesh = try Self.tile(rooms[1], detail: detail)
                let turn: Mesh = try Compiler.gateMesh(pieces, gate: 1, hue: 0, room: rooms[1], detail: detail)
                let pinned: Mesh = try Compiler.gateMesh(pieces, gate: 2, hue: 0, room: rooms[2], detail: detail)
                let floor: Mesh = try Compiler.vaultMesh(floors)
                let tube: Mesh = try Compiler.lightsMesh(pieces, lit: lit, rooms: rooms, detail: detail)
                let bar: Mesh = try Compiler.clashesMesh(walls, rooms: rooms, detail: detail)
                let beacon: Mesh = try Compiler.targetsMesh(pieces, rooms: rooms, detail: detail)
                let dark: Mesh = try Compiler.targetsMesh(star, rooms: starRooms, detail: detail)
                print("PROBE piece row \(row) tile \(Self.counts(tile)) gate-turn \(Self.counts(turn)) gate-pinned "
                      + "\(Self.counts(pinned)) floor \(Self.counts(floor)) tube \(Self.counts(tube)) bar "
                      + "\(Self.counts(bar)) beacon-circle3 \(Self.counts(beacon)) star \(Self.counts(dark))")
            } catch {
                print("PROBE error piece row \(row) \(error.summary)")
            }
        }
        for row in 0..<VaultSceneDetail.table.count {
            do throws(ColorVaultsSceneError) {
                let snapshot: VaultSceneSnapshot = try Compiler.compile(maximum, setting: maximum.startSetting,
                                                                        tier: row)
                if snapshot.detailTier != row {
                    print("PROBE error rules-max row \(row) detail row \(snapshot.detailTier)")
                }
                print("PROBE rules-max row \(row) vertices \(snapshot.vertexCount) parts \(snapshot.parts.count)")
            } catch {
                print("PROBE error rules-max row \(row) \(error)")
            }
        }
    }

    /// The part keys of `row` ("v0,g1,l0,t0,c0"). Cost: O(parts).
    static func kinds(_ row: VaultSweepRow) -> String {
        var keys: [String] = []
        for (position, kind) in row.kinds.enumerated() {
            keys.append(String(kind.rawValue.prefix(1)) + String(row.indices[position]))
        }
        return keys.joined(separator: ",")
    }

    /// The triangles of every part of `row`. Cost: O(parts).
    static func triangles(_ row: VaultSweepRow) -> Int {
        var total: Int = 0
        for t in row.triangles { total += t }
        return total
    }

    /// The `PROBE scene` line of one level and setting from its four rows (tiers 0 … 3). Cost: O(parts).
    static func sceneLine(_ four: [VaultSweepRow]) -> String {
        let first: VaultSweepRow = four[0]
        var line: String = "PROBE scene \(first.id) \(first.label) parts \(first.kinds.count) \(kinds(first))"
        for (tier, row) in four.enumerated() {
            line += " r\(tier) \(row.vertexCount) \(triangles(row))"
        }
        line += " records \(String(first.recordsDigest.prefix(16))) judge \(first.judgement)"
        return line
    }

    /// The chamber records of a vault records text: per chamber (parent, hue, lit). Cost: O(chambers).
    static func chambers(_ text: String) -> [(parent: Int, hue: Int, lit: Bool)] {
        var result: [(parent: Int, hue: Int, lit: Bool)] = []
        for item in text.split(separator: ";") {
            let fields: [Substring] = item.split(separator: ":")
            guard fields.count == 5, let hue = Int(fields[3]) else { return [] }
            result.append((parent: Int(fields[1]) ?? -1, hue: hue, lit: fields[4] == "l"))
        }
        return result
    }

    /// Whether chambers `a` < `b` share a wall (parent and child, or two inner siblings). Cost: O(1).
    static func isWall(_ a: Int, _ b: Int, parents: [Int]) -> Bool {
        parents[b] == a || (a != 0 && parents[a] == parents[b])
    }

    /// The three counterexample counts of research D2 from one compiled row's records: [pointer readings, of them
    /// at a target], [filter-alone readings, at a target], [same-hue pairs without a wall at a target]; nil when the
    /// records do not parse.
    static func counterexamples(_ row: VaultSweepRow) -> (shift: Int, filter: Int, pairs: Int)? {
        var vault: String = ""
        var gates: [Int: [Int]] = [:]
        for (position, kind) in row.kinds.enumerated() {
            if kind == .vault { vault = row.records[position] }
            if kind == .gate {
                var fields: [Int] = []
                for field in row.records[position].split(separator: ",") { fields.append(Int(field) ?? -1) }
                gates[row.indices[position]] = fields
            }
        }
        let rooms: [(parent: Int, hue: Int, lit: Bool)] = chambers(vault)
        guard !rooms.isEmpty else { return nil }
        var parents: [Int] = []
        for room in rooms { parents.append(room.parent) }
        var shift: Int = 0
        var filter: Int = 0
        for k in 1..<rooms.count {
            guard let gate = gates[k], gate.count == 5, rooms[k].parent >= 0 else { return nil }
            let start: HueStep = HueStep(wrapping: gate[1])
            let onHue: Bool = HueStep(wrapping: rooms[k].hue).isOnArc(from: start, width: gate[2])
            let onShift: Bool = HueStep(wrapping: gate[0]).isOnArc(from: start, width: gate[2])
            if rooms[rooms[k].parent].lit && onShift != onHue { shift += 1 }
            if !rooms[rooms[k].parent].lit && !onHue { filter += 1 }
        }
        var pairs: Int = 0
        for a in 0..<rooms.count {
            for b in (a + 1)..<max(rooms.count, a + 1) where rooms[a].lit && rooms[b].lit
                && rooms[a].hue == rooms[b].hue && !isWall(a, b, parents: parents) {
                pairs += 1
            }
        }
        return (shift: shift, filter: filter, pairs: pairs)
    }

    /// Prints every phase-2 line of contract §5 from the shared sweep, the fixtures and the cache; never fails.
    @Test func scenesThroughTheCompiler() {
        let all: [VaultCurriculumEntry]
        do {
            all = try Scenes.entries()
        } catch {
            print("PROBE error catalog \(error)")
            return
        }
        let sweep: [VaultSweepRow] = Scenes.sweep
        if sweep.count != all.count * 8 { print("PROBE error sweep rows \(sweep.count)") }
        var sums: [Int] = [0, 0, 0, 0]
        var largest: [(v: Int, label: String)] = Array(repeating: (v: 0, label: ""), count: 4)
        var least: [(v: Int, label: String)] = Array(repeating: (v: Int.max, label: ""), count: 4)
        var recordLines: String = ""
        var countLines: String = ""
        var cx: [Int] = [0, 0, 0, 0, 0]
        var cxLevels: Set<String> = []
        for index in 0..<all.count {
            for which in 0..<2 {
                guard let four = Scenes.rows(entry: index, which: which) else { continue }
                let first: VaultSweepRow = four[0]
                if let failure = first.failure { print("PROBE error scene \(first.id) \(first.label) \(failure)") }
                print(Self.sceneLine(four))
                var counts: String = "\(first.id) \(first.label) \(Self.kinds(first))"
                for (tier, row) in four.enumerated() {
                    counts += " \(row.vertexCount) \(Self.triangles(row))"
                    sums[tier] += row.vertexCount
                    let label: String = "\(row.id) \(row.label)"
                    if row.vertexCount > largest[tier].v { largest[tier] = (v: row.vertexCount, label: label) }
                    if row.vertexCount < least[tier].v { least[tier] = (v: row.vertexCount, label: label) }
                }
                countLines += counts + "\n"
                recordLines += "\(first.id) \(first.label) \(first.recordsDigest)\n"
                guard let found = Self.counterexamples(first) else {
                    print("PROBE error records \(first.id) \(first.label)")
                    continue
                }
                cx[0] += found.shift
                cx[2] += found.filter
                if which == 1 {
                    cx[1] += found.shift
                    cx[3] += found.filter
                    cx[4] += found.pairs
                    if found.pairs > 0 { cxLevels.insert(first.id) }
                }
            }
        }
        var fixtures: [Level] = []
        do throws(ColorVaultsError) {
            fixtures.append(try VaultSceneFixtures.fxSmall())
            fixtures.append(try VaultSceneFixtures.cxClash())
            fixtures.append(try VaultSceneFixtures.dozen())
        } catch {
            print("PROBE error fixtures \(error.reasonCode) \(error.detail)")
        }
        for level in fixtures {
            var four: [VaultSweepRow] = []
            for tier in 0...3 {
                four.append(Scenes.row(level, setting: level.startSetting, label: "start", entryIndex: -1, tier: tier))
            }
            if let failure = four[0].failure { print("PROBE error scene \(level.id) start \(failure)") }
            print(Self.sceneLine(four))
        }
        for tier in 0...3 {
            print("PROBE rows-sum \(tier) \(sums[tier])")
            print("PROBE largest \(tier) \(largest[tier].label) \(largest[tier].v)")
            print("PROBE least \(tier) \(least[tier].label) \(least[tier].v)")
        }
        for index in Scenes.pinnedIndices where index < all.count {
            guard let four = Scenes.rows(entry: index, which: 1) else { continue }
            let row: VaultSweepRow = four[0]
            var line: String = "PROBE still \(row.id) parts"
            for (position, kind) in row.kinds.enumerated() {
                line += " \(kind.rawValue)\(row.indices[position]):\(row.vertices[position])/\(row.triangles[position])"
            }
            print(line)
        }
        print("PROBE counterexample 1 \(cx[0]) targets \(cx[1])")
        print("PROBE counterexample 2 \(cx[2]) targets \(cx[3])")
        print("PROBE counterexample 3 \(cx[4]) levels \(cxLevels.count)")
        var total: Int = 0
        for entry in all {
            let item: ColorVaultsSceneTests.WitnessCase = Scenes.witnessCase(entry.level, entry.turns,
                                                                             entryIndex: entry.index)
            var cache: VaultSceneCache = VaultSceneCache(level: entry.level)
            for setting in item.settings {
                do throws(ColorVaultsSceneError) {
                    _ = try cache.snapshot(setting: setting, tier: 3)
                } catch {
                    print("PROBE error gate-builds \(entry.level.id) \(setting.line) \(error)")
                }
            }
            print("PROBE gate-builds \(entry.level.id) \(cache.gateBuilds)")
            total += cache.gateBuilds
        }
        print("PROBE gate-builds-total \(total)")
        print("PROBE records-digest-200 \(StableHash.sha256Hex(Array(recordLines.utf8)))")
        print("PROBE counts-digest-200 \(StableHash.sha256Hex(Array(countLines.utf8)))")
    }
}
