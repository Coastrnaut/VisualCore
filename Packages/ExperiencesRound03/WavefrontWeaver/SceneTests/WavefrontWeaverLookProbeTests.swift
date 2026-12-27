// WavefrontWeaverLookProbeTests — feature R03-G18-05 T-R03G1805-006 (FR-R03G1805-007; SC-R03G1805-003, 004; research
// D1, D2; plan §Run-checks row 7; analyze A28). A non-failing probe: it asserts nothing and only prints PROBE lines; a
// thrown error, or a disagreement of two readings of one mark, is printed as `PROBE error <text>`. It is installed
// before the look sources, so it uses committed code only and writes its own run sums (`sourceRuns`, `shellRuns`) and
// its own inverse of `LatticeLayout.cellCentre` (`cell(at:size:)`); the look suite repeats both on the real functions.
// Lines, in order within each test:
//   PROBE runs row=<r> source anchored=<0|1> locked=<0|1> body=<n> oscillator=<n> hand=<n> sum=<n> part=<n>
//   PROBE runs row=<r> shells wavelength=<w> cell=<x,y,z> phase=<p> radii=<n,…> sum=<n> part=<n>
//         (r = 0 … 3; `sum` is the probe's own, `part` the vertices the compiler's builder made; the shells part is the
//         first largest one over every cell, wavelength and phase of a 4 × 4 × 4 lattice. Bounds: 1,035 and 612)
//   PROBE codes <scenes> <vertices> <mismatches>       (model: 200 326144 0)
//   PROBE classes <setting> <class> <count>            (setting start or target; class one of `classNames`)
//   PROBE lookup <points> <mismatches>                 (model: 24642 0)
//   PROBE beads ww-041 <edge> <pixels>                 (edge 256 and 512; projected, without a depth test)
// The 200 scenes (100 levels × start and target) are compiled once per process at tier 0. Deterministic: no seed, no
// time. Plain loops and explicit types.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

/// What one pass over the 200 curriculum scenes counted.
struct WeaveLookProbeReadings: Sendable {
    /// The scenes that compiled.
    var scenes: Int = 0
    /// The vertices of every source and shells part.
    var vertices: Int = 0
    /// The source and shells parts whose vertex count differs from the probe's run sum (a missing part counts).
    var mismatches: Int = 0
    /// The counts by "<setting> <class>".
    var classes: [String: Int] = [:]
    /// The `PROBE error` lines met on the way.
    var errors: [String] = []
    /// The scene of ww-041 at its target, for the bead pixels.
    var beadScene: WavefrontSceneSnapshot?
}

/// The probe of the Wavefront Weaver look (non-failing; see the file header).
@Suite("WavefrontWeaverLookProbeTests", .serialized)
struct WavefrontWeaverLookProbeTests {
    typealias Compiler = WavefrontWeaverSceneCompiler

    /// The two settings of a level, in print order.
    static let settings: [String] = ["start", "target"]
    /// The printed classes, in order. `multi-crest` are the cells on a crest of at least one of two or more sources;
    /// `trough-cells` the cells of value −1.
    static let classNames: [String] = [
        "targets-lit", "targets-dark", "forbidden-quiet", "forbidden-burning", "nodes", "nodes-off-marks", "woven",
        "without-node", "without-shells", "sources", "levels-1-source", "levels-2-sources", "levels-3-sources",
        "levels-4-sources", "cells", "trough-cells", "multi-crest", "multi-crest-off-node",
    ]
    /// The level whose beads are measured.
    static let beadLevel: String = "ww-041"

    // MARK: The probe's own run sums and lookup

    /// The vertices of a sphere of `g` hemisphere steps: 4 g² + 1. Cost: O(1).
    static func sphereVertices(_ g: Int) -> Int { 4 * g * g + 1 }

    /// The vertices of a bevelled cube of `b` bevel steps: 6 (2 b + 2)² − 4. Cost: O(1).
    static func cubeVertices(_ b: Int) -> Int { 6 * (2 * b + 2) * (2 * b + 2) - 4 }

