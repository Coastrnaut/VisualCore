// AuroraGeodeSceneProbeTests — feature R03-G23-04 T-R03G2304-004 (phase 1) and T-R03G2304-021 (phase 2)
// (FR-R03G2304-008, -009, -010; SC-R03G2304-001, -004; research D1, D2, D4, D6, D7, D9, D13; contract
// specs/r03-g23-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §5, §7).
//
// `promisedLines` holds the 341 lines of contract §7 in its order and formats, so that a run's log can be compared with
// the model's `probe.txt` line by line. It is built once per process from the shared statics of
// `AuroraGeodeSceneFixtures` (AuroraGeodeSceneFixtures.swift: the 800-scene sweep, the five fixture scenes, the
// step rows, the cache walk, the counterexample counts), which the scene suite reads too: no scene of those walks is
// compiled a second time here. Only the pieces and the rules bound are built for the lines themselves. A thrown error
// or a missing row becomes a `PROBE error <text>` line, which is outside the promised kinds and leaves its kind's count
// short.
//
// - `probeLines` prints every promised line once and asserts only the number of lines per kind.
// - `piecesAndRulesBound` builds the first eight lines again through the compiler's seams `pieceMeshes(row:)` and
//   `rulesBoundParts(row:)`, which replaced phase 1's builders, and prints only a difference (`PROBE error …`), so that
//   no line appears twice.
// - `probeReplayCost` compiles the 411 witness settings once at tier 3, serially, and prints `PROBE replay-ms <ms>`,
//   outside the 341. The time is printed, never asserted.
//
// Explicit types, plain loops, no clock but that one printed time, no random draw.
import AuroraGeodeCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import AuroraGeodeScene

/// The suite's shared walks (`loaded`, `witnesses`, `sweep`, `fixtureScenes`, `stepRows`, `cacheWalk`,
/// `counterexampleCounts`).
fileprivate typealias Shared = AuroraGeodeSceneFixtures

/// A row's largest or least scene: its vertices and its "<id> <start|target>" name.
fileprivate struct ProbeExtreme {
    /// The scene's vertices.
    var vertices: Int
    /// "<id> <start|target>"; empty before the first scene.
    var name: String = ""
}

/// The probe of the Aurora Geode scene (see the file header).
@Suite("AuroraGeodeSceneProbeTests", .serialized)
struct AuroraGeodeSceneProbeTests {
    /// The tier every witness setting is replayed at (research D12).
    fileprivate static let replayTier: Int = 3

    /// The promised kinds in order with their number of lines (contract §7): 341 in all.
    fileprivate static let promisedKinds: [(kind: String, count: Int)] = [
        ("piece", 4), ("rules_bound", 4), ("scene", 205), ("rows_sum", 4), ("largest", 4), ("least", 4), ("bounds", 1),
        ("gaps", 1), ("cache_keys", 101), ("counterexample", 3), ("still_scene", 5), ("steps", 1),
        ("aurora_changes", 1), ("memory", 1), ("records_digest", 1), ("counts_digest", 1),
    ]

    /// The 341 lines of contract §7 in order, built once per process. Cost: the shared walks of
    /// `AuroraGeodeSceneFixtures` (once per process), the pieces and the rules bound. Deterministic.
    static let promisedLines: [String] = buildPromisedLines()

    // MARK: - Tests

    /// Prints the promised lines, once each, and asserts only how many there are of every kind. Cost: that of
    /// ``promisedLines``. Deterministic.
    @Test func probeLines() {
        let lines: [String] = Self.promisedLines
        for line in lines { print(line) }
        for (kind, count) in Self.promisedKinds {
            var found: Int = 0
            for line in lines where line.hasPrefix("PROBE \(kind) ") { found += 1 }
            #expect(found == count, "PROBE \(kind) lines")
        }
    }

