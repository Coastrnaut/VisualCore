// MoireObservatorySceneProbeTests — feature R03-G22-04 T-R03G2204-009 (phase 1) and T-R03G2204-026 (phase 2)
// (FR-R03G2204-008, -009, -010; SC-R03G2204-001, -004, -008; contract
// specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/scene.md §2, §8).
//
// `promisedLines` holds the 354 lines of contract §8 in the order and the formats of the model's `probe.txt`, so that
// a run's log can be compared with it line by line. It is built once per process from the shared statics of
// `MoireObservatorySceneFixtures` (the 800-scene sweep, the witness and cache walks, the named scenes, the dial
// distances), which the scene suite reads too: no scene is compiled a second time here. A failed scene or a missing row
// becomes a `PROBE error <text>` line, which is outside the promised kinds and leaves its kind's count short.
//
// - `probeLines` prints every promised line once and asserts the number of lines per kind and that no line repeats. It
//   asserts no value: the lead compares the log with the model.
// - `piecesAndRulesBound` builds the 18 pieces and the 15 rules-bound parts through the compiler's seams
//   `pieceMeshes(row:)` and `rulesBoundParts(row:)`, which replaced phase 1's builders, checks that each is closed and
//   compares the eight lines with the model's, written below as literals. It prints only a difference
//   (`PROBE error …`), which fails the test.
//
// Explicit types, plain loops, no clock, no random draw.
import Foundation
import MoireObservatoryCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import MoireObservatoryScene

/// The suite's shared levels and walks.
fileprivate typealias Shared = MoireObservatorySceneFixtures

/// The scene of a row with the largest or the least number of vertices.
fileprivate struct ProbeExtreme {
    /// The scene's vertices.
    var vertices: Int
    /// "<id> <start|target>" of the first scene with that number; empty before the first scene.
    var name: String = ""
    /// How many scenes have that number.
    var ties: Int = 0

    /// Takes in one scene: a better one replaces this one, an equal one counts as a tie. Cost: O(1). Deterministic.
    mutating func take(_ row: MoireSweepRow, better: Bool) {
        if better {
            self = ProbeExtreme(vertices: row.vertexCount, name: "\(row.id) \(row.label)", ties: 1)
        } else if row.vertexCount == vertices {
            ties += 1
        }
    }
}

/// The probe of the Moire Observatory scene (see the file header).
@Suite("MoireObservatorySceneProbeTests", .serialized)
struct MoireObservatorySceneProbeTests {
    /// The promised kinds in the order of `probe.txt` with their number of lines (contract §8): 354 in all.
    fileprivate static let promisedKinds: [(kind: String, count: Int)] = [
        ("piece", 4), ("rules_bound", 4), ("scene", 208), ("rows_sum", 4), ("largest", 4), ("least", 4),
        ("records_digest", 1), ("counts_digest", 1), ("cache_keys", 101), ("steps", 1), ("still_scene", 5),
        ("refusals", 1), ("counterexample", 3), ("bounds", 5), ("dial_distance", 6), ("gaps", 1), ("memory", 1),
    ]

    /// The indices of the eight named scenes in `MoireObservatorySceneFixtures.known`, in the order of `probe.txt`:
    /// fx-small's start and solution, cx-parity, wide, mo-061 forbidden, mo-019 strays, empty, full.
    fileprivate static let namedScenes: [Int] = [9, 10, 11, 12, 7, 8, 13, 14]

    /// The 354 lines of contract §8 in order, built once per process. Cost: the shared walks (once per process), the
    /// seams on four rows and 5,136 setting checks. Deterministic.
    static let promisedLines: [String] = buildPromisedLines()

    // MARK: - Tests

    /// Prints the promised lines, once each, and asserts how many there are of every kind and that none repeats.
    @Test func probeLines() {
        let lines: [String] = Self.promisedLines
        for line in lines { print(line) }
        var promised: Int = 0
        for (kind, count) in Self.promisedKinds {
            var found: Int = 0
            for line in lines where line.hasPrefix("PROBE \(kind) ") { found += 1 }
            #expect(found == count, "PROBE \(kind) lines")
            promised += count
        }
        #expect(lines.count == promised, "\(lines.count) lines, \(promised) promised")
        #expect(Set(lines).count == lines.count, "a line appears twice")
    }