    /// The run lengths of a source part in merge order: body, oscillator, hand. Cost: O(1).
    static func sourceRuns(anchored: Bool, locked: Bool, detail: WavefrontSceneDetail) -> [Int] {
        let ball: Int = sphereVertices(detail.sphereSegments)
        let block: Int = cubeVertices(detail.bevelSegments)
        let tube: Int = (detail.oscillatorSamples + 1) * (detail.tubeSides + 1)
        return [anchored ? block : ball, tube, locked ? block : ball]
    }

    /// The run lengths of a shells part: per drawn radius 6 vertices per facet point. Cost: O(facets).
    static func shellRuns(_ shell: WavefrontCrestShell) -> [Int] {
        var runs: [Int] = []
        for ring in shell.facets {
            var points: Int = 0
            for facet in ring { points += facet.points.count }
            runs.append(6 * points)
        }
        return runs
    }

    /// The sum of `runs`. Cost: O(runs).
    static func total(_ runs: [Int]) -> Int {
        var sum: Int = 0
        for run in runs { sum += run }
        return sum
    }

    /// `value` rounded half up and clamped to 0 ..< `side`. Cost: O(1).
    static func index(_ value: Double, side: Int) -> Int {
        min(max(Int((value + 0.5).rounded(.down)), 0), side - 1)
    }

    /// The cell that holds world point `p`: the inverse of `LatticeLayout.cellCentre` at the game's lift. Cost: O(1).
    static func cell(at p: Vec3, size: GridPoint) -> GridPoint {
        let x: Double = p.x + Double(size.x - 1) / 2
        let y: Double = Double(size.y - 1) / 2 - p.z
        let z: Double = p.y - Compiler.layerLift
        return GridPoint(x: index(x, side: size.x), y: index(y, side: size.y), z: index(z, side: size.z))
    }

    /// The 111 sampled offsets from a cell centre (model `ww_codes.samples`): the centre, both mark radii at both mark
    /// heights over 24 angles, the 8 rock corners and the 6 poles of a bead. Cost: O(1).
    static func offsets() -> [Vec3] {
        var found: [Vec3] = [Vec3.zero]
        let radii: [Double] = [0.30, 0.40]
        let heights: [Double] = [-0.46, -0.42]
        let signs: [Double] = [1, -1]
        for r in radii {
            for y in heights {
                for j in 0..<24 {
                    let angle: Double = 2 * Double.pi * Double(j) / 24
                    found.append(Vec3(r * sin(angle), y, r * cos(angle)))
                }
            }
        }
        for sx in signs {
            for sy in signs {
                for sz in signs { found.append(Vec3(sx * 0.20, sy * 0.20, sz * 0.20)) }
            }
        }
        for s in signs {
            let step: Double = s * 0.08
            found.append(Vec3(step, 0.38, 0))
            found.append(Vec3(0, 0.38 + step, 0))
            found.append(Vec3(0, 0.38, step))
        }
        return found
    }

    // MARK: The pass over the 200 scenes

    /// The readings of the 200 scenes, taken once per process.
    static let readings: WeaveLookProbeReadings = read()

    /// The bundled entries; empty when the catalog does not load (the caller prints the error).
    static func entries() -> [WeaveCurriculumEntry] {
        do {
            return try WavefrontWeaverCurriculum.load().entries
        } catch {
            print("PROBE error catalog \(error)")
            return []
        }
    }

    /// Compiles every level at its start and target at tier 0 and counts parts and classes. Cost: 200 compiles.
    static func read() -> WeaveLookProbeReadings {
        var found: WeaveLookProbeReadings = WeaveLookProbeReadings()
        for entry in entries() {
            let level: WavefrontWeaverLevel = entry.level
            for setting in settings {
                let state: WeaveState = setting == "start" ? level.startState : entry.target
                do {
                    let scene: WavefrontSceneSnapshot = try Compiler.compile(level, state: state, tier: 0)
                    found.scenes += 1
                    countParts(scene, level: level, into: &found)
                    countClasses(scene, level: level, setting: setting, into: &found)
                    if level.id == beadLevel && setting == "target" { found.beadScene = scene }
                } catch {
                    found.errors.append("PROBE error \(level.id) \(setting) \(error)")
                }
            }
        }
        return found
    }

