// AuroraGeodeStepTests — feature R03-G23-05 T-R03G2305-006, 017, 023, 028 (agent B) (FR-R03G2305-004 … 008;
// SC-R03G2305-003 … 005, 007; spec C5, C10, O5, §Step shares, counterexample 2; contract
// specs/r03-g23-05-glsl-lighting-and-post-processing-v/contracts/look.md). The part codes, the curtain order, the
// states and the reversible step.
//
// Expected values come from the rules and the layout written again for R03-G23-04 (`AuroraGeodeSceneTruth`,
// `AuroraGeodeSceneModel`) and from the counts of the independent model g2305, never from the code under test. The
// vertex motion is `AuroraGeodeShading.moved`. Every sweep runs one job per level and stores its result by index, so
// the order of the threads changes nothing. No random draw, no clock.
import AuroraGeodeCore
import Dispatch
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
@testable import AuroraGeodeScene

/// The stored witness walks compiled once, and the independent readings of codes, lanes and steps.
enum AuroraGeodeStepStudy {
    typealias Scene = AuroraGeodeSceneSnapshot
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting
    typealias States = AuroraGeodeStateUniforms
    typealias Truth = AuroraGeodeSceneTruth
    typealias Model = AuroraGeodeSceneModel

    /// One level's start and the setting after each stored edit, compiled on row 3, with the rules' reading of each.
    struct Walk: Sendable {
        let id: String
        let level: Level
        let target: Setting
        let scenes: [Scene]
        let truths: [Truth]
    }

    /// `body` for 0 ..< `count` on all cores, results in index order.
    static func each<Value: Sendable>(_ count: Int, _ body: @Sendable (Int) -> Value) -> [Value] {
        let box: AuroraGeodeIndexBox<Value> = AuroraGeodeIndexBox(count: count)
        DispatchQueue.concurrentPerform(iterations: count) { (index: Int) in box.set(index, body(index)) }
        return box.all()
    }

    /// The 100 walks: 411 settings, 311 edits. A scene that does not compile is missing and fails every count.
    static let walks: [Walk] = buildWalks()

    static func buildWalks() -> [Walk] {
        let entries: [AuroraGeodeCurriculumEntry] = AuroraGeodeSceneFixtures.entries
        let settings: [[Setting]] = AuroraGeodeSceneFixtures.witnesses
        return each(entries.count) { (index: Int) -> Walk in
            let level: Level = entries[index].level
            let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
            var scenes: [Scene] = []
            var truths: [Truth] = []
            for setting in settings[index] {
                guard let scene = try? cache.snapshot(setting: setting, tier: 3) else { continue }
                scenes.append(scene)
                truths.append(Truth(level, setting))
            }
            return Walk(id: level.id, level: level, target: entries[index].target, scenes: scenes, truths: truths)
        }
    }

    /// The states of a step at `frame` of `length`, or at rest on `newer` when that is no step.
    static func states(_ level: Level, _ older: Scene, _ newer: Scene, _ frame: Int, _ length: Int,
                       undo: Bool = false, shows: Bool = true) -> States {
        States(older: older, newer: newer, level: level,
               step: AuroraGeodeStep(frame: frame, length: length, undo: undo), showsVerdict: shows)
    }

    /// The states of `scene` at rest.
    static func rest(_ level: Level, _ scene: Scene, shows: Bool = true) -> States {
        States(older: scene, newer: scene, level: level, step: nil, showsVerdict: shows)
    }

    /// The base-8 digit of vertex code `code`, read as the contract packs it; 0 for a code without a lane.
    static func digit(_ states: States, _ code: Int) -> Int {
        let slot: Int = 4 * (code / 3) + 2
        guard code >= 0, slot < states.lanes.count else { return 0 }
        return (Int(states.lanes[slot]) >> (3 * (code % 3))) & 7
    }

    /// The weight of a digit: 0 without a curtain, 1 for both snapshots, r or g for one.
    static func weight(_ states: States, _ digit: Int) -> Double {
        if digit == 0 { return 0 }
        let weightClass: Int = (digit - 1) % 3
        return weightClass == 0 ? 1 : Double(states.shares[weightClass - 1])
    }

    /// The lane codes 3k + b of eight masks.
    static func codes(_ masks: [Int]) -> Set<Int> {
        var codes: Set<Int> = []
        for facet in 0..<8 { for band in Model.bands(masks[facet]) { codes.insert(3 * facet + band) } }
        return codes
    }

    /// Whether `value` is the 32-bit form of `expected`, within 1e-6.
    static func near(_ value: Float, _ expected: Double) -> Bool { abs(Double(value) - expected) <= 1e-6 }

    /// The moved place of a mesh vertex.
    static func moved(_ p: Vec3, _ kind: AuroraGeodeDrawKind, _ index: Int, _ code: Int, _ states: States) -> Vec3 {
        let q: SIMD3<Double> = AuroraGeodeShading.moved(position: SIMD3<Double>(p.x, p.y, p.z), kind: kind,
                                                        index: index, code: code, states: states)
        return Vec3(q.x, q.y, q.z)
    }

    /// The code a vertex carries.
    static func code(_ mesh: Mesh, _ vertex: Int) -> Int {
        VertexCode.code(uvx: mesh.uvs[vertex].x, scale: AuroraGeodePartCodes.scale)
    }

    /// The part of `kind` at `index`.
    static func part(_ scene: Scene, _ kind: AuroraGeodeScenePartKind, _ index: Int = 0) -> AuroraGeodeScenePart? {
        scene.parts.first { $0.kind == kind && $0.index == index }
    }

    /// The code of a model shape by spec C10.
    static func code(of piece: AuroraGeodePiece) -> Int {
        switch piece.role {
        case .pane: return piece.owner
        case .badge, .curtain, .crown: return 3 * piece.owner + piece.lane
        case .pip: return 1 + piece.lane
        case .rod: return piece.lane
        case .rodMark: return 4 + piece.lane
        case .bead: return 8 + piece.lane
        default: return 0
        }
    }

    /// The coded vertices of `mesh`, how many of them are not the vertex of the model shape their code names, and the
    /// largest code.
    static func compare(_ mesh: Mesh, _ pieces: [AuroraGeodePiece]) -> (vertices: Int, wrong: Int, largest: Int) {
        var expected: [[Vec3]] = Array(repeating: [], count: AuroraGeodePartCodes.scale)
        for piece in pieces { expected[code(of: piece)] += (try? piece.mesh().positions) ?? [] }
        var used: [Int] = Array(repeating: 0, count: expected.count)
        var wrong: Int = 0
        var largest: Int = 0
        for vertex in mesh.positions.indices {
            let code: Int = code(mesh, vertex)
            let place: Int = used[code]
            used[code] += 1
            largest = max(largest, code)
            if place >= expected[code].count || !Model.near(mesh.positions[vertex], expected[code][place]) {
                wrong += 1
            }
        }
        for code in expected.indices { wrong += max(0, expected[code].count - used[code]) }
        return (mesh.positions.count, wrong, largest)
    }