    /// Compares the eight lines of the compiler's seams, built again, with the first eight promised lines; prints
    /// `PROBE error …` for a difference and nothing else; never fails. Cost: 144 small closed meshes. Deterministic.
    @Test func piecesAndRulesBound() {
        let promised: [String] = Self.promisedLines
        for (index, line) in Self.seamLines().enumerated() {
            let expected: String = index < promised.count ? promised[index] : "(missing)"
            if line != expected { print("PROBE error seam \(index) built \"\(line)\" promised \"\(expected)\"") }
        }
    }

    /// Compiles the 411 witness settings at tier 3, once each and serially, and prints `PROBE replay-ms <ms>` and a
    /// plain count line. An error prints `PROBE error replay …` and the run goes on; never fails. Cost: 411 compiles.
    /// Deterministic but for the printed time.
    @Test func probeReplayCost() {
        let entries: [AuroraGeodeCurriculumEntry]
        do {
            entries = try Shared.loaded.get().entries
        } catch {
            print("PROBE error replay \(error)")
            return
        }
        let witnesses: [[AuroraGeodeSetting]] = Shared.witnesses
        guard witnesses.count == entries.count else {
            print("PROBE error replay witnesses \(witnesses.count) of \(entries.count)")
            return
        }
        var settings: Int = 0
        var vertices: Int = 0
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for (index, entry) in entries.enumerated() {
            for setting in witnesses[index] {
                settings += 1
                do {
                    let snapshot: AuroraGeodeSceneSnapshot = try AuroraGeodeSceneCompiler.compile(
                        entry.level, setting: setting, tier: Self.replayTier)
                    vertices += snapshot.vertexCount
                } catch {
                    print("PROBE error replay \(entry.level.id) \(setting.line) \(error)")
                }
            }
        }
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = elapsed / Duration.milliseconds(1)
        print("PROBE replay-ms \(fixed(milliseconds, 1))")
        print("replay settings=\(settings) vertices=\(vertices)")
    }
}

// MARK: - The promised lines

extension AuroraGeodeSceneProbeTests {
    /// Builds ``promisedLines``.
    fileprivate static func buildPromisedLines() -> [String] {
        var lines: [String] = seamLines()
        let entries: [AuroraGeodeCurriculumEntry]
        do {
            entries = try Shared.loaded.get().entries
        } catch {
            return lines + ["PROBE error catalog \(error)"]
        }
        let sweep: [AuroraGeodeSweepRow] = Shared.sweep
        guard sweep.count == entries.count * 8 else {
            return lines + ["PROBE error sweep rows \(sweep.count) of \(entries.count * 8)"]
        }
        for row in sweep + Shared.fixtureScenes {
            if let failure = row.failure {
                lines.append("PROBE error sweep \(row.id) \(row.label) tier=\(row.tier) \(failure)")
            }
        }
        lines += sceneLines(sweep)
        lines += sceneLines(Shared.fixtureScenes)
        lines += rowLines(sweep)
        lines.append(boundsLine(sweep))
        lines.append(gapsLine())
        lines += cacheLines(entries)
        lines += counterexampleLines()
        lines += stillLines(entries, sweep)
        lines += stepLines()
        lines.append(memoryLine())
        lines += digestLines(sweep)
        return lines
    }