    /// Adds the source and shells parts of `scene` and compares each with the probe's run sum. Cost: O(facets).
    static func countParts(_ scene: WavefrontSceneSnapshot, level: WavefrontWeaverLevel,
                           into found: inout WeaveLookProbeReadings) {
        let detail: WavefrontSceneDetail = WavefrontSceneDetail.table[scene.detailTier]
        for record in scene.sources {
            var sourceCount: Int = 0
            var shellsCount: Int = 0
            for part in scene.parts where part.index == record.source {
                if part.kind == .source { sourceCount += part.mesh.positions.count }
                if part.kind == .shells { shellsCount += part.mesh.positions.count }
            }
            let shell: WavefrontCrestShell = Compiler.crestShell(size: level.latticeSize, waveNumber: level.waveNumber,
                                                                 cell: record.cell, phase: record.phase)
            let sourceSum: Int = total(sourceRuns(anchored: record.anchored, locked: record.locked, detail: detail))
            let shellsSum: Int = total(shellRuns(shell))
            found.vertices += sourceCount + shellsCount
            if sourceCount != sourceSum { found.mismatches += 1 }
            if shellsCount != shellsSum { found.mismatches += 1 }
        }
    }

    /// Adds the classes of `scene`; the marks' cells come from the level, their states from the snapshot, and a state
    /// that disagrees with the node list is an error line. Cost: O(cells · marks).
    static func countClasses(_ scene: WavefrontSceneSnapshot, level: WavefrontWeaverLevel, setting: String,
                             into found: inout WeaveLookProbeReadings) {
        var counts: [String: Int] = [:]
        func add(_ name: String, _ amount: Int = 1) { counts[name, default: 0] += amount }
        var marked: [GridPoint] = []
        for (index, stored) in level.targetCells.enumerated() {
            let cell: GridPoint = GridPoint(x: stored[0], y: stored[1], z: stored[2])
            let lit: Bool = scene.targets[index] == .lit
            marked.append(cell)
            add(lit ? "targets-lit" : "targets-dark")
            if lit != scene.nodes.contains(cell) {
                found.errors.append("PROBE error \(level.id) \(setting) target \(index) disagrees with the nodes")
            }
        }
        for (index, stored) in level.forbiddenCells.enumerated() {
            let cell: GridPoint = GridPoint(x: stored[0], y: stored[1], z: stored[2])
            let burning: Bool = scene.forbidden[index] == .burning
            marked.append(cell)
            add(burning ? "forbidden-burning" : "forbidden-quiet")
            if burning != scene.nodes.contains(cell) {
                found.errors.append("PROBE error \(level.id) \(setting) forbidden \(index) disagrees with the nodes")
            }
        }
        add("nodes", scene.nodes.count)
        for node in scene.nodes where !marked.contains(node) { add("nodes-off-marks") }
        if scene.judgement == "woven" { add("woven") }
        if scene.nodes.isEmpty { add("without-node") }
        if scene.shells.isEmpty { add("without-shells") }
        let sources: Int = scene.sources.count
        add("sources", sources)
        add(sources == 1 ? "levels-1-source" : "levels-\(sources)-sources")
        add("cells", scene.intensities.count)
        let least: Int = -WavefrontWeaverLevel.scale * sources
        for intensity in scene.intensities where intensity == least { add("trough-cells") }
        if sources > 1 {
            let readout: WavefrontReadout = WavefrontWeaverField.readout(level, scene.state)
            for shown in readout.cells where shown.arrivals.contains(0) {
                add("multi-crest")
                if !shown.isNode { add("multi-crest-off-node") }
            }
        }
        for (name, amount) in counts { found.classes["\(setting) \(name)", default: 0] += amount }
    }

    // MARK: The printed lines