    /// `compare` over every coded part of `scene`, marks and curtains of its aurora included.
    static func decode(_ level: Level, _ setting: Setting,
                       _ scene: Scene) -> (vertices: Int, wrong: Int, largest: Int) {
        let truth: Truth = Truth(level, setting)
        var total: (vertices: Int, wrong: Int, largest: Int) = (0, 0, 0)
        func add(_ mesh: Mesh, _ pieces: [AuroraGeodePiece]) {
            let found: (vertices: Int, wrong: Int, largest: Int) = compare(mesh, pieces)
            total = (total.vertices + found.vertices, total.wrong + found.wrong, max(total.largest, found.largest))
        }
        func pieces(_ kind: AuroraGeodeScenePartKind, _ index: Int) -> [AuroraGeodePiece] {
            Model.pieces(level, setting, truth, kind, index, row: scene.detailTier)
        }
        do {
            var glass: [AuroraGeodePiece] = []
            for part in scene.parts {
                switch part.kind {
                case .panes, .target, .source, .fan:
                    let mesh: Mesh = try AuroraGeodePartCodes.coded(part, detailTier: scene.detailTier)
                    add(mesh, pieces(part.kind, part.index))
                    if VertexCode.uncoded(mesh) != VertexCode.uncoded(part.mesh) { total.wrong += 1 }
                case .aurora:
                    glass += pieces(.aurora, part.index)
                default:
                    if try AuroraGeodePartCodes.coded(part, detailTier: scene.detailTier) != part.mesh {
                        total.wrong += 1
                    }
                }
            }
            let union: (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane]) =
                try AuroraGeodePartCodes.aurora(older: scene, newer: scene)
            add(union.marks, glass.filter { $0.role == .crown })
            add(union.curtains, glass.filter { $0.role == .curtain })
            if union.lanes.map({ $0.code }) != codes(truth.masks).sorted() { total.wrong += 1 }
        } catch {
            total.wrong += 1
        }
        return total
    }

    /// An upright curtain box: its middle, the unit vectors along and outward.
    struct Box: Sendable {
        let x: Double, z: Double, ax: Double, az: Double, ox: Double, oz: Double

        init(_ level: Level, _ lane: AuroraGeodeLane) {
            let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Model.frame(level, lane.facet)
            let centre: Vec3 = Model.spot(level, lane.facet, out: Model.curtainOut, band: lane.band, y: 0)
            (x, z) = (centre.x, centre.z)
            (ax, az) = (frame.along.x, frame.along.z)
            (ox, oz) = (frame.outward.x, frame.outward.z)
        }

        /// Whether the open segment from `e` to `p` meets the box (half 0.11 × 0.025, y 0.12 … 1.02).
        func blocks(_ e: Vec3, _ p: Vec3) -> Bool {
            let dx: Double = p.x - e.x, dz: Double = p.z - e.z
            let ex: Double = e.x - x, ez: Double = e.z - z
            var low: Double = 0
            var high: Double = 1
            func clip(_ from: Double, _ rate: Double, _ least: Double, _ most: Double) -> Bool {
                if abs(rate) < 1e-15 { return from >= least && from <= most }
                let a: Double = (least - from) / rate
                let b: Double = (most - from) / rate
                low = max(low, min(a, b))
                high = min(high, max(a, b))
                return low < high
            }
            guard clip(ex * ox + ez * oz, dx * ox + dz * oz, -0.025, 0.025) else { return false }
            guard clip(ex * ax + ez * az, dx * ax + dz * az, -0.11, 0.11) else { return false }
            guard clip(e.y, p.y - e.y, 0.12, 1.02) else { return false }
            return low < 1 - 1e-9
        }
    }

    /// Every sampled overlap of two curtains of `level` with all lanes occupied, 12 yaws and 4 pitches, and those whose
    /// nearer curtain is not drawn later.
    static func overlaps(_ level: Level) -> (seen: Int, wrong: Int, lanes: Int) {
        var lanes: [AuroraGeodeLane] = []
        for facet in Truth.planes(level) {
            for band in 0..<3 { lanes.append(AuroraGeodeLane(facet: facet.index, band: band)) }
        }
        let boxes: [Box] = lanes.map { Box(level, $0) }
        let middle: Double = 0.532
        let bed: Double = Model.bedRadius(level)
        let reach: Double = 2.2 * (bed * bed + middle * middle).squareRoot()
        var seen: Int = 0
        var wrong: Int = 0
        for pitch in [0.35, 0.70, 1.00, 1.20] {
            for turn in 0..<12 {
                let yaw: Double = Double(turn) * Double.pi / 6
                let eye: Vec3 = Vec3(reach * cos(pitch) * sin(yaw), middle + reach * sin(pitch),
                                     reach * cos(pitch) * cos(yaw))
                let drawn: [AuroraGeodeLane] = AuroraGeodePartCodes.order(lanes, level: level, eye: eye)
                guard drawn.count == lanes.count, Set(drawn) == Set(lanes) else { return (seen, -1, lanes.count) }
                var place: [Int] = Array(repeating: 0, count: 24)
                for (index, lane) in drawn.enumerated() { place[lane.code] = index }
                for (a, box) in boxes.enumerated() {
                    for u in [-0.1, 0, 0.1] {
                        for w in [-0.4, 0, 0.4] {
                            let point: Vec3 = Vec3(box.x + box.ax * u, 0.57 + w, box.z + box.az * u)
                            for b in boxes.indices where b != a && boxes[b].blocks(eye, point) {
                                seen += 1
                                if place[lanes[b].code] < place[lanes[a].code] { wrong += 1 }
                            }
                        }
                    }
                }
            }
        }
        return (seen, wrong, lanes.count)
    }
}

/// The codes, the curtain order, the states and the step of the look (R03-G23-05).
@Suite struct AuroraGeodeStepTests {
    typealias Study = AuroraGeodeStepStudy
    typealias Codes = AuroraGeodePartCodes
    typealias Model = AuroraGeodeSceneModel
    typealias Truth = AuroraGeodeSceneTruth
    typealias States = AuroraGeodeStateUniforms
    typealias Step = AuroraGeodeStep

    // MARK: Codes

