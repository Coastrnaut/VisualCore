// GeodeLocksmithSceneTests — feature R03-G25-04 T-R03G2504-007, 011, 014, 015, 017, 019, 021 and 023 (agent B)
// (FR-R03G2504-001 … 012; SC-R03G2504-001 … 008; spec US1 … US4, edge cases, counterexamples 1 … 3;
// contracts/scene.md §1 … §7). 24 tests. The levels, the rules, the model and the shared walks are in
// GeodeLocksmithSceneFixtures.swift.
//
// Expected numbers are the documents' or the g2504 model's (`.autonomy/private/lead-scripts/g2504`, probe.txt SHA-256
// 96efc4e1…), never the Swift output. No test asserts a time.
//
// Pins: `pinnedDigests` starts as "RECORD"; `pinnedDigestsMatch` prints `PROBE scene-digest <id> <hex>` and compares
// only with a recorded pin, in debug builds. `GeodeLocksmithScenePinSetTests` fails while a pin reads "RECORD".
//
// The table at the end maps the reasons that cannot fire to their tests.
import Foundation
import GeodeLocksmithCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import GeodeLocksmithScene

/// One line of the scene table of tasks.md §Fixtures.
struct GeodeLocksmithKnownScene: Sendable {
    /// The level id.
    let id: String
    /// "start", "target" or "solution".
    let label: String
    /// The setting's line.
    let line: String
    /// The parts.
    let parts: Int
    /// Vertices on rows 0 … 3.
    let vertices: [Int]
    /// The judgement.
    let judgement: String
}

/// The scene compiler of Geode Locksmith against the contract and an independent model.
@Suite struct GeodeLocksmithSceneTests {
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Entry = GeodeLocksmithCurriculumEntry
    typealias Snapshot = GeodeLocksmithSceneSnapshot
    typealias Kind = GeodeLocksmithScenePartKind
    typealias SceneError = GeodeLocksmithSceneError
    typealias Compiler = GeodeLocksmithSceneCompiler
    typealias Cache = GeodeLocksmithSceneCache
    typealias Detail = GeodeLocksmithSceneDetail
    typealias Fixtures = GeodeLocksmithSceneFixtures
    typealias Model = GeodeLocksmithSceneModel
    typealias Truth = GeodeLocksmithSceneTruth
    typealias Taker = GeodeLocksmithTaker
    typealias Piece = GeodeLocksmithPiece
    typealias Count = GeodeLocksmithCount
    typealias Crystals = GeodeLocksmithSceneCrystals
    typealias Footprint = GeodeLocksmithFootprint

    /// The scene digests of the five targets on tier 0; "RECORD" until two debug runs print the same values.
    static let pinnedDigests: [String: String] = [
        "gl-001": "20fa4dd6829e2bcbb5d4437897c927bbce192837f78406ec41f4aa2bd72f998c",
        "gl-021": "448905fc77fbe4bc3f56daeb994cf684bed0a047c0cc0533a57bebe61d2712d5",
        "gl-041": "f049ee676c4379a4c539f0ec374acc100442346a04bd550d630f29e9f95d3c04",
        "gl-061": "ec1bc1e5d0ecdb664035747e1459fa565271df401e45441048a0b2963faed8d6",
        "gl-081": "bbbce416fcf1aa331d7451bfbd608670e9d0e8fc0ed79a6393734052124cd1f7",
    ]

    /// The named scenes of tasks.md §Fixtures; the dense level has its own test.
    static let known: [GeodeLocksmithKnownScene] = [
        GeodeLocksmithKnownScene(id: "gl-093", label: "target", line: "440/3/0", parts: 11,
                                 vertices: [9_690, 7_906, 5_578, 4_426], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-100", label: "target", line: "333/1/-1", parts: 11,
                                 vertices: [8_598, 6_958, 4_846, 3_694], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-001", label: "target", line: "20/5/0", parts: 9,
                                 vertices: [7_090, 5_630, 4_034, 2_882], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-021", label: "target", line: "34/5/1", parts: 9,
                                 vertices: [7_498, 6_038, 4_346, 3_194], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-041", label: "target", line: "45/4/1", parts: 9,
                                 vertices: [8_434, 6_866, 4_922, 3_770], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-061", label: "target", line: "443/1/1", parts: 11,
                                 vertices: [8_547, 6_915, 4_983, 3_831], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-081", label: "target", line: "031/0/0", parts: 11,
                                 vertices: [8_667, 6_927, 4_935, 3_783], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-001", label: "start", line: "30/5/0", parts: 10,
                                 vertices: [7_054, 5_594, 3_998, 2_846], judgement: "missing:1.0"),
        GeodeLocksmithKnownScene(id: "gl-003", label: "start", line: "20/4/1", parts: 10,
                                 vertices: [7_174, 5_750, 4_094, 2_942], judgement: "excess:-2.1"),
        GeodeLocksmithKnownScene(id: "gl-088", label: "target", line: "252/5/2", parts: 11,
                                 vertices: [10_311, 8_499, 6_099, 4_947], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "gl-023", label: "start", line: "14/0/0", parts: 10,
                                 vertices: [6_430, 5_042, 3_614, 2_462], judgement: "missing:0.1"),
        GeodeLocksmithKnownScene(id: "gl-015", label: "start", line: "21/5/0", parts: 10,
                                 vertices: [7_258, 5_798, 4_154, 3_002], judgement: "missing:2.-1"),
        GeodeLocksmithKnownScene(id: "r03-g25-fx-small", label: "solution", line: "43/2/1", parts: 9,
                                 vertices: [6_874, 5_486, 3_962, 2_810], judgement: "solved"),
        GeodeLocksmithKnownScene(id: "r03-g25-wide", label: "start", line: "341/5/3", parts: 12,
                                 vertices: [10_275, 8_427, 5_847, 4_695], judgement: "missing:0.-3"),
    ]

    // MARK: Helpers

    /// Requires complete walks without a problem of `category`.
    static func expectNone(_ category: String) {
        for rows in [Fixtures.sweep, Fixtures.fixtureRows] {
            let all: [String] = rows.flatMap(\.problems)
            let mine: [String] = all.filter { $0.hasPrefix(category + ":") }
            #expect(mine.isEmpty, "\(mine.count) \(category): \(mine.prefix(3))")
            let failed: [String] = all.filter { $0.hasPrefix("compile:") }
            #expect(failed.isEmpty, "\(failed.count) failed: \(failed.prefix(3))")
        }
        #expect(Fixtures.sweep.count == 800 && Fixtures.fixtureRows.count == 44)
    }

    /// The entry "gl-NNN".
    static func entry(_ id: String) throws -> Entry {
        try #require(Fixtures.entries.first { $0.level.id == id }, "no level \(id)")
    }

