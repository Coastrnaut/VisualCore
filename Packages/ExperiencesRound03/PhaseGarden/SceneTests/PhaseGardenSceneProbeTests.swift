// PhaseGardenSceneProbeTests — feature R03-G21-04 T-R03G2104-014 (phase 1) and T-R03G2104-030 (phase 2)
// (FR-R03G2104-009, -010; research D2, D3, D6, D7, D12, D14; contract
// specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §8).
//
// `promisedLines` holds the 342 lines of contract §8 in its order and formats, so that a run's log can be compared
// with the model's `probe.txt` line by line. It is built once per process from the shared statics of
// `PhaseGardenSceneTests` (PhaseGardenSceneFixtures.swift: the 800-scene sweep, the tick sweep, the witness steps, the
// cache walk), which the scene suite reads too: no scene of those walks is compiled a second time here. Only the five
// fixture scenes (four rows each) are compiled for the lines themselves. A thrown error or a missing row becomes a
// `PROBE error <text>` line, which is outside the promised kinds and leaves its kind's count short.
//
// - `probeLines` prints every promised line once and asserts only the number of lines per kind.
// - `piecesAndRulesBound` builds the first eight lines again through the compiler's seams `pieceMeshes(row:)` and
//   `rulesBoundParts(row:)`, which replaced phase 1's builders, and prints only a difference (`PROBE error …`).
// - `probeReplayAllCost` compiles the 411 witness loops once at tier 3, serially, and prints
//   `PROBE replay-all-ms <ms>` (research D14's cost bound), outside the 342. The time is printed, never asserted.
//
// Explicit types, plain loops, no clock but that one printed time, no random draw.
import Foundation
import PhaseGardenCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import PhaseGardenScene

/// The suite that carries the shared walks (`loaded`, `witnesses`, `sweep`, `tickSweep`, `stepRows`, `cacheWalk`).
fileprivate typealias Shared = BloomSceneFixtures

/// A row's largest or least scene: its vertices and its "<id> <start|target>" name.
fileprivate struct ProbeExtreme {
    /// The scene's vertices.
    var vertices: Int
    /// "<id> <start|target>"; empty before the first scene.
    var name: String = ""
}

/// The probe of the Phase Garden scene (see the file header).
@Suite("PhaseGardenSceneProbeTests", .serialized)
struct PhaseGardenSceneProbeTests {
    /// The tier every witness loop is replayed at (research D14).
    fileprivate static let replayTier: Int = 3

    /// The promised kinds in order with their number of lines (contract §8): 342 in all.
    fileprivate static let promisedKinds: [(kind: String, count: Int)] = [
        ("piece", 4), ("rules_bound", 4), ("scene", 205), ("rows_sum", 4), ("largest", 4), ("least", 4),
        ("still_scene", 5), ("counterexample", 3), ("cache_keys", 101), ("steps", 1), ("every_tick", 1),
        ("verdicts", 1), ("bounds", 1), ("gaps", 1), ("memory", 1), ("records_digest", 1), ("counts_digest", 1),
    ]

    /// The 342 lines of contract §8 in order, built once per process. Cost: the shared walks of
    /// `PhaseGardenSceneTests` (once per process) and 20 fixture scenes. Deterministic.
    static let promisedLines: [String] = buildPromisedLines()

    // MARK: - Tests

    /// Prints the promised lines, once each, and asserts only how many there are of every kind.
    @Test func probeLines() {
        let lines: [String] = Self.promisedLines
        for line in lines { print(line) }
        for (kind, count) in Self.promisedKinds {
            var found: Int = 0
            for line in lines where line.hasPrefix("PROBE \(kind) ") { found += 1 }
            #expect(found == count, "PROBE \(kind) lines")
        }
    }

    /// Compares the eight lines of the compiler's seams with the first eight promised lines; prints `PROBE error …`
    /// for a difference and nothing else; never fails.
    @Test func piecesAndRulesBound() {
        let promised: [String] = Self.promisedLines
        for (index, line) in Self.seamLines().enumerated() {
            let expected: String = index < promised.count ? promised[index] : "(missing)"
            if line != expected { print("PROBE error seam \(index) built \"\(line)\" promised \"\(expected)\"") }
        }
    }