    /// Every coded vertex of the 200 scenes and of r03-g23-wide on row 0, and of the still levels on rows 1 … 3, is the
    /// vertex of the shape its code names. The rules bound follows from the runs.
    @Test func codesDecode() throws {
        let entries: [AuroraGeodeCurriculumEntry] = AuroraGeodeSceneFixtures.entries
        #expect(entries.count == 100)
        let wide: AuroraGeodeLevel = try AuroraGeodeSceneFixtures.wide()
        let rows: [[Int]] = Study.each(entries.count + 1) { (index: Int) -> [Int] in
            let level: AuroraGeodeLevel = index < entries.count ? entries[index].level : wide
            var settings: [AuroraGeodeSetting] = [level.startSetting]
            if index < entries.count { settings.append(entries[index].target) }
            let last: Int = AuroraGeodeSceneFixtures.pinnedIndices.contains(index) ? 3 : 0
            let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
            var sum: [Int] = [0, 0, 0]
            for setting in settings {
                for tier in 0...last {
                    guard let scene = try? cache.snapshot(setting: setting, tier: tier), scene.detailTier == tier else {
                        sum[1] += 1
                        continue
                    }
                    let found: (vertices: Int, wrong: Int, largest: Int) = Study.decode(level, setting, scene)
                    sum = [sum[0] + found.vertices, sum[1] + found.wrong, max(sum[2], found.largest)]
                }
            }
            return sum
        }
        var total: [Int] = [0, 0, 0]
        for row in rows { total = [total[0] + row[0], total[1] + row[1], max(total[2], row[2])] }
        print("PROBE codes \(total[0]) \(total[1])")
        #expect(total[0] == 1_535_019, "the model's runs of the same scenes")
        #expect(total[1] == 0)
        #expect(total[2] == 23)
        #expect(Codes.scale == 64)

        var bound: [Int] = [0, 0, 0]
        for part in try AuroraGeodeSceneCompiler.rulesBoundParts(row: 0) {
            let runs: [VertexCodeRun]? = Codes.runs(part, detailTier: 0)
            var count: Int = 0
            for run in runs ?? [] { count += run.count }
            if runs != nil { #expect(count == part.mesh.positions.count, "\(part.kind.rawValue) \(part.index)") }
            bound[0] += part.mesh.positions.count
            if part.kind == .aurora { bound[1] += count }
            if part.kind == .fan { bound[2] += count }
        }
        #expect(bound == [18_981, 10_032, 1_428])
        #expect(bound[0] + bound[1] + bound[2] == 30_441)
    }

    /// The part `part` is refused by, or nil when it is coded.
    static func refusal(_ part: AuroraGeodeScenePart, row: Int) -> String? {
        do {
            _ = try AuroraGeodePartCodes.coded(part, detailTier: row)
            return nil
        } catch {
            if case .codes(let name) = error { return name }
            return "another error"
        }
    }

    /// A code without a curtain reads the state "none", and a part whose runs miss its vertex count is refused by name.
    @Test func codesPastTheirRunsAreNone() throws {
        var lanes: Int = 0
        for walk in Study.walks {
            for (scene, truth) in zip(walk.scenes, walk.truths) {
                let states: States = Study.rest(walk.level, scene)
                let lit: Set<Int> = Study.codes(truth.masks)
                lanes += lit.count
                #expect(states.lanes.count == 32)
                for code in 0..<64 where !lit.contains(code) {
                    #expect(Study.digit(states, code) == 0, "\(walk.id) code \(code)")
                }
            }
        }
        #expect(lanes > 0)

        let walk: AuroraGeodeStepStudy.Walk = try #require(Study.walks.first { $0.id == "ag-021" })
        let scene: AuroraGeodeSceneSnapshot = try #require(walk.scenes.first)
        let states: States = Study.rest(walk.level, scene)
        let point: Vec3 = Vec3(1.5, 0.5, -2)
        for code in 24..<64 { #expect(Study.moved(point, .curtains, 0, code, states) == point) }

        let ground: Mesh = try #require(Study.part(scene, .ground)).mesh
        var refused: Int = 0
        for part in scene.parts {
            let name: String = "\(part.kind.rawValue) \(part.index)"
            let foreign: AuroraGeodeScenePart = AuroraGeodeScenePart(kind: part.kind, index: part.index, mesh: ground,
                                                                     records: part.records, role: part.role)
            let garbled: AuroraGeodeScenePart = AuroraGeodeScenePart(kind: part.kind, index: part.index,
                                                                     mesh: part.mesh, records: "?", role: part.role)
            switch part.kind {
            case .ground, .crystal, .lattice, .verdict:
                #expect(Codes.runs(part, detailTier: 3) == nil, "\(name)")
                #expect(Self.refusal(foreign, row: 3) == nil, "\(name)")
            default:
                refused += 1
                #expect(Self.refusal(part, row: 3) == nil, "\(name)")
                #expect(Self.refusal(foreign, row: 3) == name, "\(name)")
                if part.kind != .target { #expect(Self.refusal(part, row: 0) == name, "\(name) on another row") }
                if part.kind != .source { #expect(Self.refusal(garbled, row: 3) == name, "\(name) garbled") }
            }
        }
        #expect(refused >= 6)
    }

    // MARK: States

    /// How many of the values `states` holds at rest differ from the rules and the layout.
    static func restMismatches(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, _ truth: Truth,
                               _ states: States) -> [String] {
        var wrong: [String] = []
        func check(_ ok: Bool, _ name: String) { if !ok { wrong.append("\(level.id) \(setting.line) \(name)") } }
        check(states.shares == [1, 1], "shares")
        check(states.lanes.count == 32 && states.facets.count == 8 && states.paths.count == 36, "sizes")
        for facet in 0..<8 {
            for band in 0..<3 {
                let lit: Bool = (truth.masks[facet] >> band) & 1 == 1
                let wanted: Bool = (level.targets[facet] >> band) & 1 == 1
                check(Study.digit(states, 3 * facet + band) == (lit ? (wanted ? 4 : 1) : 0), "lane \(facet).\(band)")
            }
            check(states.lanes[4 * facet + 3] == 0, "lane pad \(facet)")
            guard truth.facets.contains(facet) else {
                check(states.facets[facet] == 1_000, "absent facet \(facet)")
                continue
            }
            let row: Vec3 = Model.spot(level, facet, out: 0.36, band: 1, y: 0)
            check(Study.near(states.lanes[4 * facet], row.x) && Study.near(states.lanes[4 * facet + 1], row.z),
                  "row \(facet)")
            let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Model.frame(level, facet)
            check(Study.near(states.facets[facet], frame.middle.dot(frame.outward)), "distance \(facet)")
        }
        let count: Int = setting.sources.count
        check(states.poses.count == count, "poses")
        check(states.rods.count == 4 * count && states.homes.count == 4 * count, "rods, homes")
        guard wrong.isEmpty else { return wrong }
        for (i, source) in setting.sources.enumerated() {
            let place: Vec3 = Model.world(level, Double(source.x), Double(source.y), 0)
            let pose: AuroraGeodeLightPose = states.poses[i]
            check(pose == AuroraGeodeLightPose(x: place.x, z: place.z, cosine: 1, sine: 0, growth: 1, newer: true),
                  "pose \(i)")
            for half in 0..<2 {
                check(Study.near(states.homes[4 * i + 2 * half], place.x)
                    && Study.near(states.homes[4 * i + 2 * half + 1], place.z), "home \(i)")
            }
            check(Study.near(states.paths[2 * i], place.x) && Study.near(states.paths[2 * i + 1], place.z), "path \(i)")
            check(states.paths[32 + i] == 1 && states.rods[4 * i + 3] == Float(source.aim), "weight, aim \(i)")
            for band in 0..<3 {
                let end: (point: Vec3, length: Double) = Model.exit(level, source, truth.bands[i][band])
                let slot: Int = 8 + 2 * (3 * i + band)
                check(Study.near(states.paths[slot], end.point.x) && Study.near(states.paths[slot + 1], end.point.z),
                      "exit \(i).\(band)")
                check(Study.near(states.rods[4 * i + band], end.length), "rod \(i).\(band)")
            }
        }
        for i in count..<4 {
            check(states.paths[32 + i] == 0, "no weight \(i)")
            check(states.paths[2 * i] == 0 && states.paths[2 * i + 1] == 0, "no light \(i)")
        }
        check(states.verdict == expectedVerdict(level, truth.verdict, share: 1), "verdict")
        return wrong
    }

    /// The verdict state the rules' verdict asks for at `share`.
    static func expectedVerdict(_ level: AuroraGeodeLevel, _ verdict: Truth.Verdict,
                                share: Double) -> AuroraGeodeVerdictState {
        guard share > 0 else { return AuroraGeodeVerdictState(kind: .none, lane: nil, share: 0, x: 0, z: 0) }
        switch verdict {
        case .solved:
            return AuroraGeodeVerdictState(kind: .ring, lane: nil, share: share, x: 0, z: 0)
        case .dark(let facet, let band):
            let place: Vec3 = Model.spot(level, facet, out: 0.70, band: band, y: 0)
            return AuroraGeodeVerdictState(kind: .frame, lane: AuroraGeodeLane(facet: facet, band: band), share: share,
                                           x: place.x, z: place.z)
        case .stray(let facet, let band):
            let place: Vec3 = Model.spot(level, facet, out: 0.36, band: band, y: 0)
            return AuroraGeodeVerdictState(kind: .plate, lane: AuroraGeodeLane(facet: facet, band: band), share: share,
                                           x: place.x, z: place.z)
        }
    }

    /// Curtains, matched, stray and dark bands, places and verdict of the 200 scenes and of the ten fixed starts equal
    /// the rules'; a certified-impossible level shows its physical verdict.
    @Test func statesEqualTheRules() throws {
        var tallies: [[Int]] = [[0, 0, 0], [0, 0, 0]]
        var most: Int = 0
        #expect(Study.walks.count == 100)
        for walk in Study.walks {
            #expect(walk.scenes.last?.setting == walk.target, "\(walk.id) ends at its target")
            for which in 0..<2 {
                let index: Int = which == 0 ? 0 : walk.scenes.count - 1
                let scene: AuroraGeodeSceneSnapshot = walk.scenes[index]
                let states: States = Study.rest(walk.level, scene)
                #expect(Self.restMismatches(walk.level, scene.setting, walk.truths[index], states).isEmpty)
                var curtains: Int = 0
                for code in 0..<24 {
                    let wanted: Bool = (walk.level.targets[code / 3] >> (code % 3)) & 1 == 1
                    switch Study.digit(states, code) {
                    case 4: tallies[which][0] += 1
                    case 0: if wanted { tallies[which][1] += 1 }
                    default: tallies[which][2] += 1
                    }
                    if Study.digit(states, code) > 0 { curtains += 1 }
                }
                #expect(curtains >= 1)
                most = max(most, curtains)
            }
        }
        #expect(tallies[0] == [473, 343, 224], "starts: matched, dark, stray")
        #expect(tallies[1] == [816, 0, 0], "targets: matched, dark, stray")
        #expect(most <= 15)

        var impossible: Int = 0
        for level in try AuroraGeodeSceneFixtures.all() {
            let setting: AuroraGeodeSetting = level.startSetting
            let scene: AuroraGeodeSceneSnapshot = try AuroraGeodeSceneCompiler.compile(level, setting: setting, tier: 3)
            let states: States = Study.rest(level, scene)
            #expect(Self.restMismatches(level, setting, Truth(level, setting), states).isEmpty)
            if level.certifiedImpossible {
                impossible += 1
                #expect(scene.judgement == "impossible")
                #expect(states.verdict.kind == .frame || states.verdict.kind == .plate)
            }
        }
        #expect(impossible == 3)
    }

    /// The codes of a part on row 3.
    static func codeSet(_ part: AuroraGeodeScenePart) -> [Int] {
        (AuroraGeodePartCodes.runs(part, detailTier: 3) ?? []).map { $0.code }
    }

    /// A bead stands exactly where a band has two facets, light i has i + 1 dots, locked or free, and in a step the
    /// beads and traces of a changed light follow it: r before the middle, then g.
    @Test func beadsAndDotsFollowRecords() {
        var beads: Int = 0
        var dots: Int = 0
        var locked: Int = 0
        for walk in Study.walks {
            for index in [0, walk.scenes.count - 1] {
                let scene: AuroraGeodeSceneSnapshot = walk.scenes[index]
                for i in scene.sources.indices {
                    guard let mark = Study.part(scene, .source, i), let fan = Study.part(scene, .fan, i) else {
                        Issue.record("\(walk.id): light \(i) has no parts")
                        continue
                    }
                    #expect(Self.codeSet(mark) == Array(0...(i + 1)), "\(walk.id) light \(i)")
                    var expected: [Int] = [0, 1, 2, 4, 5, 6]
                    for band in 0..<3 where walk.truths[index].bands[i][band].facets.count == 2 {
                        expected.append(8 + band)
                        beads += 1
                    }
                    #expect(Self.codeSet(fan) == expected, "\(walk.id) fan \(i)")
                    dots += i + 1
                    if walk.level.locked.contains(i) { locked += 1 }
                }
            }
        }
        let counted: [Int] = [beads, dots, locked]
        #expect(counted == [370, 760, 184])

        var older: Int = 0
        var again: Int = 0
        for walk in Study.walks {
            for edit in 1..<walk.scenes.count {
                let a: AuroraGeodeSceneSnapshot = walk.scenes[edit - 1]
                let b: AuroraGeodeSceneSnapshot = walk.scenes[edit]
                for i in a.sources.indices where a.sources[i] != b.sources[i] {
                    let from: AuroraGeodeSource = a.setting.sources[i]
                    let to: AuroraGeodeSource = b.setting.sources[i]
                    for band in 0..<3 where walk.truths[edit - 1].bands[i][band].facets.count == 2 {
                        older += 1
                        let next: Truth.Band = walk.truths[edit].bands[i][band]
                        let start: Vec3 = Model.exit(walk.level, from, walk.truths[edit - 1].bands[i][band]).point
                        if next.facets.count == 2, Model.near(start, Model.exit(walk.level, to, next).point) {
                            again += 1
                        }
                    }
                }
                for frame in stride(from: 0, through: 24, by: 3) {
                    guard let step = Step(frame: frame, length: 24, undo: false) else { continue }
                    let p: Double = step.blend.progress
                    let share: Double = p < 0.5 ? max(0, 1 - p / 0.25) : max(0, (p - 0.75) / 0.25)
                    let states: States = Study.states(walk.level, a, b, frame, 24)
                    for i in a.sources.indices {
                        let changed: Bool = a.sources[i] != b.sources[i]
                        let growth: Double = states.poses[i].growth
                        #expect(changed ? abs(growth - share) <= 1e-12 : growth == 1, "\(walk.id) edit \(edit)")
                        #expect(states.paths[32 + i] == Float(growth))
                        #expect(states.poses[i].newer == (!changed || p >= 0.5))
                    }
                }
            }
        }
        let corners: [Int] = [older, again]
        #expect(corners == [257, 58], "corner beads of changed lights, and those with one there again")
    }

    /// Ring, frame or plate follow the verdict records: the older one with r before the middle, the newer one with g
    /// from there on, an equal one with share 1; nothing at share 0 or without `showsVerdict`, so no mark is named
    /// without its plate.
    @Test func verdictFollowsTheRecord() {
        var equal: Int = 0
        var edits: Int = 0
        var kinds: Set<Int> = []
        for walk in Study.walks {
            for edit in 1..<walk.scenes.count {
                edits += 1
                let before: Truth.Verdict = walk.truths[edit - 1].verdict
                let after: Truth.Verdict = walk.truths[edit].verdict
                if before == after { equal += 1 }
                for frame in 0...24 {
                    guard let step = Step(frame: frame, length: 24, undo: false) else { continue }
                    let p: Double = step.blend.progress
                    let window: Double = p < 0.5 ? max(0, 1 - p / 0.25) : max(0, (p - 0.75) / 0.25)
                    let share: Double = before == after ? 1 : window
                    let state: AuroraGeodeVerdictState =
                        Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], frame, 24).verdict
                    let expected: AuroraGeodeVerdictState =
                        Self.expectedVerdict(walk.level, p < 0.5 ? before : after, share: share)
                    kinds.insert(state.kind.rawValue)
                    #expect(state.kind == expected.kind && state.lane == expected.lane, "\(walk.id) \(edit) \(frame)")
                    #expect(abs(state.share - expected.share) <= 1e-12)
                    #expect(Model.near(state.x, expected.x) && Model.near(state.z, expected.z))
                    #expect((state.lane != nil) == (state.kind == .frame || state.kind == .plate))
                    #expect((state.kind == .none) == (state.share == 0))
                }
                let hidden: AuroraGeodeVerdictState =
                    Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], 24, 24, shows: false).verdict
                #expect(hidden == AuroraGeodeVerdictState(kind: .none, lane: nil, share: 0, x: 0, z: 0))
            }
            let still: States = Study.rest(walk.level, walk.scenes[0], shows: false)
            #expect(still.verdict.kind == .none && still.verdict.lane == nil)
            #expect(still.lanes == Study.rest(walk.level, walk.scenes[0]).lanes, "the curtains stay")
        }
        let counted: [Int] = [edits, equal]
        #expect(counted == [311, 111])
        #expect(kinds == [0, 1, 2, 3])
    }