    /// The error of a compile, or nil.
    static func refusal(_ level: Level, _ state: State, _ tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: state, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The part of `scene` of a kind and index with the model's pieces of it.
    static func opened(_ scene: Snapshot, _ level: Level, _ kind: Kind,
                       _ index: Int = 0) throws -> (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) {
        let part: GeodeLocksmithScenePart = try #require(Fixtures.part(scene, kind, index), "\(kind) \(index)")
        let truth: Truth = Truth(level, scene.setting)
        let all: [GeodeLocksmithExpectedPart] = Model.parts(level, scene.setting, truth, row: scene.detailTier)
        let wanted: GeodeLocksmithExpectedPart = try #require(all.first { $0.kind == kind && $0.index == index })
        try #require(part.mesh.positions.count == wanted.count.v && part.mesh.triangleCount == wanted.count.t)
        return (part.mesh, wanted.pieces, Taker.runs(wanted.pieces))
    }

    /// The middle of the box around a run of vertices.
    static func middle(_ mesh: Mesh, _ run: Taker.Run) -> Vec3 {
        var low: Vec3 = mesh.positions[run.vertices.lowerBound]
        var high: Vec3 = low
        for p in mesh.positions[run.vertices] {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
        return (low + high) * 0.5
    }

    /// The mean of the different ground places of a run.
    static func centroid(_ mesh: Mesh, _ run: Taker.Run) -> Vec2 {
        Footprint(mesh, run).middle
    }

    /// The most distant vertex of a run from the upright axis through `place`.
    static func reach(_ mesh: Mesh, _ run: Taker.Run, from place: Vec3) -> Double {
        mesh.positions[run.vertices].map { Vec2($0.x - place.x, $0.z - place.z).length }.max() ?? 0
    }

    static func near(_ a: Double, _ b: Double) -> Bool { Model.near(a, b) }
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { Model.near(a, b) }

    /// The number of standing and cleaved crystals that the records name.
    static func stands(_ scene: Snapshot) -> (full: Int, stub: Int) {
        var full: Int = 0
        var stub: Int = 0
        for part in scene.parts where part.kind == .crystals {
            for character in part.records {
                if character == "+" { full += 1 }
            }
            stub += part.records.split(separator: ";").count
        }
        return (full, stub - full)
    }

    // MARK: T-R03G2504-007 — fixtures, model and solids

    /// The literal levels are R03-G25-01's: ten fingerprints and the three readouts of fx-small. The model's rules give
    /// the kernel's readout and judgement at the start of each.
    @Test func fixturesMatchTheKernel() throws {
        let levels: [Level] = try Fixtures.all()
        #expect(levels.count == 10 && Fixtures.fingerprints.count == 10)
        for (n, level) in levels.enumerated() {
            #expect(GeodeLocksmithGeode.judgementDigest(level) == Fixtures.fingerprints[n], "\(level.id)")
            let truth: Truth = Truth(level, level.startState)
            #expect(truth.readout == GeodeLocksmithGeode.readoutHash(level, level.startState), "\(level.id)")
            #expect(truth.judgement == GeodeLocksmithGeode.judge(level, level.startState).canonicalText, "\(level.id)")
        }
        #expect(levels.filter(\.certifiedImpossible).map(\.id)
            == ["r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave"])
        #expect(levels.filter { $0.rings == 3 }.map(\.id) == ["r03-g25-deep", "r03-g25-wide"])
        let small: Level = try Fixtures.fxSmall()
        let readouts: [(line: String, hash: String)] = [
            ("51/1/1", "dce7103bb007c354bd868c463e7c080069806ad05a8551816a56cafe59011aac"),
            ("43/2/1", "c28f5afb0eb0482150ce7ad7a7349ab590f57436c3ea3aaf000cb3eb98a01c34"),
            ("43/1/1", "b8d0269b325177e769608f872c281782b9deab2daf5cc60f6ad01f0a58e0ad7a"),
        ]
        for item in readouts {
            let state: State = Fixtures.state(item.line)
            #expect(state.line == item.line)
            #expect(Truth(small, state).readout == item.hash, "\(item.line)")
            #expect(GeodeLocksmithGeode.readoutHash(small, state) == item.hash, "\(item.line)")
        }
        #expect(Truth(small, Fixtures.solution).physical == "solved")
    }

    /// The curriculum's facts in the model: levels by size, edits by kind, settings, judgements at start and end.
    @Test func modelReproducesTheCommittedFacts() throws {
        try #require(Fixtures.entries.count == 100)
        var sizes: [Int: Int] = [:]
        var edits: [String: Int] = [:]
        var starts: [String: Int] = [:]
        var settings: Int = 0
        var solved: Int = 0
        for entry in Fixtures.entries {
            let level: Level = entry.level
            sizes[level.rings, default: 0] += 1
            for move in entry.moves {
                switch move {
                case .turnRing: edits["ring", default: 0] += 1
                case .turnCut: edits["cut", default: 0] += 1
                case .shiftCut: edits["shift", default: 0] += 1
                }
            }
            let path: [State] = Fixtures.witness(entry)
            settings += path.count
            for state in path {
                #expect(Truth.boardReason(level, state) == nil, "\(level.id) \(state.line)")
                let truth: Truth = Truth(level, state)
                #expect(truth.readout == GeodeLocksmithGeode.readoutHash(level, state), "\(level.id) \(state.line)")
            }
            starts[String(Truth(level, path[0]).physical.prefix { $0 != ":" }), default: 0] += 1
            #expect(path.last == entry.target, "\(level.id)")
            if Truth(level, entry.target).physical == "solved" { solved += 1 }
        }
        #expect(sizes == [2: 60, 3: 40])
        #expect(edits == ["ring": 195, "cut": 86, "shift": 85])
        #expect(settings == 466 && solved == 100)
        #expect(starts == ["missing": 94, "excess": 6])
    }

    /// One line of the solids' table in contract §2.2.
    struct SolidRow: Sendable {
        /// The solid.
        let shape: Crystals.Shape
        /// Vertices and triangles at bevel levels 0, 1 and 2.
        let counts: [GeodeLocksmithCount]
        /// Faces at the same levels.
        let faces: [Int]
        /// Heights in thousandths.
        let heights: [Double]
        /// Furthest corners from the axis in thousandths, to the digits of the document.
        let reaches: [Double]
    }

    /// Contract §2.2; the document lists rows 0, 1 and 2, which are bevel levels 2, 1 and 0.
    static let solidTable: [SolidRow] = [
        SolidRow(shape: .pointedFull, counts: [GeodeLocksmithCount(v: 48, t: 22), GeodeLocksmithCount(v: 132, t: 82),
                                               GeodeLocksmithCount(v: 168, t: 106)],
                 faces: [13, 25, 31], heights: [620, 595, 595], reaches: [280.156, 264.0, 264.0]),
        SolidRow(shape: .pointedStub, counts: [GeodeLocksmithCount(v: 36, t: 20), GeodeLocksmithCount(v: 72, t: 44),
                                               GeodeLocksmithCount(v: 108, t: 68)],
                 faces: [8, 14, 20], heights: [120, 120, 120], reaches: [280.156, 264.0, 264.0]),
        SolidRow(shape: .blockFull, counts: [GeodeLocksmithCount(v: 24, t: 12), GeodeLocksmithCount(v: 96, t: 60),
                                             GeodeLocksmithCount(v: 96, t: 60)],
                 faces: [6, 18, 18], heights: [500, 500, 500], reaches: [268.7, 252.3, 242.1]),
        SolidRow(shape: .blockStub, counts: [GeodeLocksmithCount(v: 24, t: 12), GeodeLocksmithCount(v: 96, t: 60),
                                             GeodeLocksmithCount(v: 96, t: 60)],
                 faces: [6, 18, 18], heights: [120, 120, 120], reaches: [268.7, 252.3, 242.1]),
    ]

    /// FR-004, FR-009: the twelve solids have the document's counts, faces, height and reach; every half-space of the
    /// recipe keeps a face and no other face remains; the corners are those where the recipe's planes meet; closed; at
    /// most 30 cuts.
    @Test func solidsKeepEveryFace() throws {
        #expect(Crystals.Shape.allCases == Self.solidTable.map(\.shape))
        var most: Int = 0
        for (n, line) in Self.solidTable.enumerated() {
            for level in 0...2 {
                let name: String = "\(Model.shapes[n].name), level \(level)"
                let wanted: GeodeLocksmithSolid = Model.solids[3 * n + level]
                #expect(wanted.count == line.counts[level], "\(name): model \(wanted.count)")
                #expect(wanted.planes.count == line.faces[level], "\(name): model")
                most = max(most, wanted.cuts)
                let exact: ExactPolytope = try Crystals.solid(line.shape, bevelLevel: level)
                #expect(exact.faces.count == line.faces[level], "\(name): \(exact.faces.count) faces")
                for plane in wanted.planes {
                    let kept: Int = exact.faces.filter { plane.same($0.plane) }.count
                    #expect(kept == 1, "\(name): \(plane) keeps \(kept) faces")
                }
                let mesh: Mesh = try Crystals.mesh(line.shape, bevelLevel: level)
                let count: GeodeLocksmithCount = GeodeLocksmithCount(v: mesh.positions.count, t: mesh.triangleCount)
                #expect(count == line.counts[level], "\(name): \(count)")
                #expect(GeodeLocksmithTaker.openProblem(mesh) == nil, "\(name)")
                // In thousandths a double keeps about 1e-13, so 1e-9 holds here too.
                #expect(GeodeLocksmithTaker.compare(mesh.positions[...], wanted.corners) == nil, "\(name): corners")
                let height: Double = mesh.positions.map(\.y).max() ?? 0
                let foot: Double = mesh.positions.map(\.y).min() ?? 1
                let reach: Double = mesh.positions.map { Vec2($0.x, $0.z).length }.max() ?? 0
                #expect(abs(height - line.heights[level]) < 1e-9 && abs(foot) < 1e-9, "\(name): \(foot) … \(height)")
                #expect(abs(reach - line.reaches[level]) < 0.05, "\(name): reach \(reach)")
            }
        }
        #expect(most == 30, "\(most) cuts")
    }

    // MARK: T-R03G2504-011 — every setting becomes a scene (US1)

    /// FR-002, FR-003, FR-004, FR-005: where things stand, read from the meshes of the ten literal levels and of the
    /// full geodes on tiers 0 and 3.
    @Test func placementFollowsTheLayout() throws {
        for cell in Model.cells(rings: 3) + [HexCell(q: 0, r: 0)] {
            #expect(Self.near(Compiler.cellCentre(cell), Model.at(cell, 0)), "\(cell.text)")
        }
        #expect(Self.near(Compiler.cellCentre(HexCell(q: 0, r: 2)), Vec3(1, 0, -3.0.squareRoot())), "north is −z")
        var levels: [(level: Level, state: State)] = try Fixtures.all().map { ($0, $0.startState) }
        levels.append((try Fixtures.fxSmall(), Fixtures.solution))
        // fx-small at 43/1/1 is an excess; the full geodes stand on every cell.
        levels.append((try Fixtures.fxSmall(), Fixtures.state("43/1/1")))
        for rings in 2...3 {
            let full: Level = try Fixtures.full(rings: rings)
            levels.append((full, full.startState))
        }
        var marks: [String: Int] = [:]
        var blocks: Int = 0
        for (level, state) in levels {
            let truth: Truth = Truth(level, state)
            let cache: Cache = Cache(level: level)
            for tier in [0, 3] {
                let scene: Snapshot = try cache.snapshot(setting: state, tier: tier)
                let name: String = "\(level.id) \(Truth.line(state)) \(tier)"
                for ring in 0..<level.rings {
                    let turn: Int = state.turns[ring]
                    let locked: Bool = level.locked.contains(ring)
                    let row: (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) = try Self.opened(scene, level, .crystals,
                                                                                               ring)
                    #expect(row.runs.count == truth.placed[ring].count)
                    for (n, run) in row.runs.enumerated() {
                        let foot: Vec3 = Model.at(truth.placed[ring][n], 0)
                        let reach: Double = Self.reach(row.mesh, run, from: foot)
                        #expect(reach < 0.2802 && reach > 0.24, "\(name): crystal \(ring) \(n) reaches \(reach)")
                        guard locked else { continue }
                        blocks += 1
                        for other in 0..<6 {
                            let wide: Double = Self.width(row.mesh, run, foot, turn: other)
                            let same: Bool = (other - turn) % 3 == 0
                            #expect(same ? wide <= 0.19 + 1e-9 : wide >= 0.239, "\(name): \(n) at \(other): \(wide)")
                        }
                    }
                    let shell: (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) = try Self.opened(scene, level, .shell,
                                                                                                 ring)
                    // Between the ring's cells `turn` and `turn` + 1: at 2/3 and 2/3 beyond the ring before it.
                    let stud: Vec3 = Model.studPlace(ring: ring, turn: turn, locked: locked)
                    let middle: Vec3 = Self.middle(shell.mesh, shell.runs[1])
                    #expect((middle - stud).length < (locked ? 1e-9 : 0.012), "\(name): stud \(ring) at \(middle)")
                }
                let seats: (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) = try Self.opened(scene, level, .seats)
                #expect(seats.runs.count == truth.target.count)
                for (n, run) in seats.runs.enumerated() {
                    let place: Vec3 = Self.middle(seats.mesh, run)
                    #expect(Self.near(place, Model.at(truth.target[n], 0.0275)), "\(name): seat \(n)")
                }
                let cut: (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) = try Self.opened(scene, level, .cut)
                let frame: (middle: Vec3, normal: Vec3, along: Vec3, half: Double) = Model.cut(
                    rings: level.rings, normal: state.cutNormal, offset: state.cutOffset)
                #expect(Self.near(Self.middle(cut.mesh, cut.runs[0]), frame.middle + Vec3(0, 0.085, 0)), "\(name)")
                let ends: (Vec3, Vec3) = Compiler.cutEnds(rings: level.rings, normal: state.cutNormal,
                                                          offset: state.cutOffset)
                for (n, end) in [ends.0, ends.1].enumerated() {
                    let sign: Double = n == 0 ? 1 : -1
                    #expect(Self.near(end, frame.middle + frame.along * (sign * frame.half)), "\(name): end \(n)")
                    let mean: Vec2 = Self.centroid(cut.mesh, cut.runs[n + 1])
                    #expect(Self.near(mean.x, end.x) && Self.near(mean.y, end.z), "\(name): end \(n) in the mesh")
                }
                let verdict: Mesh = try #require(Fixtures.part(scene, .verdict)).mesh
                let word: String = String(truth.physical.prefix { $0 != ":" })
                marks[word, default: 0] += 1
                let radius: Double = Self.reach(verdict, (0..<verdict.positions.count, 0..<0), from: Vec3.zero)
                let wanted: Double = word == "solved" ? 0.34 : word == "missing" ? 0.36 : 0.38
                #expect(Self.near(radius, wanted), "\(name): \(word) with radius \(radius)")
                if let cell = truth.named {
                    let mark: Mesh = try #require(Fixtures.part(scene, .fault)).mesh
                    let mean: Vec2 = Self.centroid(mark, (0..<mark.positions.count, 0..<mark.triangleCount))
                    let place: Vec3 = Model.at(cell, 0)
                    #expect(Self.near(mean.x, place.x) && Self.near(mean.y, place.z), "\(name): fault")
                    let judged: GeodeLocksmithJudgement = GeodeLocksmithGeode.physicalJudge(level, state)
                    #expect(judged.canonicalText == truth.physical, "\(name): the kernel names the same cell")
                } else {
                    #expect(Fixtures.part(scene, .fault) == nil, "\(name)")
                }
            }
        }
        #expect(marks == ["missing": 24, "solved": 2, "excess": 2] && blocks == 12, "\(marks), \(blocks) blocks")
        try Self.checkCamera()
    }

    /// The furthest vertex of a run from `foot` along either ground axis of turn `turn`.
    static func width(_ mesh: Mesh, _ run: Taker.Run, _ foot: Vec3, turn: Int) -> Double {
        let east: Vec3 = Model.direction(turn)
        let south: Vec3 = Vec3(-east.z, 0, east.x)
        var wide: Double = 0
        for p in mesh.positions[run.vertices] {
            wide = max(wide, abs((p - foot).dot(east)), abs((p - foot).dot(south)))
        }
        return wide
    }

    /// Clarify Q1: yaw 0, pitch 1.1; everything else is the shared framing.
    static func checkCamera() throws {
        #expect(Compiler.cameraYaw == 0 && Compiler.cameraPitch == 1.1)
        for rings in 2...3 {
            let level: Level = try Fixtures.full(rings: rings)
            let scene: Snapshot = try Compiler.compile(level, setting: level.startState, tier: 3)
            let square: OrbitCamera = Compiler.camera(scene)
            #expect(near(square.distance, 2.2 * scene.boundsRadius) && near(square.fovY, Double.pi / 3))
            #expect(square.target == scene.boundsCentre)
            // The eye stands in the south, so north is up.
            #expect(square.eye.z > 0 && near(square.eye.x, 0) && square.eye.y > 0)
            for aspect in [1.0, 1.8, 390.0 / 844.0] {
                let mine: OrbitCamera = Compiler.camera(scene, aspect: aspect)
                let shared: OrbitCamera = SphereFraming.authoredCamera(centre: scene.boundsCentre,
                                                                       radius: scene.boundsRadius, aspect: aspect)
                #expect(mine.yaw == 0 && mine.pitch == 1.1 && mine.target == shared.target)
                #expect(mine.distance == shared.distance && mine.fovY == shared.fovY)
                #expect(mine.near == shared.near && mine.far == shared.far)
            }
        }
    }

    /// SC-001, SC-002, SC-003: the 800 scenes of start and target and the 44 of the literal levels have the model's
    /// parts, counts, records, places and poses; every part is closed; every scene fits its tier with falling rows;
    /// one sphere per size holds every vertex.
    @Test func curriculumMatchesTheModel() throws {
        for category in ["parts", "counts", "records", "snapshot", "closed", "place", "shared", "bounds"] {
            Self.expectNone(category)
        }
        let rows: [GeodeLocksmithSweepRow] = Fixtures.sweep
        try #require(rows.count == 800)
        var sums: [Count] = [Count](repeating: Count(v: 0, t: 0), count: 4)
        for (n, row) in rows.enumerated() {
            let rings: Int = Fixtures.entries[n / 8].level.rings
            #expect(row.tier == n % 4 && row.detailTier == row.tier, "\(row.id) \(row.label): no step-down")
            #expect((2 * rings + 5...2 * rings + 6).contains(row.names.count), "\(row.id): \(row.names.count) parts")
            #expect((row.names.last == "fault 0") == (row.judgement != "solved"), "\(row.id) \(row.label)")
            #expect(row.names.count == 2 * rings + (row.judgement == "solved" ? 5 : 6), "\(row.id) \(row.label)")
            #expect(row.vertexCount <= Model.budgets[row.tier] && row.names.count <= 32, "\(row.id)")
            sums[row.tier] = sums[row.tier] + Count(v: row.vertexCount, t: row.triangleCount)
            if row.tier > 0 {
                #expect(row.vertexCount < rows[n - 1].vertexCount, "\(row.id) \(row.label) on row \(row.tier)")
                #expect(row.recordsText == rows[n - 1].recordsText, "\(row.id): records do not depend on the tier")
            }
            #expect(Self.near(row.centre, Vec3(0, -0.15, 0)), "\(row.id)")
            #expect(abs(row.radius - (rings == 2 ? 3.459046 : 4.457017)) < 5e-7, "\(row.id): \(row.radius)")
        }
        for size in 2...3 {
            let mine: [Double] = rows.indices.filter { Fixtures.entries[$0 / 8].level.rings == size }
                .map { rows[$0].radius }
            #expect(Set(mine).count == 1, "one sphere for \(size) rings")
        }
        #expect(sums.map(\.v) == [1_568_316, 1_262_372, 899_420, 669_020], "\(sums.map(\.v))")
        #expect(sums.map(\.t) == [820_152, 650_456, 451_976, 346_376], "\(sums.map(\.t))")
        #expect(rows.map(\.vertexCount).max() == 10_311 && rows.map(\.vertexCount).min() == 2_462)
        var counts: String = ""
        for n in stride(from: 0, to: rows.count, by: 4) {
            counts += "\(rows[n].id) \(rows[n].label)"
            for row in rows[n..<(n + 4)] { counts += " \(row.vertexCount)/\(row.triangleCount)" }
            counts += "\n"
        }
        #expect(Truth.sha(counts) == "24b8cccecc1706bc628bd42e9aa5548fc378fc42baa3a097590a0dc5d4891ca0", "counts")
        for scene in Self.known {
            let found: [GeodeLocksmithSweepRow] = (rows + Fixtures.fixtureRows).filter {
                $0.id == scene.id && $0.label == scene.label
            }
            #expect(found.map(\.vertexCount) == scene.vertices, "\(scene.id): \(found.map(\.vertexCount))")
            for row in found {
                #expect(row.names.count == scene.parts && row.line == scene.line, "\(scene.id): \(row.line)")
                #expect(row.judgement == scene.judgement, "\(scene.id): \(row.judgement)")
            }
        }
        for tier in 0...3 {
            #expect(try FamilyBudget.round3(.crystalSolids, tier: tier).maxVertices == Model.budgets[tier])
        }
        let table: [[Int]] = Detail.table.map { [$0.tier, $0.druseCrystals, $0.bevelLevel, $0.ballSegments] }
        #expect(table == [[0, 96, 2, 4], [1, 72, 1, 3], [2, 48, 0, 3], [3, 24, 0, 3]])
        #expect(Kind.allCases.map(\.rawValue) == ["geode", "druse", "seats", "shell", "crystals", "cut", "verdict",
                                                  "fault"])
        #expect(GeodeLocksmithSceneColorRole.allCases.map(\.rawValue) == Kind.allCases.map(\.rawValue))
    }

    /// FR-004: in all 200 settings the cells with "+" are the kernel's key, and on rows 0 and 3 the height of each
    /// crystal in the mesh says the same. A standing and a cleaved block have equal counts, so only heights tell them.
    @Test func standingCrystalsAreTheKey() throws {
        Self.expectNone("standing")
        try #require(Fixtures.sweep.count == 800)
        for (n, entry) in Fixtures.entries.enumerated() {
            for (k, state) in [entry.level.startState, entry.target].enumerated() {
                let row: GeodeLocksmithSweepRow = Fixtures.sweep[8 * n + 4 * k]
                var standing: [String] = []
                for line in row.recordsText.split(separator: "\n") where line.hasPrefix("crystals ") {
                    let text: Substring = line.split(separator: " ")[2]
                    for item in (text.hasSuffix("l") ? text.dropLast() : text).split(separator: ";") {
                        if item.hasSuffix("+") { standing.append(String(item.dropLast())) }
                    }
                }
                let key: [String] = GeodeLocksmithGeode.key(entry.level, state).map(\.text)
                #expect(standing.sorted() == key.sorted(), "\(row.id) \(row.label)")
            }
        }
        for tier in [0, 3] {
            var sum: GeodeLocksmithHeights = GeodeLocksmithHeights()
            for row in Fixtures.sweep where row.tier == tier {
                sum.pointedFull += row.heights.pointedFull
                sum.pointedStub += row.heights.pointedStub
                sum.blockFull += row.heights.blockFull
                sum.blockStub += row.heights.blockStub
            }
            #expect(sum.blockFull == 97 && sum.blockStub == 103, "row \(tier): \(sum)")
            #expect(sum.pointedFull > 0 && sum.pointedStub > 0, "row \(tier): \(sum)")
        }
    }

    /// FR-007, SC-004: over the 366 witness edits only the parts change whose records change; geode, druse and seats
    /// never. Two settings hold an empty key and show stubs only.
    @Test func stepsChangeOnlyTheirParts() throws {
        let steps: [GeodeLocksmithStepRow] = Fixtures.walks.flatMap(\.steps)
        let problems: [String] = Fixtures.walks.flatMap(\.problems)
        #expect(problems.isEmpty, "\(problems.count): \(problems.prefix(3))")
        #expect(steps.count == 366 && Fixtures.walks.map(\.settings).reduce(0, +) == 466)
        var tally: [Kind: Int] = [:]
        for step in steps {
            #expect(step.unexplained.isEmpty, "\(step.id) \(step.before) → \(step.after): \(step.unexplained)")
            for kind in step.changed { tally[kind, default: 0] += 1 }
        }
        #expect(tally == [.shell: 195, .crystals: 467, .cut: 171, .verdict: 104, .fault: 159], "\(tally)")
        for id in ["gl-053", "gl-080"] {
            #expect(try Self.entry(id).level.locked.contains(1) && steps.contains { $0.id == id }, "\(id): ring 2")
        }
        let empty: [(id: String, line: String, judgement: String)] = [("gl-060", "13/5/-2", "missing:-2.1"),
                                                                      ("gl-086", "334/2/-3", "missing:2.-3")]
        var found: [String] = []
        for entry in Fixtures.entries {
            for state in Fixtures.witness(entry) where Truth(entry.level, state).key.isEmpty {
                found.append("\(entry.level.id) \(Truth.line(state))")
            }
        }
        #expect(found == empty.map { "\($0.id) \($0.line)" }, "\(found)")
        for item in empty {
            let level: Level = try Self.entry(item.id).level
            let scene: Snapshot = try Compiler.compile(level, setting: Fixtures.state(item.line), tier: 3)
            #expect(scene.judgement == item.judgement, "\(item.id)")
            let count: (full: Int, stub: Int) = Self.stands(scene)
            #expect(count.full == 0 && count.stub == level.crystalQ.count, "\(item.id): \(count)")
            for ring in 0..<level.rings {
                let mesh: Mesh = try #require(Fixtures.part(scene, .crystals, ring)).mesh
                #expect(Self.near(mesh.positions.map(\.y).max() ?? 0, 0.125), "\(item.id): stubs only")
            }
        }
    }

    /// The gaps of contract §7: name and bound, the model's value less 0.001. For the core marks the contract says
    /// 1.785, which is the disc's gap (1.786); the triangle of `missing` comes nearer, 1.766 in the model too.
    static let gaps: [(name: String, bound: Double)] = [
        ("ridge to seat", 0.022), ("ridge to excess star", 0.017), ("ridge to stud", 0.030),
        ("ridge to core marks", 0.047), ("ridge to end triangle", 0.029), ("ridge to crystal", 0.147),
        ("end triangle to seat", 0.004), ("end triangle to excess star", 0.128), ("end triangle to crystal", 0.140),
        ("end triangle to stud", 0.186), ("end triangle to core marks", 1.765), ("seat to stud", 0.104),
        ("seat to seat", 0.119), ("crystal to its seat", 0.019), ("fault triangle to ridge", 0.167),
        ("fault triangle to end triangle", 0.193),
    ]

    /// A footprint with the cell it stands on.
    struct Placed: Sendable {
        /// The cell.
        let cell: HexCell
        /// The footprint.
        let print: Footprint
    }

    /// The footprints of all fixed things of a geode of `rings` rings, by the names of `gaps`.
    static func fixedPrints(rings: Int) throws -> (seats: [Placed], studs: [Placed], crystals: [Placed],
                                                   stars: [Placed], triangles: [Placed], core: [Footprint]) {
        let level: Level = try Fixtures.full(rings: rings)
        let cells: [HexCell] = Model.cells(rings: rings)
        let mesh: Mesh = try Compiler.seatsMesh(level)
        let runs: [Taker.Run] = Taker.runs(Model.seats(cells))
        let seats: [Placed] = cells.indices.map { Placed(cell: cells[$0], print: Footprint(mesh, runs[$0])) }
        var studs: [Placed] = []
        for ring in 0..<rings {
            for turn in 0..<6 {
                for (locked, row) in [(true, 0), (false, 0), (false, 3)] {
                    let shell: Mesh = try Compiler.shellMesh(ring: ring, turn: turn, locked: locked,
                                                             detail: Detail.table[row])
                    let runs: [Taker.Run] = Taker.runs(Model.shell(ring: ring, turn: turn, locked: locked, row: row))
                    studs.append(Placed(cell: HexCell(q: ring, r: turn), print: Footprint(shell, runs[1])))
                }
            }
        }
        var crystals: [Placed] = []
        // Rows 2 and 3 have no bevels, so their crystals are the widest. A block looks alike after a half-turn.
        for (locked, turn) in [(false, 0), (true, 0), (true, 1), (true, 2)] {
            for cell in cells {
                let one: Mesh = try Compiler.crystalsMesh(cells: [cell], kept: 1, turn: turn, locked: locked,
                                                          detail: Detail.table[3])
                let run: Taker.Run = (0..<one.positions.count, 0..<one.triangleCount)
                crystals.append(Placed(cell: cell, print: Footprint(one, run)))
            }
        }
        func mark(_ judgement: GeodeLocksmithJudgement, _ cell: HexCell) throws -> Placed {
            let one: Mesh = try #require(try Compiler.faultMesh(judgement))
            return Placed(cell: cell, print: Footprint(one, (0..<one.positions.count, 0..<one.triangleCount)))
        }
        let stars: [Placed] = try cells.map { try mark(.excess($0), $0) }
        let triangles: [Placed] = try cells.map { try mark(.missing($0), $0) }
        var core: [Footprint] = []
        for judgement in [GeodeLocksmithJudgement.solved, .missing(cells[0]), .excess(cells[0])] {
            let one: Mesh = try Compiler.verdictMesh(judgement)
            core.append(Footprint(one, (0..<one.positions.count, 0..<one.triangleCount)))
        }
        return (seats, studs, crystals, stars, triangles, core)
    }

    /// FR-005, C5: seen from above, at every one of the 72 cuts, nothing comes nearer than the contract's bounds; each
    /// least value lies within 0.0035 of its bound, so every pair was really measured.
    @Test func gapsAtEveryCut() throws {
        var least: [String: Double] = [:]
        func note(_ name: String, _ a: Footprint, _ b: Footprint) {
            least[name] = a.gap(b, below: least[name] ?? 9)
        }
        var cuts: [Int] = []
        for rings in 2...3 {
            let prints: (seats: [Placed], studs: [Placed], crystals: [Placed], stars: [Placed], triangles: [Placed],
                         core: [Footprint]) = try Self.fixedPrints(rings: rings)
            #expect(prints.seats.count == (rings == 2 ? 18 : 36) && prints.studs.count == 18 * rings)
            for (n, seat) in prints.seats.enumerated() {
                for other in prints.seats[..<n] { note("seat to seat", seat.print, other.print) }
                for stud in prints.studs { note("seat to stud", seat.print, stud.print) }
                for crystal in prints.crystals where crystal.cell == seat.cell {
                    note("crystal to its seat", crystal.print, seat.print)
                }
            }
            var made: Int = 0
            for normal in 0..<6 {
                for offset in -rings...rings {
                    made += 1
                    let state: State = State(turns: [], cutNormal: normal, cutOffset: offset)
                    let mesh: Mesh = try Compiler.cutMesh(rings: rings, normal: normal, offset: offset)
                    let runs: [Taker.Run] = Taker.runs(Model.cutPieces(rings: rings, normal: normal, offset: offset))
                    let ridge: Footprint = Footprint(mesh, runs[0])
                    let ends: [Footprint] = [Footprint(mesh, runs[1]), Footprint(mesh, runs[2])]
                    for seat in prints.seats { note("ridge to seat", ridge, seat.print) }
                    for star in prints.stars { note("ridge to excess star", ridge, star.print) }
                    for stud in prints.studs { note("ridge to stud", ridge, stud.print) }
                    for mark in prints.core { note("ridge to core marks", ridge, mark) }
                    for crystal in prints.crystals { note("ridge to crystal", ridge, crystal.print) }
                    for mark in prints.triangles { note("fault triangle to ridge", ridge, mark.print) }
                    for end in ends {
                        note("ridge to end triangle", ridge, end)
                        for seat in prints.seats { note("end triangle to seat", end, seat.print) }
                        // An excess crystal is always on the kept side.
                        for star in prints.stars where Truth.keeps(state, star.cell) {
                            note("end triangle to excess star", end, star.print)
                        }
                        for crystal in prints.crystals { note("end triangle to crystal", end, crystal.print) }
                        for stud in prints.studs { note("end triangle to stud", end, stud.print) }
                        for mark in prints.core { note("end triangle to core marks", end, mark) }
                        for mark in prints.triangles { note("fault triangle to end triangle", end, mark.print) }
                    }
                }
            }
            cuts.append(made)
        }
        #expect(cuts == [30, 42])
        #expect(least.count == Self.gaps.count)
        for (name, bound) in Self.gaps {
            let value: Double = try #require(least[name], "\(name) was not measured")
            #expect(value >= bound && value < bound + 0.0035, "\(name): \(value) against \(bound)")
        }
    }

    /// E1, C5: at every cut, offsets ±R included, both end triangles stand on the rim's middle line and point to the
    /// kept side; the ridge ends 0.20 before them.
    @Test func endsStayOnTheRim() throws {
        var cuts: Int = 0
        for rings in 2...3 {
            // The rim's middle line: the hexagon with its corners at R + 3/4 on the cell axes.
            let apothem: Double = (Double(rings) + 0.75) * Model.rowStep
            func hexagon(_ p: Vec3) -> Double {
                var most: Double = 0
                for k in 0..<6 {
                    let angle: Double = (Double(k) * 60 + 30) * Double.pi / 180
                    most = max(most, p.x * cos(angle) - p.z * sin(angle))
                }
                return most
            }
            for normal in 0..<6 {
                for offset in -rings...rings {
                    cuts += 1
                    let name: String = "\(rings) \(normal)/\(offset)"
                    let ends: (Vec3, Vec3) = Compiler.cutEnds(rings: rings, normal: normal, offset: offset)
                    let mesh: Mesh = try Compiler.cutMesh(rings: rings, normal: normal, offset: offset)
                    let runs: [Taker.Run] = Taker.runs(Model.cutPieces(rings: rings, normal: normal, offset: offset))
                    try #require(mesh.positions.count == runs[2].vertices.upperBound, "\(name)")
                    let rule: (a: Int, b: Int) = Truth.normals[normal]
                    // a·q + b·r of a ground place, in the lattice's own measure.
                    func value(_ p: Vec3) -> Double {
                        let r: Double = -p.z / Model.rowStep
                        return Double(rule.a) * (p.x - r / 2) + Double(rule.b) * r
                    }
                    for (n, end) in [ends.0, ends.1].enumerated() {
                        #expect(Self.near(end.y, 0) && Self.near(hexagon(end), apothem), "\(name): end \(n) at \(end)")
                        #expect(Self.near(value(end), Double(offset) + 0.5), "\(name): on the cut")
                        let corners: [Vec3] = Array(mesh.positions[runs[n + 1].vertices])
                        let tip: Vec3 = try #require(corners.min { value($0) < value($1) })
                        // 0.26 across the cut are 0.26 ÷ (√3/2) of the rule's measure.
                        #expect(Self.near(value(tip), Double(offset) + 0.5 - 0.26 / Model.rowStep), "\(name): tip \(n)")
                        let ground: Vec3 = Vec3(tip.x - end.x, 0, tip.z - end.z)
                        #expect(Self.near(ground.length, 0.26), "\(name): tip \(n) lies straight before the middle")
                        let heights: [Double] = corners.map(\.y)
                        #expect(Self.near(heights.min() ?? 0, 0.105) && Self.near(heights.max() ?? 0, 0.19), "\(name)")
                    }
                    let along: Vec3 = (ends.0 - ends.1) / (ends.0 - ends.1).length
                    let ridge: ArraySlice<Vec3> = mesh.positions[runs[0].vertices]
                    let reach: Double = ridge.map { abs(($0 - ends.0).dot(along)) }.min() ?? 0
                    #expect(Self.near(reach, 0.20), "\(name): the ridge ends \(reach) before the triangle")
                }
            }
        }
        #expect(cuts == 72)
    }

    /// The spec's three wrong scenes: each is built here and differs from the compiled one.
    @Test func counterexamples() throws {
        try #require(Fixtures.entries.count == 100)
        var covered: Int = 0
        var both: Int = 0
        var same: Int = 0
        for entry in Fixtures.entries {
            let path: [State] = Fixtures.witness(entry)
            let truths: [Truth] = path.map { Truth(entry.level, $0) }
            for truth in truths.dropLast() {
                let placed: [HexCell] = truth.placed.flatMap { $0 }
                if truth.target.allSatisfy({ placed.contains($0) }) { covered += 1 }
            }
            let missing: Bool = truths[0].target.contains { !truths[0].key.contains($0) }
            let excess: Bool = truths[0].key.contains { !truths[0].target.contains($0) }
            if missing && excess { both += 1 }
            for n in truths.indices.dropFirst() where truths[n].key == truths[n - 1].key { same += 1 }
        }
        #expect(covered == 20 && both == 91 && same == 16, "\(covered), \(both), \(same)")

        // 1: every wanted cell of gl-015 holds a crystal, but 2.-1 is beyond the cut and shows a stub.
        let first: Entry = try Self.entry("gl-015")
        let one: Snapshot = try Compiler.compile(first.level, setting: first.level.startState, tier: 3)
        #expect(Truth.line(one.setting) == "21/5/0" && one.judgement == "missing:2.-1")
        let row: String = try #require(Fixtures.part(one, .crystals, 1)).records
        #expect(row.split(separator: ";").contains("2.-1-"), "\(row)")
        let crystals: (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) = try Self.opened(one, first.level, .crystals, 1)
        let placed: [HexCell] = Truth(first.level, one.setting).placed[1]
        let at: Int = try #require(placed.firstIndex(of: HexCell(q: 2, r: -1)))
        #expect(Self.near(crystals.mesh.positions[crystals.runs[at].vertices].map(\.y).max() ?? 0, 0.125))
        let locked: Bool = first.level.locked.contains(1)
        let everything: Mesh = try Compiler.crystalsMesh(cells: placed, kept: (1 << placed.count) - 1, turn: 1,
                                                         locked: locked, detail: Detail.table[3])
        #expect(everything != crystals.mesh, "a scene that stands every crystal up is another scene")
        let seats: String = try #require(Fixtures.part(one, .seats)).records
        #expect(seats.split(separator: ";").contains("2.-1"), "the hexagon around the stub is there")

        // 2: gl-001 misses 1.0 and shows the unwanted 0.1 as well.
        let second: Entry = try Self.entry("gl-001")
        let two: Snapshot = try Compiler.compile(second.level, setting: second.level.startState, tier: 3)
        #expect(Truth.line(two.setting) == "30/5/0" && two.judgement == "missing:1.0")
        let inner: String = try #require(Fixtures.part(two, .crystals, 0)).records
        #expect(inner.split(separator: ";").contains("0.1+"), "\(inner)")
        let wanted: String = try #require(Fixtures.part(two, .seats)).records
        #expect(!wanted.split(separator: ";").contains("0.1"), "\(wanted)")

        // 3: the first edit of gl-002 moves the ridge although the key stays.
        let third: Entry = try Self.entry("gl-002")
        let path: [State] = Fixtures.witness(third)
        #expect(path.prefix(2).map { Truth.line($0) } == ["51/4/2", "51/4/1"])
        let cache: Cache = Cache(level: third.level)
        let before: Snapshot = try cache.snapshot(setting: path[0], tier: 3)
        let after: Snapshot = try cache.snapshot(setting: path[1], tier: 3)
        #expect(Truth(third.level, path[0]).key == Truth(third.level, path[1]).key)
        #expect(Truth.list(Truth(third.level, path[1]).key) == "1.-2;-1.0;-2.1;0.1;0.2")
        #expect(before.judgement == "missing:2.-1" && after.judgement == "missing:2.-1")
        #expect(Fixtures.step("gl-002", before, after).changed == [.cut])
    }

    // MARK: T-R03G2504-014 — readability (US1)

    /// The names of `readabilityFloors` with the model's least values on rows 0 and 3 and the floors (plan
    /// §Readability).
    static let floors: [(name: String, model: [Int], floor: Int)] = [
        ("standing", [113, 116], 90), ("stub", [58, 72], 45), ("seat", [65, 65], 50), ("verdict", [88, 88], 70),
        ("fault", [35, 35], 28), ("ridge", [136, 136], 100), ("end", [36, 36], 28), ("stud", [9, 8], 6),
    ]

    /// Per name the least pixels of one piece in a 256 × 256 frame under the authored camera, each end triangle on its
    /// own. Drawn are the rim, seats, shells, crystals, cut, verdict and fault (contract §7).
    static func visible(_ level: Level, _ state: State, _ truth: Truth, _ label: String,
                        _ scene: Snapshot) -> [String: GeodeLocksmithArea] {
        let place: String = "\(level.id) \(label)"
        let unread: [String: GeodeLocksmithArea] = ["standing": GeodeLocksmithArea(pixels: -1, place: place)]
        let expected: [GeodeLocksmithExpectedPart] = Model.parts(level, state, truth, row: scene.detailTier)
        guard expected.count == scene.parts.count else { return unread }
        var meshes: [Mesh] = []
        var names: [[String]] = []
        var owners: [[Int]] = []
        for (part, want) in zip(scene.parts, expected) {
            guard part.mesh.positions.count == want.count.v, part.mesh.triangleCount == want.count.t else {
                return unread
            }
            switch part.kind {
            case .geode:
                guard let rim = Self.piece(part.mesh, vertices: 72..<216, triangles: 40..<112) else { return unread }
                meshes.append(rim)
                names.append([""])
                owners.append([Int](repeating: 0, count: 72))
            case .druse: continue
            case .seats, .shell, .crystals, .cut, .verdict, .fault:
                var words: [String] = []
                var owner: [Int] = []
                for (n, piece) in want.pieces.enumerated() {
                    switch piece.role {
                    case .band, .floor, .core, .rim, .crust, .druse: words.append("")
                    case .endPlus, .endMinus: words.append("end")
                    case .seat, .stud, .standing, .stub, .ridge, .verdict, .fault: words.append(piece.role.rawValue)
                    }
                    owner += [Int](repeating: n, count: piece.count.t)
                }
                meshes.append(part.mesh)
                names.append(words)
                owners.append(owner)
            }
        }
        let seen: (meshes: [Int], triangles: [Int]) = ProjectedCoverage.nearest(
            meshes, viewProjection: Compiler.camera(scene).viewProjection(aspect: 1), size: 256)
        var pixels: [[Int]] = names.map { [Int](repeating: 0, count: $0.count) }
        for p in seen.meshes.indices where seen.meshes[p] >= 0 {
            pixels[seen.meshes[p]][owners[seen.meshes[p]][seen.triangles[p]]] += 1
        }
        var least: [String: GeodeLocksmithArea] = [:]
        for m in names.indices {
            for n in names[m].indices where !names[m][n].isEmpty {
                if let known = least[names[m][n]], known.pixels <= pixels[m][n] { continue }
                least[names[m][n]] = GeodeLocksmithArea(pixels: pixels[m][n], place: place)
            }
        }
        return least
    }

    /// The mesh of one piece, or nil when its triangles use other vertices.
    static func piece(_ mesh: Mesh, vertices: Range<Int>, triangles: Range<Int>) -> Mesh? {
        var one: Mesh = mesh
        one.positions = Array(mesh.positions[vertices])
        one.normals = Array(mesh.normals[vertices])
        one.uvs = mesh.uvs.count == mesh.positions.count ? Array(mesh.uvs[vertices]) : []
        var indices: [UInt32] = []
        for i in (3 * triangles.lowerBound)..<(3 * triangles.upperBound) {
            guard vertices.contains(Int(mesh.indices[i])) else { return nil }
            indices.append(mesh.indices[i] - UInt32(vertices.lowerBound))
        }
        one.indices = indices
        return one
    }

    /// SC-006: 200 settings on rows 0 and 3 against the floors. Prints every least value.
    @Test func readabilityFloors() throws {
        var pictures: Int = 0
        for walk in Fixtures.walks { pictures += walk.pictures }
        #expect(pictures == 400)
        for (column, tier) in [0, 3].enumerated() {
            var least: [String: GeodeLocksmithArea] = [:]
            for walk in Fixtures.walks {
                for (name, area) in walk.areas[column] {
                    if let known = least[name], known.pixels <= area.pixels { continue }
                    least[name] = area
                }
            }
            for (name, model, floor) in Self.floors {
                let area: GeodeLocksmithArea = try #require(least[name], "\(name) was never seen")
                print("PROBE readability row=\(tier) \(name) least=\(area.pixels) model=\(model[column])")
                #expect(area.pixels >= floor, "\(name) on row \(tier): \(area.pixels) below \(floor) at \(area.place)")
            }
        }
    }

    // MARK: T-R03G2504-015 — bounded geometry (US2)

    /// FR-008, US2-2, E7: gl-088's target under smaller budgets keeps all its parts on the first row that fits and is
    /// refused when row 3 does not fit.
    @Test func stepDownAndRefusal() throws {
        let entry: Entry = try Self.entry("gl-088")
        let cache: Cache = Cache(level: entry.level)
        let truth: Truth = Truth(entry.level, entry.target)
        let names: [String] = Model.parts(entry.level, entry.target, truth, row: 0).map(\.name)
        let cases: [(budget: Int, row: Int, vertices: Int)] = [
            (10_311, 0, 10_311), (9_000, 1, 8_499), (7_000, 2, 6_099), (5_000, 3, 4_947), (4_947, 3, 4_947),
        ]
        for item in cases {
            let budget: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: 1_000,
                                                        maxDrawCalls: 32, maxVertices: item.budget)
            let scene: Snapshot = try cache.snapshot(setting: entry.target, tier: 0, budget: budget)
            #expect(scene.tier == 0 && scene.detailTier == item.row, "\(item.budget): row \(scene.detailTier)")
            #expect(scene.vertexCount == item.vertices, "\(item.budget): \(scene.vertexCount)")
            let kept: [String] = scene.parts.map { "\(Model.word($0.kind)) \($0.index)" }
            #expect(kept == names, "\(item.budget): no part is dropped")
            let plain: Snapshot = try cache.snapshot(setting: entry.target, tier: item.row)
            #expect(scene.parts == plain.parts && scene.recordsText == plain.recordsText, "\(item.budget)")
        }
        for limit in [4_946, 4_800] {
            let small: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: 1_000,
                                                       maxDrawCalls: 32, maxVertices: limit)
            var refused: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(setting: entry.target, tier: 0, budget: small)
            } catch {
                refused = error
            }
            #expect(refused == .budget(tier: 0, vertices: 4_947), "\(limit): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g25.scene")
        }
        let few: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 2, maxInstances: 1_000,
                                                 maxDrawCalls: 32, maxVertices: 5_000)
        #expect(try cache.snapshot(setting: entry.target, tier: 2, budget: few).detailTier == 3)
    }

    /// E6, US2-3: 36 crystals over 36 wanted cells. The first two settings also keep the floors on rows 0 and 3.
    @Test func denseGeode() throws {
        let level: Level = try Fixtures.full(rings: 3)
        #expect(level.crystalQ.count == 36 && level.targetQ.count == 36 && level.locked.isEmpty)
        #expect(level.startState.line == "000/2/0")
        let cases: [(line: String, full: Int, parts: Int, fine: Count, coarse: Count, judgement: String)] = [
            ("000/2/0", 21, 12, Count(v: 16_023, t: 8_730), Count(v: 8_883, t: 4_506), "missing:-3.1"),
            ("000/0/3", 36, 11, Count(v: 16_959, t: 9_328), Count(v: 9_099, t: 4_564), "solved"),
        ]
        let cache: Cache = Cache(level: level)
        for item in cases {
            let state: State = Fixtures.state(item.line)
            let truth: Truth = Truth(level, state)
            for (tier, wanted) in [(0, item.fine), (3, item.coarse)] {
                let scene: Snapshot = try cache.snapshot(setting: state, tier: tier)
                let name: String = "\(item.line) on row \(tier)"
                #expect(scene.detailTier == tier && scene.parts.count == item.parts, "\(name)")
                let triangles: Int = scene.parts.map(\.mesh.triangleCount).reduce(0, +)
                #expect(scene.vertexCount == wanted.v && triangles == wanted.t, "\(name): \(scene.vertexCount)")
                #expect(scene.judgement == item.judgement && truth.physical == item.judgement, "\(name)")
                let count: (full: Int, stub: Int) = Self.stands(scene)
                #expect(count.full == item.full && count.stub == 36 - item.full, "\(name): \(count)")
                #expect(scene.recordsText == Model.recordsText(Model.parts(level, state, truth, row: tier), truth))
                let areas: [String: GeodeLocksmithArea] = Self.visible(level, state, truth, item.line, scene)
                let rows: [(name: String, floor: Int)] = item.full == 36 ? [("standing", 90), ("seat", 50)]
                    : [("standing", 90), ("stub", 45), ("seat", 50)]
                for (shape, floor) in rows {
                    let pixels: Int = areas[shape]?.pixels ?? -1
                    print("PROBE readability dense \(item.line) row=\(tier) \(shape) least=\(pixels)")
                    #expect(pixels >= floor, "\(name): \(shape) \(pixels) below \(floor)")
                }
                #expect((areas["stub"] == nil) == (item.full == 36), "\(name)")
            }
        }
        // Ring 1 looks alike after its turn; only its stud tells.
        let before: Snapshot = try cache.snapshot(setting: Fixtures.state("000/2/0"), tier: 3)
        let after: Snapshot = try cache.snapshot(setting: Fixtures.state("100/2/0"), tier: 3)
        for ring in 0..<3 {
            #expect(Fixtures.part(before, .crystals, ring) == Fixtures.part(after, .crystals, ring), "ring \(ring)")
        }
        #expect(Fixtures.step("dense", before, after).changed == [.shell])
        let studs: [Vec3] = try [before, after].map { scene in
            let shell: (mesh: Mesh, pieces: [Piece], runs: [Taker.Run]) = try Self.opened(scene, level, .shell)
            return Self.middle(shell.mesh, shell.runs[1])
        }
        #expect((studs[0] - studs[1]).length > 0.5, "the stud moved: \(studs)")
        #expect(before.recordsDigest != after.recordsDigest)
    }

    // MARK: T-R03G2504-017 — well-formed meshes (US3)

    /// FR-009, SC-003: every piece of contract §2.5 through the seams on four rows: vertices, triangles, merge order,
    /// the first vertex of each piece as the sum of the counts before it; no shared position; no boundary edge.
    @Test func piecesMatchTheTable() throws {
        // The document's ranges of the rim, from which the readability test cuts it out.
        let geode: [Taker.Run] = Taker.runs(Model.geode(rings: 2))
        #expect(geode.map(\.vertices) == [0..<36, 36..<72, 72..<216, 216..<360])
        #expect(geode.map(\.triangles) == [0..<20, 20..<40, 40..<112, 112..<184])
        #expect(Model.cutPieces(rings: 2, normal: 0, offset: 0).map(\.count)
            == [Count(v: 24, t: 12), Count(v: 18, t: 8), Count(v: 18, t: 8)])
        #expect(["solved", "missing:1.0", "excess:1.0"].map { Model.verdict($0).count }
            == [Count(v: 72, t: 44), Count(v: 18, t: 8), Count(v: 72, t: 44)])
        var made: Int = 0
        func check(_ name: String, _ mesh: Mesh, _ pieces: [Piece]) {
            made += 1
            #expect(Taker.openProblem(mesh) == nil, "\(name): \(Taker.openProblem(mesh) ?? "")")
            let found: [String] = Taker.problems(mesh, pieces)
            #expect(found.isEmpty, "\(name): \(found.prefix(2))")
            if found.isEmpty { #expect(!Taker.sharesPosition(mesh, Taker.runs(pieces)), "\(name): shared position") }
        }
        for rings in 2...3 {
            check("geode \(rings)", try Compiler.geodeMesh(rings: rings), Model.geode(rings: rings))
            let cells: [HexCell] = Model.cells(rings: rings)
            check("seats \(rings)", try Compiler.seatsMesh(try Fixtures.full(rings: rings)), Model.seats(cells))
            for normal in 0..<6 {
                for offset in -rings...rings {
                    check("cut \(rings) \(normal)/\(offset)",
                          try Compiler.cutMesh(rings: rings, normal: normal, offset: offset),
                          Model.cutPieces(rings: rings, normal: normal, offset: offset))
                }
            }
        }
        let outer: [HexCell] = Model.cells(rings: 3).filter { Truth.ring($0) == 3 }
        #expect(outer.count == 18)
        for row in 0...3 {
            let detail: Detail = Detail.table[row]
            for rings in 2...3 {
                let druse: [Piece] = Model.druse(rings: rings, row: row)
                #expect(druse.count == Model.rows[row].druse && druse.allSatisfy { $0.count == Count(v: 48, t: 22) })
                check("druse \(rings) \(row)", try Compiler.druseMesh(rings: rings, detail: detail), druse)
            }
            for locked in [false, true] {
                for ring in 0..<3 {
                    for turn in 0..<6 {
                        check("shell \(ring) \(turn) \(locked) \(row)",
                              try Compiler.shellMesh(ring: ring, turn: turn, locked: locked, detail: detail),
                              Model.shell(ring: ring, turn: turn, locked: locked, row: row))
                    }
                }
                // Every third crystal is a stub, so both kinds have both kinds as neighbours in the merge.
                let kept: [Bool] = outer.indices.map { $0 % 3 != 2 }
                var bits: Int = 0
                for (n, stands) in kept.enumerated() where stands { bits |= 1 << n }
                for turn in locked ? [0, 1, 2, 5] : [0, 4] {
                    let mesh: Mesh = try Compiler.crystalsMesh(cells: outer, kept: bits, turn: turn, locked: locked,
                                                               detail: detail)
                    check("crystals \(locked) \(turn) \(row)", mesh,
                          Model.crystals(outer, kept: kept, turn: turn, locked: locked, row: row))
                }
                #expect(Compiler.crystalsText(cells: outer, kept: bits, locked: locked)
                    == Model.crystalsText(outer, kept, locked: locked))
            }
        }
        #expect(Compiler.shellText(turn: 4, locked: false) == "4" && Compiler.shellText(turn: 3, locked: true) == "3l")
        let marks: [(text: String, judgement: GeodeLocksmithJudgement)] = [
            ("solved", .solved), ("missing:2.-1", .missing(HexCell(q: 2, r: -1))),
            ("excess:-3.1", .excess(HexCell(q: -3, r: 1))),
        ]
        for (text, judgement) in marks {
            check("verdict \(text)", try Compiler.verdictMesh(judgement), [Model.verdict(text)])
        }
        #expect(try Compiler.faultMesh(.solved) == nil)
        for cell in Model.cells(rings: 3) {
            for word in ["missing", "excess"] {
                let judgement: GeodeLocksmithJudgement = word == "missing" ? .missing(cell) : .excess(cell)
                let mesh: Mesh = try #require(try Compiler.faultMesh(judgement))
                check("fault \(word) \(cell.text)", mesh, [Model.fault(word, cell)])
            }
        }
        #expect(made == 2 + 2 + 72 + 4 * (2 + 36 + 6) + 3 + 72, "\(made) parts")
    }

    // MARK: T-R03G2504-019 — refusals (US4)

    /// FR-012, SC-007: each reason a caller can cause, on `compile` and on a fresh cache, which builds nothing; the
    /// first failing check of contract §4 wins; the play is unchanged.
    @Test func refusalOrder() throws {
        let small: Level = try Fixtures.fxSmall()
        let solo: Level = try Fixtures.solo()
        let locked: Level = try Fixtures.locked()
        let ok: State = small.startState
        let cases: [(level: Level, state: State, tier: Int, expected: SceneError)] = [
            (small, ok, -1, .tier(-1)),
            (small, ok, 4, .tier(4)),
            (small, Fixtures.state("5/1/1"), 0, .setting(reason: "rings")),
            (small, Fixtures.state("510/1/1"), 0, .setting(reason: "rings")),
            (small, State(turns: [], cutNormal: 1, cutOffset: 1), 0, .setting(reason: "rings")),
            (small, State(turns: [-1, 1], cutNormal: 1, cutOffset: 1), 0, .setting(reason: "turn 0")),
            (small, State(turns: [5, 6], cutNormal: 1, cutOffset: 1), 0, .setting(reason: "turn 1")),
            (small, State(turns: [5, 1], cutNormal: -1, cutOffset: 1), 0, .setting(reason: "normal")),
            (small, State(turns: [5, 1], cutNormal: 6, cutOffset: 1), 0, .setting(reason: "normal")),
            (small, State(turns: [5, 1], cutNormal: 1, cutOffset: 3), 0, .setting(reason: "offset")),
            (small, State(turns: [5, 1], cutNormal: 1, cutOffset: -3), 0, .setting(reason: "offset")),
            (small, State(turns: [5, 1], cutNormal: 1, cutOffset: Int.min), 0, .setting(reason: "offset")),
            (small, State(turns: [Int.max, 1], cutNormal: 1, cutOffset: 1), 0, .setting(reason: "turn 0")),
            (solo, Fixtures.state("10/5/-1"), 0, .setting(reason: "locked 0")),
            (locked, Fixtures.state("01/2/0"), 0, .setting(reason: "locked 1")),
            // The first failing check wins: tier, rings, turns in order, normal, offset, locks.
            (small, State(turns: [9], cutNormal: 9, cutOffset: 9), 4, .tier(4)),
            (small, State(turns: [9], cutNormal: 9, cutOffset: 9), 0, .setting(reason: "rings")),
            (small, State(turns: [9, 9], cutNormal: 9, cutOffset: 9), 0, .setting(reason: "turn 0")),
            (locked, State(turns: [0, 9], cutNormal: 9, cutOffset: 9), 0, .setting(reason: "turn 1")),
            (locked, State(turns: [0, 1], cutNormal: 9, cutOffset: 9), 0, .setting(reason: "normal")),
            (locked, State(turns: [0, 1], cutNormal: 2, cutOffset: 9), 0, .setting(reason: "offset")),
        ]
        for item in cases {
            let play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: item.level)
            let fingerprint: String = play.fingerprint
            let refused: SceneError? = Self.refusal(item.level, item.state, item.tier)
            #expect(refused == item.expected, "\(item.expected): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g25.scene")
            let cache: Cache = Cache(level: item.level)
            var cached: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(setting: item.state, tier: item.tier)
            } catch {
                cached = error
            }
            #expect(cached == item.expected, "\(item.expected): \(String(describing: cached))")
            #expect(cache.levelBuilds == 0 && cache.partBuilds == 0, "\(item.expected): nothing is built")
            #expect(play.fingerprint == fingerprint, "\(item.expected): the play is unchanged")
        }
        #expect(Self.refusal(small, ok, 3) == nil && Self.refusal(locked, locked.startState, 3) == nil)
        for error in [SceneError.budget(tier: 0, vertices: 1), .mesh(part: "cut 0", reason: "open")] {
            #expect(error.reasonCode == "r3-g25.scene")
        }
    }

    /// FR-012: over the 550 settings of contract §4 `boardReason` is nil exactly where the kernel has a board, and
    /// names the first failing check.
    @Test func refusalPopulation() throws {
        try #require(Fixtures.entries.count == 100)
        let levels: [Level] = try Fixtures.all() + Fixtures.pinnedIndices.map { Fixtures.entries[$0].level }
        #expect(levels.filter { $0.rings == 2 }.count == 11 && levels.count == 15)
        var tally: [String: Int] = [:]
        var tried: Int = 0
        for level in levels {
            let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: level)
            let settings: [State] = Fixtures.settings(level)
            #expect(settings.count == (level.rings == 2 ? 34 : 44), "\(level.id)")
            for state in settings {
                tried += 1
                let reason: String? = Compiler.boardReason(level, state)
                #expect((reason == nil) == puzzle.isBoard(state), "\(level.id) \(state)")
                #expect(reason == Truth.boardReason(level, state), "\(level.id) \(state)")
                tally[String((reason ?? "board").prefix { $0 != " " }), default: 0] += 1
            }
        }
        #expect(tried == 550)
        #expect(tally == ["board": 382, "rings": 30, "turn": 68, "normal": 30, "offset": 30, "locked": 10], "\(tally)")
    }

    // MARK: T-R03G2504-021 — records, cache, replay and the play (US4)

    /// SC-004: the records of the 200 settings and of fx-small's solution are the model's. No mesh digest is read, so
    /// this holds in release builds too.
    @Test func recordsDigestOfTheCurriculum() throws {
        try #require(Fixtures.entries.count == 100)
        // Tier 3 only: `curriculumMatchesTheModel` shows that records do not depend on the tier.
        let texts: [String] = Fixtures.sweep.filter { $0.tier == 3 }.map(\.recordsText)
        #expect(texts.count == 200 && !texts.contains(""))
        #expect(Truth.sha(texts.joined()) == "81412dcf96f5a3323b0c1d377e50b91162dbc9d22896534daf8ab4ea91bcbcf6")
        let small: Snapshot = try Compiler.compile(try Fixtures.fxSmall(), setting: Fixtures.solution, tier: 3)
        #expect(small.recordsDigest == "cb7c26555619851ac32972a18034259d7d81b942fadcc72b9e1201365aae11a4")
        let lines: [Substring] = small.recordsText.split(separator: "\n")
        #expect(lines.map { $0.prefix { $0 != " " } } == ["geode", "druse", "seats", "shell", "shell", "crystals",
                                                          "crystals", "cut", "verdict", "readout", "judgement"])
        #expect(lines.last == "judgement solved")
        #expect(lines[9] == "readout c28f5afb0eb0482150ce7ad7a7349ab590f57436c3ea3aaf000cb3eb98a01c34")
    }

    /// US4-1: the witnesses of the five pinned levels, 23 settings on tier 3, compiled twice and equal; each ends
    /// solved. The kernel's play reaches the same settings.
    @Test func replayTwice() throws {
        let replays: [[(first: Snapshot, second: Snapshot)]] = Fixtures.replays
        try #require(replays.count == 5)
        var settings: Int = 0
        for replay in replays { settings += replay.count }
        #expect(settings == 23)
        for (n, replay) in replays.enumerated() {
            let entry: Entry = Fixtures.entries[Fixtures.pinnedIndices[n]]
            var play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: entry.level)
            var tick: Int = 0
            for (k, pair) in replay.enumerated() {
                #expect(pair.first == pair.second && pair.first.digest == pair.second.digest, "\(entry.level.id) \(k)")
                #expect(pair.first.setting == play.state, "\(entry.level.id) \(k): the play is here too")
                guard k < entry.moves.count else { continue }
                tick += 1
                if case .failure(let rejected) = play.apply(Self.action(entry.moves[k], tick: tick)) {
                    Issue.record("\(entry.level.id) \(k): \(rejected.reason)")
                }
            }
            let last: Snapshot = try #require(replay.last).first
            #expect(last.verdict == "solved" && last.judgement == "solved" && Fixtures.part(last, .fault) == nil)
            #expect(Set(replay.map(\.first.recordsDigest)).count == replay.count, "one digest per setting")
        }
    }

    /// An edit as an action of the play; rings are called "g1" … "g3".
    static func action(_ edit: GeodeLocksmithEdit, tick: Int) -> GeodeLocksmithAction {
        switch edit {
        case let .turnRing(ring, step): return .turnRing(ring: "g\(ring + 1)", step: step, tick: tick)
        case let .turnCut(step): return .turnCut(step: step, tick: tick)
        case let .shiftCut(step): return .shiftCut(step: step, tick: tick)
        }
    }

    /// FR-010, SC-004: a cached snapshot equals a fresh one; `levelBuilds` counts rows, `partBuilds` keys: 1,408 on one
    /// row for the 100 witnesses, at most 24 for one level and 84 on four rows.
    @Test func cacheEqualsFreshAndCounts() throws {
        let walks: [GeodeLocksmithLevelWalk] = Fixtures.walks
        try #require(walks.count == 100 && Fixtures.replays.count == 5)
        for walk in walks {
            #expect(walk.witnessBuilds == walk.witnessKeys, "\(walk.id): \(walk.witnessBuilds) of \(walk.witnessKeys)")
            #expect(walk.allBuilds == walk.allKeys, "\(walk.id): \(walk.allBuilds) of \(walk.allKeys)")
            #expect(walk.levelBuilds == [1, 4], "\(walk.id): \(walk.levelBuilds)")
        }
        #expect(walks.map(\.witnessBuilds).reduce(0, +) == 1_408 && walks.map(\.witnessBuilds).max() == 24)
        #expect(walks.first { $0.id == "gl-093" }?.witnessBuilds == 24)
        // Cached against fresh: the 23 replayed settings there and back again through one cache per level.
        for (n, replay) in Fixtures.replays.enumerated() {
            let cache: Cache = Cache(level: Fixtures.entries[Fixtures.pinnedIndices[n]].level)
            for pair in replay + replay.reversed() {
                let scene: Snapshot = try cache.snapshot(setting: pair.first.setting, tier: 3)
                #expect(scene == pair.first, "\(Truth.line(scene.setting))")
            }
            #expect(cache.partBuilds == walks[Fixtures.pinnedIndices[n]].witnessKeys && cache.levelBuilds == 1)
        }
        // Four rows: the whole curriculum in the model, the fullest level in the source.
        var most: (count: Int, index: Int) = (0, 0)
        var sum: Int = 0
        for (index, entry) in Fixtures.entries.enumerated() {
            let count: Int = Model.keys(entry.level, Fixtures.witness(entry), rows: [0, 1, 2, 3]).count
            sum += count
            if count > most.count { most = (count, index) }
        }
        #expect(sum == 4_819 && most.count == 84, "\(sum), \(most)")
        let full: Entry = Fixtures.entries[most.index]
        let cache: Cache = Cache(level: full.level)
        for _ in 0..<2 {
            for tier in 0...3 {
                for state in Fixtures.witness(full) { _ = try cache.snapshot(setting: state, tier: tier) }
            }
            #expect(cache.partBuilds == 84 && cache.levelBuilds == 4, "\(full.level.id): nothing is evicted")
        }
        try Self.checkKeys()
    }

    /// The packed key of contract §5: its formula, and no two parts of one level share one.
    static func checkKeys() throws {
        func packed(_ row: Int, _ code: Int, _ ring: Int, _ turn: Int, _ mask: Int) -> UInt64 {
            UInt64(((((row * 3 + code) * 3 + ring) * 6 + turn) << 18) | mask)
        }
        let most: Int = (1 << 18) - 1
        #expect(Cache.partKey(row: 3, kind: .crystals, ring: 2, turn: 5, mask: most) == packed(3, 1, 2, 5, most))
        #expect(Cache.partKey(row: 2, kind: .shell, ring: 1, turn: 4, mask: 0) == packed(2, 0, 1, 4, 0))
        #expect(Cache.partKey(row: 0, kind: .cut, ring: 0, turn: 5, mask: 6) == packed(0, 2, 0, 5, 6))
        var keys: Set<UInt64> = []
        var count: Int = 0
        for row in 0...3 {
            for ring in 0..<3 {
                for turn in 0..<6 {
                    keys.insert(Cache.partKey(row: row, kind: .shell, ring: ring, turn: turn, mask: 0))
                    count += 1
                    for mask in [0, 1, 5, 1 << 17, most] {
                        keys.insert(Cache.partKey(row: row, kind: .crystals, ring: ring, turn: turn, mask: mask))
                        count += 1
                    }
                }
            }
        }
        for normal in 0..<6 {
            for mask in 0...6 {
                keys.insert(Cache.partKey(row: 0, kind: .cut, ring: 0, turn: normal, mask: mask))
                count += 1
            }
        }
        #expect(keys.count == count && count == 474)
    }

    /// FR-010: with room for two parts every part is built again when it is asked for again, and equals the first.
    @Test func evictionRebuildsEqual() throws {
        let level: Level = try Fixtures.fxSmall()
        let small: Cache = Cache(level: level, partCap: 2)
        let large: Cache = Cache(level: level)
        // Turn both rings one step on and one back, so that every keyed part of the first setting comes again.
        let path: [State] = ["51/1/1", "52/1/1", "51/1/1", "51/2/1", "51/1/1"].map { Fixtures.state($0) }
        for state in path {
            let scene: Snapshot = try small.snapshot(setting: state, tier: 3)
            #expect(scene == (try large.snapshot(setting: state, tier: 3)), "\(Truth.line(state))")
        }
        // Two shells, two rows of crystals and the cut: five keyed parts in two places, so nothing is ever found.
        #expect(small.partBuilds == 5 * path.count, "\(small.partBuilds)")
        #expect(large.partBuilds == Model.keys(level, path, rows: [3]).count, "\(large.partBuilds)")
        #expect(large.partBuilds < small.partBuilds && small.levelBuilds == 1 && large.levelBuilds == 1)
    }

    /// E9: a certified-impossible level compiles; only the last line says so, verdict and fault stay physical.
    @Test func impossibleLevelsStayPhysical() throws {
        for level in [try Fixtures.cxMass(), try Fixtures.cxShape(), try Fixtures.cxCleave()] {
            let scene: Snapshot = try Compiler.compile(level, setting: level.startState, tier: 3)
            let truth: Truth = Truth(level, level.startState)
            #expect(scene.judgement == "impossible" && scene.recordsText.hasSuffix("\njudgement impossible\n"))
            #expect(scene.verdict == truth.physical && truth.physical.hasPrefix("missing:"), "\(level.id)")
            let word: String = String(truth.physical.prefix { $0 != ":" })
            #expect(Fixtures.part(scene, .verdict)?.records == word, "\(level.id)")
            #expect(Fixtures.part(scene, .fault)?.records == truth.physical, "\(level.id)")
        }
    }

    /// US4-2, SC-007: compiling reads the play's setting and leaves its fingerprint alone, in the middle of a play.
    @Test func compilingLeavesThePlayStateAlone() throws {
        let entry: Entry = try Self.entry("gl-001")
        var play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: entry.level)
        let cache: Cache = Cache(level: entry.level)
        var prints: Set<String> = []
        for (n, move) in entry.moves.enumerated() {
            let before: String = play.fingerprint
            let scene: Snapshot = try cache.snapshot(setting: play.state, tier: 3)
            _ = Compiler.camera(scene)
            _ = scene.digest
            #expect(play.fingerprint == before && scene.setting == play.state, "edit \(n)")
            #expect(scene.fingerprint == play.level.fingerprint)
            prints.insert(before)
            if case .failure(let rejected) = play.apply(Self.action(move, tick: n + 1)) {
                Issue.record("edit \(n): \(rejected.reason)")
            }
        }
        #expect(play.state == entry.target && prints.count == entry.moves.count)
    }

    // MARK: T-R03G2504-023 — the pins and the compile time (US4)

    /// SC-005: the five targets on tier 0: the digest is contract §3's, equal on a second compile and equal to its pin
    /// once recorded. Prints `PROBE scene-digest <id> <hex>`.
    @Test func pinnedDigestsMatch() throws {
        for index in Fixtures.pinnedIndices {
            let id: String = String(format: "gl-%03d", index + 1)
            let entry: Entry = try Self.entry(id)
            let scene: Snapshot = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = scene.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(try Compiler.compile(entry.level, setting: entry.target, tier: 0) == scene, "\(id)")
            var text: String = "gl-scene 1\n0 0\n"
            for part in scene.parts {
                text += "\(Model.word(part.kind)) \(part.index) \(part.mesh.digest) \(part.records)\n"
            }
            text += "readout \(scene.readout)\njudgement \(scene.judgement)\n"
            #expect(digest == Truth.sha(text), "\(id): contract §3's definition")
            let pin: String = Self.pinnedDigests[id] ?? "missing"
            #expect(pin != "missing", "\(id): no pin")
            #if DEBUG   // the optimiser may change last bits of a mesh, so a mesh digest is a debug value
            if pin != "RECORD" { #expect(digest == pin, "\(id): pinned scene digest") }
            #endif
        }
    }

    /// SC-008: prints the fastest of three compiles of gl-088's target on tier 0 as `PROBE compile-ms <value>`; the
    /// lead reads a release run against 50 ms. No time is asserted.
    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try Self.entry("gl-088")
        var least: Double = Double.infinity
        let clock: ContinuousClock = ContinuousClock()
        for _ in 0..<3 {
            var vertices: Int = 0
            let time: Duration = try clock.measure {
                vertices = try Compiler.compile(entry.level, setting: entry.target, tier: 0).vertexCount
            }
            #expect(vertices == 10_311)
            least = min(least, Double(time.components.seconds) * 1e3 + Double(time.components.attoseconds) / 1e15)
        }
        print("PROBE compile-ms \(String(format: "%.1f", least))")
    }
}

// Reasons that cannot fire on valid input (spec, the section of that name) and the test of each argument:
//
//  `budget` on tiers 0 … 3                      curriculumMatchesTheModel, denseGeode; the probe's rules bound
//  the exact solid refuses                      solidsKeepEveryFace (at most 30 cuts, no face removed)
//  `framed` refuses                             piecesMatchTheTable, placementFollowsTheLayout (every turn)
//  `sectorRing`, `flatPrism`, `polar` or
//  `glyphShape` refuses                         piecesMatchTheTable (every radius and depth of the contract)
//  `beads` refuses                              piecesMatchTheTable (every ring, turn, lock and row)
//  an empty crystals or seats part              curriculumMatchesTheModel, stepsChangeOnlyTheirParts (stubs only)
//  `merged` over its budget                     piecesMatchTheTable (36 seats, 5,184 vertices)
//  cache eviction during a witness replay       cacheEqualsFreshAndCounts (84 builds; a second pass adds none)