    /// The seams' pieces and parts are closed and give the model's first eight lines; prints only a difference.
    @Test func piecesAndRulesBound() {
        var problems: [String] = []
        for row in 0...3 {
            do {
                for piece in try MoireObservatorySceneCompiler.pieceMeshes(row: row) {
                    let report: MeshReport = piece.mesh.validate(requireClosed: true)
                    if !report.isValid { problems.append("piece row=\(row) \(piece.name) \(report.firstLine)") }
                }
                for part in try MoireObservatorySceneCompiler.rulesBoundParts(row: row) {
                    let report: MeshReport = part.mesh.validate(requireClosed: true)
                    if !report.isValid {
                        let name: String = "\(part.kind.rawValue) \(part.index)"
                        problems.append("rules_bound row=\(row) \(name) \(report.firstLine)")
                    }
                }
            } catch {
                problems.append("seam row=\(row) \(error)")
            }
        }
        let built: [String] = Self.seamLines()
        let model: [String] = Self.modelSeamLines
        if built.count != model.count { problems.append("seam lines \(built.count) of \(model.count)") }
        for (index, line) in built.enumerated() where index < model.count && line != model[index] {
            problems.append("seam \(index) built \"\(line)\" model \"\(model[index])\"")
        }
        for problem in problems { print("PROBE error \(problem)") }
        #expect(problems.isEmpty, "\(problems.count) differences between the seams and the model")
    }
}

// MARK: - The model's first eight lines

extension MoireObservatorySceneProbeTests {
    /// Per row the counts of the pieces from `bead-ball` to `dial-2` in the model.
    private static let modelPieces: [String] = [
        "bead-ball=37/60 ball=145/264 lock-cube=380/588 capsule=44/72 ring=125/192 square=25/32 "
            + "dial-8=672/416 dial-6=504/312 dial-5=420/260 dial-4=336/208 dial-3=252/156 dial-2=168/104",
        "bead-ball=37/60 ball=101/180 lock-cube=212/300 capsule=44/72 ring=125/192 square=25/32 "
            + "dial-8=480/288 dial-6=360/216 dial-5=300/180 dial-4=240/144 dial-3=180/108 dial-2=120/72",
        "bead-ball=17/24 ball=65/112 lock-cube=212/300 capsule=22/32 ring=65/96 square=25/32 "
            + "dial-8=384/224 dial-6=288/168 dial-5=240/140 dial-4=192/112 dial-3=144/84 dial-2=96/56",
        "bead-ball=17/24 ball=37/60 lock-cube=92/108 capsule=22/32 ring=65/96 square=25/32 "
            + "dial-8=288/160 dial-6=216/120 dial-5=180/100 dial-4=144/80 dial-3=108/60 dial-2=72/40",
    ]

    /// The pieces that no row reduces, in the model.
    private static let modelFixedPieces: String =
        "box=24/12 star=60/36 glyph-0=72/44 glyph-1=18/8 glyph-2=24/12 glyph-3=24/12"

    /// Per row the sums of the rules bound in the model (spec D10, `probe.txt`).
    private static let modelBounds: [String] = [
        "vertices=38257 triangles=52820 parts=15 largest=13608",
        "vertices=33197 triangles=44928 parts=15 largest=10440",
        "vertices=21545 triangles=24540 parts=15 largest=6264",
        "vertices=18653 triangles=19528 parts=15 largest=4432",
    ]

    /// The first eight lines of `probe.txt`. Cost: O(1). Deterministic.
    fileprivate static var modelSeamLines: [String] {
        var lines: [String] = []
        for (row, text) in modelPieces.enumerated() {
            lines.append("PROBE piece row=\(row) \(text) \(modelFixedPieces)")
        }
        for (row, text) in modelBounds.enumerated() { lines.append("PROBE rules_bound row=\(row) \(text)") }
        return lines
    }
}

// MARK: - The promised lines