    // MARK: Order

    /// In every sampled overlap of two curtains the nearer one is drawn later, over the 100 crystals with every lane
    /// occupied and r03-g23-wide; the ordered mesh keeps every triangle and its codes.
    @Test func curtainOrderIsFarToNear() throws {
        let walks: [AuroraGeodeStepStudy.Walk] = Study.walks
        let found: [[Int]] = Study.each(walks.count) { (index: Int) -> [Int] in
            let one: (seen: Int, wrong: Int, lanes: Int) = Study.overlaps(walks[index].level)
            return [one.seen, one.wrong, one.lanes]
        }
        var seen: Int = 0
        var wrong: Int = 0
        for row in found {
            seen += row[0]
            wrong += row[1]
            #expect(row[1] == 0 && row[2] <= 24)
        }
        print("PROBE curtain-order \(seen) \(wrong)")
        let counted: [Int] = [seen, wrong]
        #expect(counted == [35_367, 0])
        let wide: AuroraGeodeLevel = try AuroraGeodeSceneFixtures.wide()
        let most: (seen: Int, wrong: Int, lanes: Int) = Study.overlaps(wide)
        #expect(most.seen > 0 && most.wrong == 0 && most.lanes == 24)

        let scene: AuroraGeodeSceneSnapshot = try AuroraGeodeSceneCompiler.compile(wide, setting: wide.startSetting,
                                                                                   tier: 3)
        let union: (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane]) =
            try Codes.aurora(older: scene, newer: scene)
        let eye: Vec3 = Step.levelCamera(wide).eye
        let order: [AuroraGeodeLane] = Codes.order(union.lanes, level: wide, eye: eye)
        let mesh: Mesh = Codes.ordered(union.curtains, lanes: order)
        #expect(order != union.lanes && Set(order) == Set(union.lanes) && order.count == union.lanes.count)
        #expect(mesh.positions == union.curtains.positions && mesh.uvs == union.curtains.uvs)
        #expect(mesh.normals == union.curtains.normals)
        #expect(Self.triangles(mesh).sorted() == Self.triangles(union.curtains).sorted())
        var drawn: [Int] = []
        for triangle in 0..<(mesh.indices.count / 3) {
            let code: Int = Study.code(mesh, Int(mesh.indices[3 * triangle]))
            if drawn.last != code { drawn.append(code) }
        }
        #expect(drawn == order.map { $0.code }, "one block of triangles per curtain, in the order")
    }

    /// Every triangle as the text of its three indices.
    static func triangles(_ mesh: Mesh) -> [String] {
        var texts: [String] = []
        for t in 0..<(mesh.indices.count / 3) {
            texts.append("\(mesh.indices[3 * t]) \(mesh.indices[3 * t + 1]) \(mesh.indices[3 * t + 2])")
        }
        return texts
    }

    // MARK: Step

    /// Counterexample 2: a curtain of both snapshots has weight 1 and does not move in any frame, and one camera serves
    /// every setting of a level.
    @Test func keptCurtainsStand() throws {
        var kept: Int = 0
        var edit21: [Int] = []
        for walk in Study.walks {
            for edit in 1..<walk.scenes.count {
                let a: Set<Int> = Study.codes(walk.truths[edit - 1].masks)
                let b: Set<Int> = Study.codes(walk.truths[edit].masks)
                kept += a.intersection(b).count
                if walk.id == "ag-021", edit == 2 {
                    edit21 = [a.subtracting(b).count, b.subtracting(a).count, a.intersection(b).count]
                }
                for length in [20, 24, 27] {
                    for frame in 0...length {
                        let states: States = Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], frame,
                                                          length)
                        for code in a.intersection(b) {
                            let wanted: Bool = (walk.level.targets[code / 3] >> (code % 3)) & 1 == 1
                            let digit: Int = Study.digit(states, code)
                            #expect(digit == (wanted ? 4 : 1) && Study.weight(states, digit) == 1)
                            guard length == 24 else { continue }
                            let mark: Vec3 = Model.spot(walk.level, code / 3, out: 0.36, band: code % 3, y: 1.06)
                                + Vec3(0.05, 0, 0.02)
                            let shown: Vec3 = Study.moved(mark, .marks, 0, code, states)
                            #expect(Model.near(shown, mark + Vec3(0, 0.40, 0)))
                            #expect(Study.moved(mark, .curtains, 0, code, states) == mark)
                        }
                    }
                }
            }
        }
        #expect(kept == 2_274)
        #expect(edit21 == [2, 5, 4], "ag-021's second edit: ending, beginning, kept")

        var levels: [AuroraGeodeLevel] = Study.walks.map { $0.level }
        levels.append(try AuroraGeodeSceneFixtures.wide())
        for level in levels {
            let top: Double = max(1.225, 0.99 + 0.10 * Double(level.aims.count - 1))
            let bed: Double = Model.bedRadius(level)
            let radius: Double = (bed * bed + top * top / 4).squareRoot()
            for aspect in [1.0, 390.0 / 844.0] {
                let camera: OrbitCamera = Step.levelCamera(level, aspect: aspect)
                let wide: Double = atan(tan(Double.pi / 6) * aspect)
                let distance: Double = 2.2 * radius * sin(Double.pi / 6) / sin(wide)
                #expect(camera.yaw == 0 && camera.pitch == 1.0)
                #expect(Model.near(camera.target, Vec3(0, top / 2, 0)) && Model.near(camera.distance, distance))
            }
        }
        // The authored camera follows the verdict's height, so it could not serve a step (R3).
        var moves: Int = 0
        for walk in Study.walks {
            let targets: [Double] = walk.scenes.map { AuroraGeodeSceneCompiler.camera($0).target.y }
            if let least = targets.min(), let greatest = targets.max(), greatest - least > 0.01 { moves += 1 }
        }
        #expect(moves > 0)
    }

    /// An ending curtain has the weight r, 0 from p = 0.25 on; a new one g, 0 up to p = 0.75.
    @Test func endingAndNewWeights() {
        var counts: [Int] = [0, 0, 0, 0]
        var union: Int = 0
        for walk in Study.walks {
            for edit in 1..<walk.scenes.count {
                let a: Set<Int> = Study.codes(walk.truths[edit - 1].masks)
                let b: Set<Int> = Study.codes(walk.truths[edit].masks)
                let ending: Set<Int> = a.subtracting(b)
                let new: Set<Int> = b.subtracting(a)
                counts[0] += ending.count
                counts[1] += new.count
                if !ending.isEmpty && !new.isEmpty { counts[2] += 1 }
                if ending.isEmpty && new.isEmpty { counts[3] += 1 }
                union = max(union, a.union(b).count)
                for length in [20, 27] {
                    for frame in 0...length {
                        guard let step = Step(frame: frame, length: length, undo: false) else { continue }
                        let p: Double = step.blend.progress
                        #expect(abs(p - (1 - cos(Double.pi * Double(frame) / Double(length))) / 2) <= 1e-12)
                        let states: States = Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], frame,
                                                          length)
                        for code in ending {
                            let digit: Int = Study.digit(states, code)
                            let weight: Double = Study.weight(states, digit)
                            #expect((digit - 1) % 3 == 1)
                            #expect(p >= 0.25 ? weight == 0 : abs(weight - (1 - 4 * p)) <= 1e-6)
                        }
                        for code in new {
                            let digit: Int = Study.digit(states, code)
                            let weight: Double = Study.weight(states, digit)
                            #expect((digit - 1) % 3 == 2)
                            #expect(p <= 0.75 ? weight == 0 : abs(weight - (4 * p - 3)) <= 1e-6)
                        }
                    }
                }
            }
        }
        #expect(counts == [350, 469, 155, 21], "ending, beginning, edits with both, edits with neither")
        #expect(union == 16)
    }

    /// Frame i forward and frame N − i of the undo give equal states, for all 311 edits and N 20 … 27, and for a
    /// restart that moves several lights at once.
    @Test func mirroredUniformsAreBitEqual() {
        let walks: [AuroraGeodeStepStudy.Walk] = Study.walks
        let found: [[Int]] = Study.each(walks.count) { (index: Int) -> [Int] in
            let walk: AuroraGeodeStepStudy.Walk = walks[index]
            var sum: [Int] = [0, 0, 0]
            func compare(_ a: AuroraGeodeSceneSnapshot, _ b: AuroraGeodeSceneSnapshot, _ length: Int) -> Int {
                var wrong: Int = 0
                for frame in 0...length {
                    let forward: States = Study.states(walk.level, a, b, frame, length)
                    let back: States = Study.states(walk.level, a, b, length - frame, length, undo: true)
                    if forward != back { wrong += 1 }
                }
                return wrong
            }
            for edit in 1..<walk.scenes.count {
                for length in 20...27 {
                    sum[0] += length + 1
                    sum[1] += compare(walk.scenes[edit - 1], walk.scenes[edit], length)
                }
            }
            if let first = walk.scenes.first, let last = walk.scenes.last {
                var moved: Int = 0
                for (s, t) in zip(first.sources, last.sources) where s != t { moved += 1 }
                if moved > 1 {
                    sum[2] += 1
                    sum[1] += compare(last, first, 22)
                    let middle: States = Study.states(walk.level, last, first, 11, 22)
                    var away: Int = 0
                    for pose in middle.poses where pose.growth == 0 { away += 1 }
                    if away != moved { sum[1] += 1 }
                }
            }
            return sum
        }
        var total: [Int] = [0, 0, 0]
        for row in found { for i in 0..<3 { total[i] += row[i] } }
        print("PROBE reversible \(total[0]) \(total[1])")
        #expect(total[0] == 311 * 196 && total[1] == 0)
        #expect(total[2] > 0, "restarts with several moved lights")
    }

    /// While a light is under way its rods are stubs of 0.45 and stay inside the crystal: an interior point is at least
    /// 0.7071 from every facet, and so is every point between two of them. A rod that draws in or grows never reaches
    /// farther from its light than the whole rod with its cap (US4, scenario 2).
    @Test func stubStaysInside() {
        let walks: [AuroraGeodeStepStudy.Walk] = Study.walks
        let found: [[Double]] = Study.each(walks.count) { (index: Int) -> [Double] in
            let walk: AuroraGeodeStepStudy.Walk = walks[index]
            var normals: [(x: Double, z: Double, d: Double)] = []
            for plane in Truth.planes(walk.level) {
                let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) =
                    Model.frame(walk.level, plane.index)
                normals.append((frame.outward.x, frame.outward.z, frame.middle.dot(frame.outward)))
            }
            func room(_ x: Double, _ z: Double) -> Double {
                var least: Double = 1_000
                for n in normals { least = min(least, n.d - n.x * x - n.z * z) }
                return least
            }
            var least: [Double] = [1_000, 1_000, 1_000, 0, -1_000]
            /// The coded fan of light `i` in scene `scene`, coded once.
            var fans: [Int: Mesh] = [:]
            func fan(_ scene: Int, _ i: Int) -> Mesh? {
                if let known = fans[scene * 8 + i] { return known }
                guard let part = Study.part(walk.scenes[scene], .fan, i),
                      let mesh = try? AuroraGeodePartCodes.coded(part, detailTier: 3) else { return nil }
                fans[scene * 8 + i] = mesh
                return mesh
            }
            for point in Truth.interior(walk.level) {
                let place: Vec3 = Model.world(walk.level, Double(point.x), Double(point.y), 0)
                least[0] = min(least[0], room(place.x, place.z))
            }
            for edit in 1..<walk.scenes.count {
                let old: States = Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], 0, 24)
                let new: States = Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], 24, 24)
                for frame in 0...24 {
                    let states: States = Study.states(walk.level, walk.scenes[edit - 1], walk.scenes[edit], frame, 24)
                    for (i, pose) in states.poses.enumerated() {
                        least[1] = min(least[1], room(pose.x, pose.z))
                        guard pose.growth < 1 else { continue }
                        guard let mesh = fan(pose.newer ? edit : edit - 1, i) else {
                            least[2] = -1
                            continue
                        }
                        let rest: (x: Double, z: Double) = pose.newer ? (new.poses[i].x, new.poses[i].z)
                            : (old.poses[i].x, old.poses[i].z)
                        var whole: [Double] = [0, 0, 0]
                        for vertex in mesh.positions.indices {
                            let code: Int = Study.code(mesh, vertex)
                            guard code < 3 else { continue }
                            let dx: Double = mesh.positions[vertex].x - rest.x
                            let dz: Double = mesh.positions[vertex].z - rest.z
                            whole[code] = max(whole[code], (dx * dx + dz * dz).squareRoot())
                        }
                        for vertex in mesh.positions.indices {
                            let code: Int = Study.code(mesh, vertex)
                            guard code < 3 else { continue }
                            let at: Vec3 = Study.moved(mesh.positions[vertex], .fan, i, code, states)
                            let dx: Double = at.x - pose.x
                            let dz: Double = at.z - pose.z
                            let reach: Double = (dx * dx + dz * dz).squareRoot()
                            least[4] = max(least[4], reach - whole[code])
                            guard pose.growth == 0 else { continue }
                            least[2] = min(least[2], room(at.x, at.z))
                            least[3] = max(least[3], reach)
                        }
                    }
                }
            }
            return least
        }
        var least: [Double] = [1_000, 1_000, 1_000, 0, -1_000]
        for row in found {
            for i in 0..<3 { least[i] = min(least[i], row[i]) }
            least[3] = max(least[3], row[3])
            least[4] = max(least[4], row[4])
        }
        #expect(abs(least[0] - 0.7071) <= 1e-4, "interior points: \(least[0])")
        #expect(least[1] >= least[0] - 1e-9, "drawn places: \(least[1])")
        #expect(least[2] > 0.2, "stub vertices: \(least[2])")
        #expect(least[3] > 0.45 && least[3] < 0.49, "the stub with its cap: \(least[3])")
        #expect(least[4] > -1_000 && least[4] <= 1e-9, "a rod reaches \(least[4]) beyond its exit")
    }

    /// The largest distance between the moved vertices of `scene`'s sources, fans, marks and verdict under `a` and `b`.
    static func largestMove(_ scene: AuroraGeodeSceneSnapshot, _ a: States, _ b: States) -> Double {
        var largest: Double = 0
        func compare(_ mesh: Mesh, _ kind: AuroraGeodeDrawKind, _ index: Int, coded: Bool) {
            for vertex in mesh.positions.indices {
                let code: Int = coded ? Study.code(mesh, vertex) : 0
                let p: Vec3 = Study.moved(mesh.positions[vertex], kind, index, code, a)
                let q: Vec3 = Study.moved(mesh.positions[vertex], kind, index, code, b)
                largest = max(largest, (p - q).length)
            }
        }
        do {
            for part in scene.parts {
                switch part.kind {
                case .source:
                    compare(try Codes.coded(part, detailTier: scene.detailTier), .source, part.index, coded: true)
                case .fan:
                    compare(try Codes.coded(part, detailTier: scene.detailTier), .fan, part.index, coded: true)
                case .verdict:
                    compare(part.mesh, .verdict, 0, coded: false)
                default:
                    break
                }
            }
            compare(try Codes.aurora(older: scene, newer: scene).marks, .marks, 0, coded: true)
        } catch {
            return .infinity
        }
        return largest
    }

    /// At p = 1 every moved vertex stands where the newer snapshot at rest has it, within 1e-12, and at p = 0 where the
    /// older one has it; a curtain of the other snapshot has weight 0.
    @Test func lastFrameIsTheNewerSnapshot() {
        let walks: [AuroraGeodeStepStudy.Walk] = Study.walks
        let found: [Double] = Study.each(walks.count) { (index: Int) -> Double in
            let walk: AuroraGeodeStepStudy.Walk = walks[index]
            var largest: Double = 0
            for edit in 1..<walk.scenes.count {
                let a: AuroraGeodeSceneSnapshot = walk.scenes[edit - 1]
                let b: AuroraGeodeSceneSnapshot = walk.scenes[edit]
                for (frame, scene) in [(0, a), (24, b)] {
                    let step: States = Study.states(walk.level, a, b, frame, 24)
                    let still: States = Study.rest(walk.level, scene)
                    largest = max(largest, Self.largestMove(scene, step, still))
                    if step.poses != still.poses, frame == 24 { largest = .infinity }
                    if step.paths != still.paths || step.rods != still.rods || step.homes != still.homes
                        || step.verdict != still.verdict { largest = .infinity }
                    for code in 0..<24 {
                        let now: Double = Study.weight(step, Study.digit(step, code))
                        if now != Study.weight(still, Study.digit(still, code)) { largest = .infinity }
                    }
                }
            }
            return largest
        }
        #expect(found.count == 100)
        #expect((found.max() ?? .infinity) <= 1e-12, "largest distance \(found.max() ?? .infinity)")
    }

    /// A light turns the shorter way, a half turn counter-clockwise: the older fan forward by m · turn, the newer one
    /// back by (1 − m) · turn, so both lie on each other in the middle.
    @Test func turnsTakeTheShorterWay() {
        var small: Int = 0
        var half: Int = 0
        var turns: Int = 0
        for walk in Study.walks {
            for edit in 1..<walk.scenes.count {
                let a: AuroraGeodeSceneSnapshot = walk.scenes[edit - 1]
                let b: AuroraGeodeSceneSnapshot = walk.scenes[edit]
                for i in a.sources.indices {
                    let raw: Int = (b.sources[i].aim - a.sources[i].aim + 8) % 8
                    let eighths: Int = raw > 4 ? raw - 8 : raw
                    if eighths != 0 { turns += 1 }
                    if abs(eighths) == 1 || abs(eighths) == 2 { small += 1 }
                    if abs(eighths) == 4 { half += 1 }
                    for frame in 0...24 {
                        guard let step = Step(frame: frame, length: 24, undo: false) else { continue }
                        let p: Double = step.blend.progress
                        let m: Double = min(max((p - 0.25) / 0.5, 0), 1)
                        let angle: Double = Double(eighths) * Double.pi / 4 * (p < 0.5 ? m : m - 1)
                        let pose: AuroraGeodeLightPose = Study.states(walk.level, a, b, frame, 24).poses[i]
                        #expect(abs(pose.cosine - cos(angle)) <= 1e-9 && abs(pose.sine - sin(angle)) <= 1e-9,
                                "\(walk.id) edit \(edit) light \(i) frame \(frame)")
                        let from: Vec3 = Model.world(walk.level, Double(a.sources[i].x), Double(a.sources[i].y), 0)
                        let to: Vec3 = Model.world(walk.level, Double(b.sources[i].x), Double(b.sources[i].y), 0)
                        let place: Vec3 = from + (to - from) * m
                        #expect(Model.near(Vec3(pose.x, 0, pose.z), place), "a straight way")
                        guard eighths == 4, frame == 12 else { continue }
                        // Half of a half turn, counter-clockwise from above: the middle ray points to aim + 2.
                        let shown: AuroraGeodeSceneSnapshot = pose.newer ? b : a
                        let aim: (dx: Int, dy: Int) = Truth.step(shown.sources[i].aim)
                        let toward: (dx: Int, dy: Int) = Truth.step(a.sources[i].aim + 2)
                        let size: Double = Double(aim.dx * aim.dx + aim.dy * aim.dy).squareRoot()
                        let centre: Vec3 = Model.world(walk.level, Double(shown.sources[i].x),
                                                       Double(shown.sources[i].y), 0.65)
                        let vertex: Vec3 = centre + Vec3(Double(aim.dx), 0, Double(-aim.dy)) * (0.28 / size)
                        let turned: Vec3 = Study.moved(vertex, .fan, i, 1, Study.states(walk.level, a, b, 12, 24))
                        let expected: Vec3 = Vec3(place.x, 0.65, place.z)
                            + Vec3(Double(toward.dx), 0, Double(-toward.dy)) * (0.28 / size)
                        #expect((turned - expected).length <= 1e-6, "\(walk.id) edit \(edit)")
                    }
                }
            }
        }
        let counted: [Int] = [turns, small, half]
        #expect(counted == [107, 53, 19])
    }

    /// No step below 20 frames, outside its frames or between snapshots of different level, tier or detail row: the
    /// states then rest on the snapshot the caller goes to, forward the newer one, in an undo the older one.
    @Test func cutsWhenSnapshotsDiffer() throws {
        for undo in [false, true] {
            for length in -1..<20 {
                for frame in [0, length / 2, length] {
                    #expect(Step(frame: frame, length: length, undo: undo) == nil, "\(frame) of \(length)")
                }
            }
            #expect(Step(frame: -1, length: 20, undo: undo) == nil)
            #expect(Step(frame: 21, length: 20, undo: undo) == nil)
            #expect(Step(frame: 0, length: 20, undo: undo) != nil)
            #expect(Step(frame: 20, length: 20, undo: undo) != nil)
        }
        let walk: AuroraGeodeStepStudy.Walk = try #require(Study.walks.first { $0.id == "ag-021" })
        let level: AuroraGeodeLevel = walk.level
        let a: AuroraGeodeSceneSnapshot = walk.scenes[1]
        let b: AuroraGeodeSceneSnapshot = walk.scenes[2]
        let still: States = Study.rest(level, b)
        let start: States = Study.rest(level, a)
        #expect(still != start && still != Study.states(level, a, b, 5, 22))
        for length in [0, 1, 19] {
            #expect(Study.states(level, a, b, 0, length) == still, "a cut forward")
            #expect(Study.states(level, b, a, 0, length, undo: true) == start, "a cut of an undo")
        }
        let otherTier: AuroraGeodeSceneSnapshot =
            try AuroraGeodeSceneCompiler.compile(level, setting: a.setting, tier: 2)
        let tight: FamilyBudget =
            try FamilyBudget(family: AuroraGeodeSceneCompiler.family, tier: 2, maxInstances: 2_867, maxDrawCalls: 32,
                             maxVertices: a.vertexCount)
        let otherRow: AuroraGeodeSceneSnapshot =
            try AuroraGeodeSceneCompiler.compile(level, setting: a.setting, tier: 2, budget: tight)
        #expect(otherRow.tier == 2 && otherRow.detailTier == 3, "the seam steps down a row")
        let sameTier: AuroraGeodeSceneSnapshot =
            try AuroraGeodeSceneCompiler.compile(level, setting: b.setting, tier: 2)
        let foreign: AuroraGeodeSceneSnapshot = try #require(Study.walks.first { $0.id == "ag-001" }).scenes[0]
        for frame in [0, 5, 11, 22] {
            for undo in [false, true] {
                #expect(Study.states(level, otherTier, b, frame, 22, undo: undo) == still, "another tier")
                #expect(Study.states(level, otherRow, sameTier, frame, 22, undo: undo) == Study.rest(level, sameTier),
                        "another detail row")
                #expect(Study.states(level, foreign, b, frame, 22, undo: undo) == still, "another level")
            }
        }
    }
}