    /// Compiles the 411 witness loops at tier 3 at their focus ticks, once each and serially, and prints
    /// `PROBE replay-all-ms <ms>` and a plain count line. An error prints `PROBE error replay-all …` and the run goes
    /// on; never fails.
    @Test func probeReplayAllCost() {
        let entries: [PhaseGardenCurriculumEntry]
        do {
            entries = try Shared.loaded.get().entries
        } catch {
            print("PROBE error replay-all \(error)")
            return
        }
        let witnesses: [[GustLoop]] = Shared.witnesses
        guard witnesses.count == entries.count else {
            print("PROBE error replay-all witnesses \(witnesses.count) of \(entries.count)")
            return
        }
        var loops: Int = 0
        var vertices: Int = 0
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for (index, entry) in entries.enumerated() {
            for gusts in witnesses[index] {
                loops += 1
                do {
                    let tick: Int = PhaseGardenSceneCompiler.focusTick(entry.level, gusts: gusts)
                    let snapshot: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(
                        entry.level, gusts: gusts, tick: tick, tier: Self.replayTier)
                    vertices += snapshot.vertexCount
                } catch {
                    print("PROBE error replay-all \(entry.level.id) \(gusts.line) \(error)")
                }
            }
        }
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = elapsed / Duration.milliseconds(1)
        print("PROBE replay-all-ms \(fixed(milliseconds, 1))")
        print("replay-all loops=\(loops) vertices=\(vertices)")
    }
}

// MARK: - The promised lines

extension PhaseGardenSceneProbeTests {
    /// Builds ``promisedLines``.
    fileprivate static func buildPromisedLines() -> [String] {
        var lines: [String] = seamLines()
        let entries: [PhaseGardenCurriculumEntry]
        do {
            entries = try Shared.loaded.get().entries
        } catch {
            return lines + ["PROBE error catalog \(error)"]
        }
        let sweep: [BloomSweepRow] = Shared.sweep
        guard sweep.count == entries.count * 8 else {
            return lines + ["PROBE error sweep rows \(sweep.count) of \(entries.count * 8)"]
        }
        for row in sweep {
            if let failure = row.failure {
                lines.append("PROBE error sweep \(row.id) \(row.label) tier=\(row.tier) \(failure)")
            }
        }
        for first in stride(from: 0, to: sweep.count, by: 4) {
            lines.append(sceneLine(Array(sweep[first..<(first + 4)])))
        }
        lines += fixtureLines()
        lines += rowLines(sweep)
        lines += stillLines(entries, sweep)
        lines += counterexampleLines()
        lines += cacheLines(entries)
        lines.append(stepsLine())
        lines.append(everyTickLine())
        lines += verdictAndBoundsLines(sweep)
        lines.append(gapsLine())
        lines.append(memoryLine(sweep))
        lines += digestLines(sweep)
        return lines
    }