extension MoireObservatorySceneProbeTests {
    /// Builds ``promisedLines`` in the order of `probe.txt`. Cost and determinism: as there.
    fileprivate static func buildPromisedLines() -> [String] {
        var lines: [String] = seamLines()
        let entries: [MoireObservatoryCurriculumEntry]
        do {
            entries = try Shared.loaded.get().entries
        } catch {
            return lines + ["PROBE error curriculum \(error)"]
        }
        let sweep: [MoireSweepRow] = Shared.sweep
        guard entries.count == 100, sweep.count == entries.count * 8 else {
            return lines + ["PROBE error sweep rows \(sweep.count) of \(entries.count) levels"]
        }
        for row in sweep {
            if let failure = row.failure {
                lines.append("PROBE error sweep \(row.id) \(row.label) tier=\(row.tier) \(failure)")
            }
        }
        for first in stride(from: 0, to: sweep.count, by: 4) {
            lines.append(sceneLine(Array(sweep[first..<(first + 4)])))
        }
        lines += namedLines()
        lines += rowLines(sweep)
        lines += digestLines(sweep)
        lines += cacheLines(entries)
        lines += stepsLines()
        lines += stillLines(entries, sweep)
        lines.append(refusalsLine(entries))
        lines += counterexampleLines(entries, sweep)
        lines += boundsLines(sweep)
        lines += dialDistanceLines(entries)
        lines.append(gapsLine())
        lines.append(memoryLine(sweep))
        return lines
    }

    /// The 4 `piece` lines (18 pieces) and the 4 `rules_bound` lines (15 parts) through the compiler's seams. Cost:
    /// 72 small meshes and 60 parts. Deterministic.
    fileprivate static func seamLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do {
                var line: String = "PROBE piece row=\(row)"
                for piece in try MoireObservatorySceneCompiler.pieceMeshes(row: row) {
                    line += " \(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)"
                }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0...3 {
            do {
                let parts: [MoireScenePart] = try MoireObservatorySceneCompiler.rulesBoundParts(row: row)
                let size: (vertices: Int, triangles: Int) = total(parts)
                var largest: Int = 0
                for part in parts { largest = max(largest, part.mesh.positions.count) }
                lines.append("PROBE rules_bound row=\(row) vertices=\(size.vertices) triangles=\(size.triangles) "
                    + "parts=\(parts.count) largest=\(largest)")
            } catch {
                lines.append("PROBE error rules_bound row=\(row) \(error)")
            }
        }
        return lines
    }

    /// The `scene` line of one level and setting from its rows of tiers 0 … 3; kinds, records and judgement are those
    /// of tier 0. Range: four rows. Cost: O(parts). Deterministic.
    fileprivate static func sceneLine(_ rows: [MoireSweepRow]) -> String {
        guard rows.count == 4, let first = rows.first else { return "PROBE error scene with \(rows.count) rows" }
        var vertices: [String] = []
        var triangles: [String] = []
        for row in rows {
            vertices.append("\(row.vertexCount)")
            triangles.append("\(row.triangleCount)")
        }
        let v: String = vertices.joined(separator: ",")
        let t: String = triangles.joined(separator: ",")
        return "PROBE scene \(first.id) \(first.label) kinds=\(first.codes) v0..v3=\(v) t0..t3=\(t) "
            + "records=\(first.recordsDigest.prefix(16)) judgement=\(first.judgement)"
    }

    /// The `scene` lines of the eight named scenes, from the shared rows. Cost: O(1) once those exist. Deterministic.
    fileprivate static func namedLines() -> [String] {
        let known: [[MoireSweepRow]] = Shared.knownRows
        var lines: [String] = []
        for index in namedScenes {
            guard known.indices.contains(index) else {
                lines.append("PROBE error named scene \(index)")
                continue
            }
            for row in known[index] {
                if let failure = row.failure {
                    lines.append("PROBE error named \(row.id) \(row.label) tier=\(row.tier) \(failure)")
                }
            }
            lines.append(sceneLine(known[index]))
        }
        return lines
    }