    /// The 4 `piece` lines (14 pieces of research D2) and the 4 `rules_bound` lines (22 parts of research D6) through
    /// the compiler's seams, which validate every mesh closed.
    fileprivate static func seamLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do {
                var line: String = "PROBE piece row=\(row)"
                for piece in try AuroraGeodeSceneCompiler.pieceMeshes(row: row) {
                    line += " \(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)"
                }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0...3 {
            do {
                let parts: [AuroraGeodeScenePart] = try AuroraGeodeSceneCompiler.rulesBoundParts(row: row)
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

    /// The `scene` lines of `rows`, which hold every scene as four rows of tiers 0 … 3 in order. Rows that do not come
    /// in such fours, or hold a failed compile, give an error line instead of their scene.
    fileprivate static func sceneLines(_ rows: [AuroraGeodeSweepRow]) -> [String] {
        guard rows.count % 4 == 0 else { return ["PROBE error scene rows \(rows.count)"] }
        var lines: [String] = []
        for start in stride(from: 0, to: rows.count, by: 4) {
            let first: AuroraGeodeSweepRow = rows[start]
            var vertices: [Int] = []
            var triangles: [Int] = []
            for row in rows[start..<(start + 4)] {
                guard row.failure == nil, row.id == first.id, row.label == first.label,
                      row.tier == vertices.count else { break }
                vertices.append(row.vertexCount)
                triangles.append(row.triangleCount)
            }
            guard vertices.count == 4 else {
                lines.append("PROBE error scene \(first.id) \(first.label) has \(vertices.count) of 4 rows")
                continue
            }
            lines.append("PROBE scene \(first.id) \(first.label) kinds=\(first.codes) "
                + "v0..v3=\(CurriculumText.joined(vertices)) t0..t3=\(CurriculumText.joined(triangles)) "
                + "records=\(first.recordsDigest.prefix(16)) judgement=\(first.judgement)")
        }
        return lines
    }

    /// The 4 `rows_sum`, 4 `largest` and 4 `least` lines over the 200 scenes of each tier; the first scene in
    /// curriculum order wins a tie.
    fileprivate static func rowLines(_ sweep: [AuroraGeodeSweepRow]) -> [String] {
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

    /// The `bounds` line: the least and greatest bounding radius and the least and greatest y over the start and
    /// target scenes on every row.
    fileprivate static func boundsLine(_ sweep: [AuroraGeodeSweepRow]) -> String {
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        var radiusMin: Double = Double.infinity
        var radiusMax: Double = -Double.infinity
        for row in sweep {
            lowest = min(lowest, row.lowestY)
            highest = max(highest, row.highestY)
            radiusMin = min(radiusMin, row.boundsRadius)
            radiusMax = max(radiusMax, row.boundsRadius)
        }
        let floor: Double = lowest == 0 ? 0 : lowest
        return "PROBE bounds radius=\(fixed(radiusMin, 3))…\(fixed(radiusMax, 3)) lowest=\(fixed(floor, 3)) "
            + "highest=\(fixed(highest, 3))"
    }

    /// The `gaps` line: the distances between shapes of one scene from the layout constants the shared model holds
    /// (`boundsAndGaps` measures them on the compiled scenes).
    fileprivate static func gapsLine() -> String {
        var line: String = "PROBE gaps"
        for gap in AuroraGeodeSceneModel.gaps { line += " \(gap.name)=\(fixed(gap.value, 3))" }
        return line
    }

    /// The 101 `cache_keys` lines: the part builds of one cache per level over its witness settings, then their total.
    fileprivate static func cacheLines(_ entries: [AuroraGeodeCurriculumEntry]) -> [String] {
        let walk: [AuroraGeodeCacheWalk] = Shared.cacheWalk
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

    /// The 3 `counterexample` lines, from the shared counts over the 411 witness settings:
    /// - cx1: the rays that leave through two facets, all rays, and the targets that need both facets of such a ray;
    /// - cx2: the edits after which a band that the moved source no longer sends to a facet is still lit there;
    /// - cx3: the settings with a dark target band and a stray band at once.
    fileprivate static func counterexampleLines() -> [String] {
        let found: AuroraGeodeCounterexampleCounts = Shared.counterexampleCounts
        return ["PROBE counterexample cx1 spills=\(found.spills) rays=\(found.rays) "
                    + "targets-needing-both=\(found.targetsNeedingBoth)",
                "PROBE counterexample cx2 stays-lit=\(found.staysLit) edits=\(found.edits)",
                "PROBE counterexample cx3 dark-and-stray=\(found.darkAndStray) settings=\(found.settings)"]
    }

    /// The 5 `still_scene` lines: the first target of every band at tier 0 (the five stills), their cache keys and
    /// their witness edits.
    fileprivate static func stillLines(_ entries: [AuroraGeodeCurriculumEntry],
                                       _ sweep: [AuroraGeodeSweepRow]) -> [String] {
        let walk: [AuroraGeodeCacheWalk] = Shared.cacheWalk
        var lines: [String] = []
        for index in Shared.pinnedIndices {
            guard entries.indices.contains(index), walk.indices.contains(index) else {
                lines.append("PROBE error still_scene index \(index)")
                continue
            }
            let target: AuroraGeodeSweepRow = sweep[index * 8 + 4]
            lines.append("PROBE still_scene \(target.id) parts=\(target.kinds.count) vertices=\(target.vertexCount) "
                + "keys=\(walk[index].keys) witness-edits=\(walk[index].settings - 1)")
        }
        return lines
    }

    /// The `steps` line (the witness edits, their turns and steps, and per kind the edits that change a part of it) and
    /// the `aurora_changes` line (how many edits change 0, 1, 2 … aurora parts). An edit that could not be compiled or
    /// that changes a part it must not change gives an error line before them.
    fileprivate static func stepLines() -> [String] {
        let steps: [AuroraGeodeStepRow] = Shared.stepRows
        let kinds: [String] = ["source", "fan", "aurora", "verdict"]
        var lines: [String] = []
        var turns: Int = 0
        var changed: [Int] = Array(repeating: 0, count: kinds.count)
        var auroras: [Int] = Array(repeating: 0, count: AuroraGeodeLevel.compassCount + 1)
        for step in steps {
            if let failure = step.failure {
                lines.append("PROBE error steps \(step.id) \(step.step) \(failure)")
                continue
            }
            if !step.unexplained.isEmpty {
                lines.append("PROBE error steps \(step.id) \(step.step) changes "
                    + step.unexplained.joined(separator: ", "))
            }
            if step.isTurn { turns += 1 }
            for (slot, kind) in kinds.enumerated() where step.changes(kind) { changed[slot] += 1 }
            if auroras.indices.contains(step.auroras) { auroras[step.auroras] += 1 }
        }
        var line: String = "PROBE steps edits=\(steps.count) turns=\(turns) steps=\(steps.count - turns)"
        for (slot, kind) in kinds.enumerated() { line += " \(kind)=\(changed[slot])" }
        lines.append(line)
        var changes: String = "PROBE aurora_changes"
        for (parts, edits) in auroras.enumerated() where edits > 0 { changes += " \(parts):\(edits)" }
        lines.append(changes)
        return lines
    }

    /// The `memory` line (research D13): the CPU bytes of a snapshot at the rules bound on rows 0 and 3, with 64 bytes
    /// per vertex and 12 per triangle.
    fileprivate static func memoryLine() -> String {
        var bytes: [Int] = []
        for row in [0, 3] {
            do {
                let parts: [AuroraGeodeScenePart] = try AuroraGeodeSceneCompiler.rulesBoundParts(row: row)
                let size: (vertices: Int, triangles: Int) = total(parts)
                bytes.append(64 * size.vertices + 12 * size.triangles)
            } catch {
                return "PROBE error memory row=\(row) \(error)"
            }
        }
        return "PROBE memory rules_bound_bytes row0=\(bytes[0]) row3=\(bytes[1])"
    }

    /// The `records_digest` line (the 200 records texts in curriculum order, start before target) and the
    /// `counts_digest` line (per scene "<id> <start|target> <v0>/<t0> <v1>/<t1> <v2>/<t2> <v3>/<t3>\n").
    fileprivate static func digestLines(_ sweep: [AuroraGeodeSweepRow]) -> [String] {
        var records: String = ""
        var counts: String = ""
        for (index, row) in sweep.enumerated() {
            if index % 4 == 0 {
                records += row.recordsText
                counts += "\(row.id) \(row.label)"
            }
            counts += " \(row.vertexCount)/\(row.triangleCount)"
            if index % 4 == 3 { counts += "\n" }
        }
        return ["PROBE records_digest \(StableHash.sha256Hex(Array(records.utf8)))",
                "PROBE counts_digest \(StableHash.sha256Hex(Array(counts.utf8)))"]
    }

    /// The vertices and triangles of `parts` together.
    fileprivate static func total(_ parts: [AuroraGeodeScenePart]) -> (vertices: Int, triangles: Int) {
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
