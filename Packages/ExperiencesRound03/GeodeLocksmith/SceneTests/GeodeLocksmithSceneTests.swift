// GeodeLocksmithSceneTests — feature R03-G25-04 T-R03G2504-007 (agent B) (FR-R03G2504-004 and 009; SC-R03G2504-003;
// contracts/scene.md §2.2 and §7). First version: the three tests that need no placed part. The levels, the rules and
// the model are in GeodeLocksmithSceneFixtures.swift. Expected numbers are the documents', never the Swift output.
import Foundation
import GeodeLocksmithCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import GeodeLocksmithScene

/// The scene compiler of Geode Locksmith against the contract and an independent model.
@Suite struct GeodeLocksmithSceneTests {
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Fixtures = GeodeLocksmithSceneFixtures
    typealias Model = GeodeLocksmithSceneModel
    typealias Truth = GeodeLocksmithSceneTruth
    typealias Crystals = GeodeLocksmithSceneCrystals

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
}