    /// The 4 `rows_sum`, 4 `largest` and 4 `least` lines over the 200 scenes of each tier; the first scene in
    /// curriculum order, start before target, names a number that several share. Cost: O(800). Deterministic.
    fileprivate static func rowLines(_ sweep: [MoireSweepRow]) -> [String] {
        var sums: [Int] = Array(repeating: 0, count: 4)
        var largest: [ProbeExtreme] = Array(repeating: ProbeExtreme(vertices: Int.min), count: 4)
        var least: [ProbeExtreme] = Array(repeating: ProbeExtreme(vertices: Int.max), count: 4)
        for row in sweep where sums.indices.contains(row.tier) {
            sums[row.tier] += row.vertexCount
            largest[row.tier].take(row, better: row.vertexCount > largest[row.tier].vertices)
            least[row.tier].take(row, better: row.vertexCount < least[row.tier].vertices)
        }
        var lines: [String] = []
        for (row, sum) in sums.enumerated() { lines.append("PROBE rows_sum row=\(row) vertices=\(sum)") }
        for (row, scene) in largest.enumerated() {
            lines.append("PROBE largest row=\(row) \(scene.name) vertices=\(scene.vertices) ties=\(scene.ties)")
        }
        for (row, scene) in least.enumerated() {
            lines.append("PROBE least row=\(row) \(scene.name) vertices=\(scene.vertices) ties=\(scene.ties)")
        }
        return lines
    }

    /// The `records_digest` line (the 200 records texts in curriculum order, start before target) and the
    /// `counts_digest` line (per scene "<id> <word> <kinds> <v0> <t0> … <v3> <t3>\n"). Cost: O(text). Deterministic.
    fileprivate static func digestLines(_ sweep: [MoireSweepRow]) -> [String] {
        var records: String = ""
        var counts: String = ""
        for (index, row) in sweep.enumerated() {
            if index % 4 == 0 {
                records += row.recordsText
                counts += "\(row.id) \(row.label) \(row.codes)"
            }
            counts += " \(row.vertexCount) \(row.triangleCount)"
            if index % 4 == 3 { counts += "\n" }
        }
        return ["PROBE records_digest \(StableHash.sha256Hex(Array(records.utf8)))",
                "PROBE counts_digest \(StableHash.sha256Hex(Array(counts.utf8)))"]
    }

    /// The 101 `cache_keys` lines: the part builds of one cache per level over its witness settings at tier 3, then
    /// their total. Cost: O(100) once the shared walk exists. Deterministic.
    fileprivate static func cacheLines(_ entries: [MoireObservatoryCurriculumEntry]) -> [String] {
        let walk: [MoireCacheWalk] = Shared.cacheWalk
        guard walk.count == entries.count else {
            return ["PROBE error cache_keys levels \(walk.count) of \(entries.count)"]
        }
        var lines: [String] = []
        var sum: Int = 0
        for level in walk {
            for error in level.errors { lines.append("PROBE error cache_keys \(level.id) \(error)") }
            lines.append("PROBE cache_keys \(level.id) \(level.keys)")
            sum += level.keys
        }
        lines.append("PROBE cache_keys total \(sum)")
        return lines
    }

    /// The `steps` line: the witness edits, and per kind the parts that differ after an edit. A part of `board`,
    /// `frame` or `marks` that changes, or a change the fixtures cannot explain, is an error line. Cost: O(edits)
    /// once the shared walk exists. Deterministic.
    fileprivate static func stepsLines() -> [String] {
        let kinds: [MoirePartKind] = [.grating, .dial, .field, .stars, .tally, .verdict]
        var changes: [Int] = Array(repeating: 0, count: kinds.count)
        var edits: Int = 0
        var lines: [String] = []
        for walk in Shared.witnessSweep {
            for row in walk.rows {
                if let failure = row.failure { lines.append("PROBE error steps \(row.id) \(row.line) \(failure)") }
            }
            for step in walk.steps {
                edits += 1
                for name in step.unexplained {
                    lines.append("PROBE error steps \(step.id) step \(step.step) unexplained \(name)")
                }
                for name in step.changed {
                    guard let index = kinds.firstIndex(where: { name.hasPrefix($0.rawValue + " ") }) else {
                        lines.append("PROBE error steps \(step.id) step \(step.step) changed \(name)")
                        continue
                    }
                    changes[index] += 1
                }
            }
        }
        var line: String = "PROBE steps edits=\(edits)"
        for (index, kind) in kinds.enumerated() { line += " \(kind.rawValue)=\(changes[index])" }
        return lines + [line]
    }