    /// Prints the run lengths of the four source shapes and of the largest shells part on detail rows 0 … 3. Never
    /// fails. Cost: 3,840 crest shells and 20 builds.
    @Test func runLengths() {
        let cube: GridPoint = GridPoint(x: 4, y: 4, z: 4)
        var largest: (sum: Int, wavelength: Int, cell: GridPoint, phase: Int, shell: WavefrontCrestShell)?
        for wavelength in WavefrontWeaverLevel.wavelengths {
            for place in 0..<64 {
                let cell: GridPoint = GridPoint(x: place % 4, y: place / 4 % 4, z: place / 16)
                for phase in 0..<WavefrontWeaverLevel.steps {
                    let shell: WavefrontCrestShell = Compiler.crestShell(
                        size: cube, waveNumber: WavefrontWeaverLevel.steps / wavelength, cell: cell, phase: phase)
                    let sum: Int = Self.total(Self.shellRuns(shell))
                    if sum > (largest?.sum ?? 0) { largest = (sum, wavelength, cell, phase, shell) }
                }
            }
        }
        for (row, detail) in WavefrontSceneDetail.table.enumerated() {
            for anchored in [false, true] {
                for locked in [false, true] {
                    let runs: [Int] = Self.sourceRuns(anchored: anchored, locked: locked, detail: detail)
                    do {
                        let mesh: Mesh = try Compiler.sourceMesh(centre: Vec3.zero, phase: 0, anchored: anchored,
                                                                 locked: locked, detail: detail)
                        print("PROBE runs row=\(row) source anchored=\(anchored ? 1 : 0) locked=\(locked ? 1 : 0) "
                            + "body=\(runs[0]) oscillator=\(runs[1]) hand=\(runs[2]) sum=\(Self.total(runs)) "
                            + "part=\(mesh.positions.count)")
                    } catch {
                        print("PROBE error runs row=\(row) source \(error)")
                    }
                }
            }
            guard let largest else { continue }
            do {
                let mesh: Mesh = try Compiler.shellsMesh(largest.shell, centre: Vec3.zero)
                var texts: [String] = []
                for run in Self.shellRuns(largest.shell) { texts.append("\(run)") }
                let cell: GridPoint = largest.cell
                print("PROBE runs row=\(row) shells wavelength=\(largest.wavelength) "
                    + "cell=\(cell.x),\(cell.y),\(cell.z) phase=\(largest.phase) "
                    + "radii=\(texts.joined(separator: ",")) sum=\(largest.sum) "
                    + "part=\(mesh.positions.count)")
            } catch {
                print("PROBE error runs row=\(row) shells \(error)")
            }
        }
    }

    /// Prints `PROBE codes` and one `PROBE classes` line per setting and class (zeros included). Never fails.
    /// Cost: 200 compiles, shared with ``beadPixels()``.
    @Test func codesAndClasses() {
        let found: WeaveLookProbeReadings = Self.readings
        for line in found.errors { print(line) }
        print("PROBE codes \(found.scenes) \(found.vertices) \(found.mismatches)")
        for setting in Self.settings {
            for name in Self.classNames {
                print("PROBE classes \(setting) \(name) \(found.classes["\(setting) \(name)"] ?? 0)")
            }
        }
    }

    /// Prints `PROBE lookup` over every cell of every distinct curriculum lattice size. Never fails.
    /// Cost: 111 points per cell.
    @Test func lookupFindsCells() {
        var sizes: [GridPoint] = []
        for entry in Self.entries() where !sizes.contains(entry.level.latticeSize) {
            sizes.append(entry.level.latticeSize)
        }
        let offsets: [Vec3] = Self.offsets()
        var points: Int = 0
        var mismatches: Int = 0
        for size in sizes {
            for place in 0..<(size.x * size.y * size.z) {
                let cell: GridPoint = GridPoint(x: place % size.x, y: place / size.x % size.y,
                                                z: place / (size.x * size.y))
                let centre: Vec3 = LatticeLayout.cellCentre(cell, size: size, lift: Compiler.layerLift)
                for offset in offsets {
                    points += 1
                    if Self.cell(at: centre + offset, size: size) != cell { mismatches += 1 }
                }
            }
        }
        print("PROBE lookup \(points) \(mismatches)")
    }

    /// Prints the pixels that the beads of ww-041's target cover at 256 and 512 px under the authored camera, by the
    /// shared `ProjectedCoverage` (no depth test: a nearer part does not hide a pixel here). Never fails.
    @Test func beadPixels() {
        guard let scene = Self.readings.beadScene else {
            print("PROBE error beads \(Self.beadLevel) has no scene")
            return
        }
        var beads: [Mesh] = []
        for part in scene.parts where part.kind == .nodes { beads.append(part.mesh) }
        let matrix: Mat4 = Compiler.camera(scene).viewProjection(aspect: 1)
        for edge in [256, 512] {
            let mask: ProjectedCoverage = ProjectedCoverage.mask(beads, viewProjection: matrix, size: edge)
            print("PROBE beads \(Self.beadLevel) \(edge) \(mask.count)")
        }
    }
}