    /// The 4 `piece` lines (16 pieces of research D2) and the 4 `rules_bound` lines (13 parts of research D6) through
    /// the compiler's seams, which validate every mesh closed.
    fileprivate static func seamLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do {
                var line: String = "PROBE piece row=\(row)"
                for piece in try PhaseGardenSceneCompiler.pieceMeshes(row: row) {
                    line += " \(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)"
                }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0...3 {
            do {
                let parts: [BloomScenePart] = try PhaseGardenSceneCompiler.rulesBoundParts(row: row)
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

    /// The `scene` line of one level and loop from its rows of tiers 0 … 3.
    fileprivate static func sceneLine(_ rows: [BloomSweepRow]) -> String {
        guard let first = rows.first else { return "PROBE error scene without rows" }
        var vertices: [Int] = []
        var triangles: [Int] = []
        for row in rows {
            vertices.append(row.vertexCount)
            triangles.append(row.triangleCount)
        }
        return sceneLine(name: "\(first.id) \(first.label)", tick: first.tick, kinds: codes(first.kinds, first.indices),
                         vertices: vertices, triangles: triangles, records: first.recordsDigest,
                         judgement: first.judgement)
    }

    /// The `scene` line in the format of contract §8.
    fileprivate static func sceneLine(name: String, tick: Int, kinds: String, vertices: [Int], triangles: [Int],
                                      records: String, judgement: String) -> String {
        "PROBE scene \(name) tick=\(tick) kinds=\(kinds) v0..v3=\(CurriculumText.joined(vertices)) "
            + "t0..t3=\(CurriculumText.joined(triangles)) records=\(records.prefix(16)) judgement=\(judgement)"
    }

    /// The five fixture scenes at their focus ticks: fx-small at its start and at `020202`, then the starts of
    /// cx-wilt, locked and wide. Cost: 20 compiles.
    fileprivate static func fixtureLines() -> [String] {
        var lines: [String] = []
        do {
            let small: PhaseGardenLevel = try BloomSceneFixtures.fxSmall()
            lines.append(try fixtureLine(small, "start", small.startGusts))
            lines.append(try fixtureLine(small, "target", BloomSceneFixtures.fxSmallSolution))
            for level in [try BloomSceneFixtures.cxWilt(), try BloomSceneFixtures.locked(),
                          try BloomSceneFixtures.wide()] {
                lines.append(try fixtureLine(level, "start", level.startGusts))
            }
        } catch {
            lines.append("PROBE error fixtures \(error)")
        }
        return lines
    }

    /// The `scene` line of `level` at `gusts`, compiled on the four tiers at its focus tick.
    fileprivate static func fixtureLine(_ level: PhaseGardenLevel, _ label: String,
                                        _ gusts: GustLoop) throws(PhaseGardenSceneError) -> String {
        let tick: Int = PhaseGardenSceneCompiler.focusTick(level, gusts: gusts)
        var vertices: [Int] = []
        var triangles: [Int] = []
        var kinds: String = ""
        var records: String = ""
        var judgement: String = ""
        for tier in 0...3 {
            let snapshot: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(level, gusts: gusts, tick: tick,
                                                                                    tier: tier)
            vertices.append(snapshot.vertexCount)
            triangles.append(total(snapshot.parts).triangles)
            if tier == 0 {
                kinds = codes(snapshot.parts.map(\.kind), snapshot.parts.map(\.index))
                records = snapshot.recordsDigest
                judgement = snapshot.judgement
            }
        }
        return sceneLine(name: "\(level.id) \(label)", tick: tick, kinds: kinds, vertices: vertices,
                         triangles: triangles, records: records, judgement: judgement)
    }

    /// The 4 `rows_sum`, 4 `largest` and 4 `least` lines over the 200 scenes of each tier; the first scene in catalog
    /// order wins a tie.
    fileprivate static func rowLines(_ sweep: [BloomSweepRow]) -> [String] {
        var sums: [Int] = Array(repeating: 0, count: 4)
        var largest: [ProbeExtreme] = Array(repeating: ProbeExtreme(vertices: Int.min), count: 4)
        var least: [ProbeExtreme] = Array(repeating: ProbeExtreme(vertices: Int.max), count: 4)
        for row in sweep where sums.indices.contains(row.tier) {
            let scene: ProbeExtreme = ProbeExtreme(vertices: row.vertexCount, name: "\(row.id) \(row.label)")
            sums[row.tier] += scene.vertices
            if scene.vertices > largest[row.tier].vertices { largest[row.tier] = scene }
            if scene.vertices < least[row.tier].vertices { least[row.tier] = scene }
        }
        var lines: [String] = []
        for (row, sum) in sums.enumerated() { lines.append("PROBE rows_sum row=\(row) vertices=\(sum)") }
        for (row, scene) in largest.enumerated() {
            lines.append("PROBE largest row=\(row) \(scene.name) vertices=\(scene.vertices)")
        }
        for (row, scene) in least.enumerated() {
            lines.append("PROBE least row=\(row) \(scene.name) vertices=\(scene.vertices)")
        }
        return lines
    }

    /// The 5 `still_scene` lines: the first target of every band at tier 0 (the five stills), their cache keys and
    /// their witness edits.
    fileprivate static func stillLines(_ entries: [PhaseGardenCurriculumEntry], _ sweep: [BloomSweepRow]) -> [String] {
        let walk: [BloomCacheWalk] = Shared.cacheWalk
        var lines: [String] = []
        for index in stride(from: 0, to: 100, by: 20) {
            guard entries.indices.contains(index), walk.indices.contains(index) else {
                lines.append("PROBE error still_scene index \(index)")
                continue
            }
            let target: BloomSweepRow = sweep[index * 8 + 4]
            lines.append("PROBE still_scene \(target.id) parts=\(target.kinds.count) vertices=\(target.vertexCount) "
                + "keys=\(walk[index].keys) witness-edits=\(entries[index].moves.count)")
        }
        return lines
    }

    /// The 3 `counterexample` lines, from the shared counts over the witness loops.
    fileprivate static func counterexampleLines() -> [String] {
        let found: BloomCounterexampleCounts = Shared.counterexampleCounts()
        return ["PROBE counterexample cx1 cascade-blooms=\(found.cascadeBlooms) "
                    + "targets-needing-cascade=\(found.targetsNeedingCascade)",
                "PROBE counterexample cx2 partial-multi-bloom-ticks=\(found.partialTicks)",
                "PROBE counterexample cx3 late-common-bloom-loops=\(found.lateLoops.count) "
                    + "first=\(found.lateLoops.first ?? "-")"]
    }

    /// The 101 `cache_keys` lines: the part builds of one cache per level over its witness loops, then their total.
    fileprivate static func cacheLines(_ entries: [PhaseGardenCurriculumEntry]) -> [String] {
        let walk: [BloomCacheWalk] = Shared.cacheWalk
        guard walk.count == entries.count else {
            return ["PROBE error cache_keys levels \(walk.count) of \(entries.count)"]
        }
        var lines: [String] = []
        var sum: Int = 0
        for (index, level) in walk.enumerated() {
            for error in level.errors { lines.append("PROBE error cache_keys \(error)") }
            lines.append("PROBE cache_keys \(entries[index].level.id) \(level.keys)")
            sum += level.keys
        }
        lines.append("PROBE cache_keys total \(sum)")
        return lines
    }

    /// The `steps` line: per kind the witness edits that change a part of it, and the edits that change one, two and
    /// three trails. An edit that could not be compiled counts as `other`.
    fileprivate static func stepsLine() -> String {
        let steps: [BloomStepRow] = Shared.stepRows
        var edits: [BloomPartKind: Int] = [:]
        var trails: [Int] = Array(repeating: 0, count: 5)
        var other: Int = 0
        for step in steps {
            if step.failure != nil { other += 1 }
            for kind in BloomPartKind.allCases where step.changes(kind) { edits[kind, default: 0] += 1 }
            if trails.indices.contains(step.trails) { trails[step.trails] += 1 }
        }
        for kind in [BloomPartKind.ground, .pollen, .cursor] { other += edits[kind, default: 0] }
        return "PROBE steps total=\(steps.count) loop=\(edits[.loop, default: 0]) flower=\(edits[.flower, default: 0]) "
            + "trail=\(edits[.trail, default: 0]) verdict=\(edits[.verdict, default: 0]) other=\(other) "
            + "trails-1/2/3=\(trails[1])/\(trails[2])/\(trails[3])"
    }

    /// The `every_tick` line: the scenes of the tick sweep (row 3) and the largest one's vertices.
    fileprivate static func everyTickLine() -> String {
        let rows: [BloomSweepRow] = Shared.tickSweep
        var largest: Int = 0
        for row in rows { largest = max(largest, row.vertexCount) }
        return "PROBE every_tick scenes=\(rows.count) largest-row3=\(largest)"
    }

    /// The `verdicts` line (tier 0: scenes with a verdict part) and the `bounds` line (every row's y range and
    /// bounding radius).
    fileprivate static func verdictAndBoundsLines(_ sweep: [BloomSweepRow]) -> [String] {
        var scenes: Int = 0
        var verdicts: Int = 0
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        var radiusMin: Double = Double.infinity
        var radiusMax: Double = -Double.infinity
        for row in sweep {
            if row.tier == 0 {
                scenes += 1
                if row.kinds.contains(.verdict) { verdicts += 1 }
            }
            lowest = min(lowest, row.lowestY)
            highest = max(highest, row.highestY)
            radiusMin = min(radiusMin, row.boundsRadius)
            radiusMax = max(radiusMax, row.boundsRadius)
        }
        let floor: String = lowest == 0 ? "0" : "\(lowest)"
        return ["PROBE verdicts parts=\(verdicts) of=\(scenes)",
                "PROBE bounds lowest-y=\(floor) highest-y=\(fixed(highest, 3)) radius-min=\(fixed(radiusMin, 3)) "
                    + "radius-max=\(fixed(radiusMax, 3))"]
    }

    /// The `gaps` line: the distances between shapes of one part, from the sizes of research D2 as the shared model
    /// holds them (`boundsAndGaps` measures them on the compiled scenes).
    fileprivate static func gapsLine() -> String {
        var line: String = "PROBE gaps"
        for gap in BloomSceneModel.gaps { line += " \(gap.name)=\(fixed(gap.value, 3))" }
        return line
    }

    /// The `memory` line (research D12): 64 bytes per CPU vertex, 24 per GPU vertex, 12 per triangle; the rules bound
    /// and the largest scene at row 0, and the largest cached part of the witness loops and of the rules bound.
    fileprivate static func memoryLine(_ sweep: [BloomSweepRow]) -> String {
        var bound: (vertices: Int, triangles: Int) = (0, 0)
        var boundPart: Int = 0
        do {
            let parts: [BloomScenePart] = try PhaseGardenSceneCompiler.rulesBoundParts(row: 0)
            bound = total(parts)
            for part in parts { boundPart = max(boundPart, part.mesh.byteSize) }
        } catch {
            return "PROBE error memory \(error)"
        }
        var scene: (vertices: Int, triangles: Int) = (0, 0)
        for row in sweep where row.tier == 0 && row.vertexCount > scene.vertices {
            scene = (row.vertexCount, row.triangleCount)
        }
        var part: Int = 0
        for level in Shared.cacheWalk { part = max(part, level.largestPartBytes) }
        return "PROBE memory bound-cpu=\(64 * bound.vertices + 12 * bound.triangles) "
            + "bound-gpu=\(24 * bound.vertices + 12 * bound.triangles) "
            + "largest-scene-cpu=\(64 * scene.vertices + 12 * scene.triangles) "
            + "largest-scene-gpu=\(24 * scene.vertices + 12 * scene.triangles) "
            + "largest-part-bytes=\(part) bound-part-bytes=\(boundPart)"
    }

    /// The `records_digest` line (the 200 records texts in catalog order, start before target) and the
    /// `counts_digest` line (per scene "<id> <start|target> <kinds> <v0> <t0> … <v3> <t3>\n").
    fileprivate static func digestLines(_ sweep: [BloomSweepRow]) -> [String] {
        var records: String = ""
        var counts: String = ""
        for (index, row) in sweep.enumerated() {
            if index % 4 == 0 {
                records += row.recordsText
                counts += "\(row.id) \(row.label) \(codes(row.kinds, row.indices))"
            }
            counts += " \(row.vertexCount) \(row.triangleCount)"
            if index % 4 == 3 { counts += "\n" }
        }
        return ["PROBE records_digest \(StableHash.sha256Hex(Array(records.utf8)))",
                "PROBE counts_digest \(StableHash.sha256Hex(Array(counts.utf8)))"]
    }

    /// The part list as contract §8 writes it: g, l, p, f<k>, t<k>, c, v, joined by commas.
    fileprivate static func codes(_ kinds: [BloomPartKind], _ indices: [Int]) -> String {
        var words: [String] = []
        for (kind, index) in zip(kinds, indices) {
            let letter: String = String(kind.rawValue.prefix(1))
            words.append(kind == .flower || kind == .trail ? "\(letter)\(index)" : letter)
        }
        return words.joined(separator: ",")
    }

    /// The vertices and triangles of `parts` together.
    fileprivate static func total(_ parts: [BloomScenePart]) -> (vertices: Int, triangles: Int) {
        var vertices: Int = 0
        var triangles: Int = 0
        for part in parts {
            vertices += part.mesh.positions.count
            triangles += part.mesh.triangleCount
        }
        return (vertices, triangles)
    }
}

/// `value` with `digits` decimals.
fileprivate func fixed(_ value: Double, _ digits: Int) -> String {
    String(format: "%.\(digits)f", value)
}