    /// The 5 `still_scene` lines: the first target of every band at tier 0 and its witness edits. Cost: O(1).
    /// Deterministic.
    fileprivate static func stillLines(_ entries: [MoireObservatoryCurriculumEntry],
                                       _ sweep: [MoireSweepRow]) -> [String] {
        var lines: [String] = []
        for index in Shared.pinnedIndices {
            let target: MoireSweepRow = sweep[index * 8 + 4]
            lines.append("PROBE still_scene \(target.id) parts=\(target.kinds.count) vertices=\(target.vertexCount) "
                + "edits=\(entries[index].moves.count)")
        }
        return lines
    }

    /// The `refusals` line: the compiler's `settingReason` over the enumerated settings of the 100 levels, counted by
    /// its first word; no reason is a board. Cost: 5,136 setting checks. Deterministic.
    fileprivate static func refusalsLine(_ entries: [MoireObservatoryCurriculumEntry]) -> String {
        var settings: Int = 0
        var board: Int = 0
        var layers: Int = 0
        var dial: Int = 0
        var locked: Int = 0
        for entry in entries {
            for setting in MoireSceneModel.refusalSettings(entry.level) {
                settings += 1
                guard let reason = MoireObservatorySceneCompiler.settingReason(entry.level, setting: setting) else {
                    board += 1
                    continue
                }
                if reason == "layers" {
                    layers += 1
                } else if reason.hasPrefix("dial ") {
                    dial += 1
                } else if reason.hasPrefix("locked ") {
                    locked += 1
                } else {
                    return "PROBE error refusals \(entry.level.id) \(setting.line) \(reason)"
                }
            }
        }
        return "PROBE refusals settings=\(settings) board=\(board) layers=\(layers) dial=\(dial) locked=\(locked)"
    }

    /// The 3 `counterexample` lines. cx1: crossings of whole lines that are no sky point at mo-066's target beside its
    /// compiled stars, and the levels that have any at their target and at their start. cx2: mo-001's target read with
    /// the offsets' sign turned, and the targets that this breaks. cx3: the judgements of the two compiled scenes that
    /// light every target and are still not solved. Cost: 200 crossing searches and 100 judgements. Deterministic.
    fileprivate static func counterexampleLines(_ entries: [MoireObservatoryCurriculumEntry],
                                                _ sweep: [MoireSweepRow]) -> [String] {
        let shown: Int = 65
        var targets: Int = 0
        var starts: Int = 0
        var broken: Int = 0
        var turned: String = ""
        for (index, entry) in entries.enumerated() {
            if !MoireSceneModel.crossings(entry.level, entry.target).isEmpty { targets += 1 }
            if !MoireSceneModel.crossings(entry.level, entry.level.startSetting).isEmpty { starts += 1 }
            let wrong: MoireSetting = MoireSceneModel.turned(entry.level, entry.target)
            let judgement: String = MoireObservatorySky.physicalJudge(entry.level, wrong).canonicalText
            if index == 0 { turned = judgement }
            if !judgement.hasPrefix("solved") { broken += 1 }
        }
        let crossings: Int = MoireSceneModel.crossings(entries[shown].level, entries[shown].target).count
        let scene: MoireSweepRow = sweep[shown * 8 + 4]
        var stars: Int = 0
        for (index, kind) in scene.kinds.enumerated() where kind == .stars && index < scene.records.count {
            stars += scene.records[index].split(separator: ",").count
        }
        let known: [[MoireSweepRow]] = Shared.knownRows
        guard known.count > 8, let forbidden = known[7].first, let strays = known[8].first else {
            return ["PROBE error counterexample cx3 without its scenes"]
        }
        return ["PROBE counterexample cx1 \(scene.id) crossings=\(crossings) stars=\(stars) targets=\(targets) "
                    + "starts=\(starts)",
                "PROBE counterexample cx2 \(entries[0].level.id) turned=\(turned) broken-targets=\(broken)",
                "PROBE counterexample cx3 \(forbidden.id)=\(forbidden.judgement) \(strays.id)=\(strays.judgement)"]
    }

    /// The 5 `bounds` lines: centre and radius of the five still scenes at tier 0. Cost: O(1). Deterministic.
    fileprivate static func boundsLines(_ sweep: [MoireSweepRow]) -> [String] {
        var lines: [String] = []
        for index in Shared.pinnedIndices {
            let row: MoireSweepRow = sweep[index * 8 + 4]
            let centre: Vec3 = row.boundsCentre
            lines.append("PROBE bounds \(row.id) centre=\(fixed(centre.x, 6)),\(fixed(centre.y, 6)),"
                + "\(fixed(centre.z, 6)) radius=\(fixed(row.boundsRadius, 6))")
        }
        return lines
    }

    /// The 6 `dial_distance` lines: the least distance of two dial centres in points on 390 × 844, per number of
    /// layers, over all 363 combinations and over the sky sizes of the curriculum. Cost: O(363 · 100) once the shared
    /// distances exist. Deterministic.
    fileprivate static func dialDistanceLines(_ entries: [MoireObservatoryCurriculumEntry]) -> [String] {
        let gaps: [MoireDialGap] = Shared.dialGaps
        var lines: [String] = []
        for scope in ["all", "curriculum"] {
            for layers in 2...4 {
                var least: Double = Double.infinity
                for gap in gaps where gap.layers == layers {
                    var counts: Bool = scope == "all"
                    for entry in entries where !counts {
                        let level: MoireObservatoryLevel = entry.level
                        counts = level.layerCount == layers && level.width == gap.width && level.height == gap.height
                    }
                    if counts { least = min(least, gap.least) }
                }
                lines.append("PROBE dial_distance \(scope) layers=\(layers) least=\(fixed(least, 3))")
            }
        }
        return lines
    }

    /// The `gaps` line: the twelve formulas of contract §8 at the least pitch, 1.30, as the shared model holds them
    /// (`noTwoShapesShareAPosition` measures them on the compiled scenes). Cost: O(12). Deterministic.
    fileprivate static func gapsLine() -> String {
        var line: String = "PROBE gaps"
        for gap in MoireSceneModel.gaps { line += " \(gap.name)=\(fixed(gap.value, 3))" }
        return line
    }

    /// The `memory` line: 64 bytes per CPU vertex and 12 per triangle, for the rules bound and for the largest scene
    /// of the sweep, both on row 0. Cost: 15 parts. Deterministic.
    fileprivate static func memoryLine(_ sweep: [MoireSweepRow]) -> String {
        let bound: (vertices: Int, triangles: Int)
        do {
            bound = total(try MoireObservatorySceneCompiler.rulesBoundParts(row: 0))
        } catch {
            return "PROBE error memory \(error)"
        }
        var scene: (vertices: Int, triangles: Int) = (0, 0)
        for row in sweep where row.tier == 0 && row.vertexCount > scene.vertices {
            scene = (row.vertexCount, row.triangleCount)
        }
        return "PROBE memory bound=\(64 * bound.vertices + 12 * bound.triangles) "
            + "largest=\(64 * scene.vertices + 12 * scene.triangles)"
    }

    /// The vertices and triangles of `parts` together. Cost: O(parts). Deterministic.
    fileprivate static func total(_ parts: [MoireScenePart]) -> (vertices: Int, triangles: Int) {
        var vertices: Int = 0
        var triangles: Int = 0
        for part in parts {
            vertices += part.mesh.positions.count
            triangles += part.mesh.triangleCount
        }
        return (vertices, triangles)
    }
}

/// `value` with `digits` decimals; a value that rounds to zero has no sign. Range: finite values. Cost: O(1).
/// Deterministic.
fileprivate func fixed(_ value: Double, _ digits: Int) -> String {
    let text: String = String(format: "%.\(digits)f", value)
    guard text.hasPrefix("-"), !text.contains(where: { ("1"..."9").contains($0) }) else { return text }
    return String(text.dropFirst())
}
