// SnowflakeFoundrySceneProbeTests — feature R03-G24-04 T-R03G2404-012 (phase 1) and T-R03G2404-030 (phase 2)
// (FR-R03G2404-008, -009, -010; SC-R03G2404-001, -004, -008; research D5, D6, D8, D9; contract
// specs/r03-g24-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §5, §7).
//
// `promisedLines` holds the 334 lines of contract §7 in its order and formats, so that a run's log can be compared with
// the model's `probe.txt` line by line. It is built once per process from the shared walks of
// `SnowflakeFoundrySceneFixtures` (the 800 scenes at the last tick, the 1,004 scenes of row 3 at every tick, the six
// fixture scenes and the 100 witnesses), which the scene suite reads too: no scene of those walks is compiled a second
// time here. Only the pieces and the rules bound are built for the lines themselves, and the counterexample counts come
// from the kernel's frames. A thrown error, a missing row or a difference that a shared walk found becomes a
// `PROBE error <text>` line, which is outside the promised kinds; a line that cannot be built leaves its kind's count
// short.
//
// - `probeLines` prints every promised line once and asserts only the number of lines per kind.
// - `piecesAndRulesBound` builds the first eight lines again through the compiler's seams `pieceMeshes(row:)` and
//   `rulesBoundParts(row:)`, which replaced phase 1's builders, and prints only a difference (`PROBE error …`), so that
//   no line appears twice.
// - `probeCompileTimeOfTheLargestLevel` compiles sf-087's target on tier 0 once and prints `PROBE compile-ms <ms>`,
//   outside the 334. The time is printed, never asserted.
//
// Explicit types, plain loops, no clock but that one printed time, no random draw.
import Foundation
import SnowflakeFoundryCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import SnowflakeFoundryScene

/// The suite's shared walks (`entries`, `last`, `every`, `fixtureScenes`, `walks`).
fileprivate typealias Shared = SnowflakeFoundrySceneFixtures

/// A row's largest or least scene: its vertices and its "<id> <start|target>" name.
fileprivate struct ProbeExtreme {
    /// The scene's vertices.
    var vertices: Int
    /// "<id> <start|target>"; empty before the first scene.
    var name: String = ""
}

/// The probe of the Snowflake Foundry scene (see the file header).
@Suite("SnowflakeFoundrySceneProbeTests", .serialized)
struct SnowflakeFoundrySceneProbeTests {
    /// The detail rows 0 … 3.
    fileprivate static let rowCount: Int = 4
    /// The level whose target needs the most vertices on row 0.
    fileprivate static let largestLevel: String = "sf-087"

    /// The promised kinds in order with their number of lines (contract §7): 334 in all.
    fileprivate static let promisedKinds: [(kind: String, count: Int)] = [
        ("piece", 4), ("rules_bound", 4), ("scene", 206), ("rows_sum", 4), ("largest", 4), ("least", 4),
        ("cache_keys", 101), ("counterexample", 3), ("records_digest", 2), ("counts_digest", 2),
    ]

    /// The 334 lines of contract §7 in order, built once per process. Cost: the shared walks of
    /// `SnowflakeFoundrySceneFixtures` (once per process), the pieces and the rules bound. Deterministic.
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
    /// `PROBE error …` for a difference and nothing else; never fails. Cost: 120 closed meshes. Deterministic.
    @Test func piecesAndRulesBound() {
        let promised: [String] = Self.promisedLines
        for (index, line) in Self.seamLines().enumerated() {
            let expected: String = index < promised.count ? promised[index] : "(missing)"
            if line != expected { print("PROBE error seam \(index) built \"\(line)\" promised \"\(expected)\"") }
        }
    }

    /// Compiles sf-087 at its target rule and last tick on tier 0 once and prints `PROBE compile-ms <ms>` with one
    /// decimal. An error prints `PROBE error compile …`; never fails. Cost: one compile of 23,526 vertices.
    /// Deterministic but for the printed time.
    @Test func probeCompileTimeOfTheLargestLevel() {
        do {
            guard let entry = Shared.entries.first(where: { $0.level.id == Self.largestLevel }) else {
                print("PROBE error compile no \(Self.largestLevel)")
                return
            }
            let clock: ContinuousClock = ContinuousClock()
            let started: ContinuousClock.Instant = clock.now
            let snapshot: SnowflakeFoundrySceneSnapshot = try SnowflakeFoundrySceneCompiler.compile(
                entry.level, rule: entry.target, tick: entry.level.ticks, tier: 0)
            let elapsed: Duration = clock.now - started
            let milliseconds: Double = elapsed / Duration.milliseconds(1)
            print("PROBE compile-ms " + String(format: "%.1f", milliseconds))
            print("compile \(entry.level.id) vertices=\(snapshot.vertexCount)")
        } catch {
            print("PROBE error compile \(error)")
        }
    }
}

// MARK: - The promised lines

extension SnowflakeFoundrySceneProbeTests {
    /// Builds ``promisedLines``.
    fileprivate static func buildPromisedLines() -> [String] {
        var lines: [String] = seamLines()
        let entries: [SnowflakeFoundryCurriculumEntry] = Shared.entries
        guard !entries.isEmpty else { return lines + ["PROBE error catalog"] }
        let sweep: [SnowflakeFoundrySweepRow] = Shared.last
        guard sweep.count == entries.count * 2 * rowCount else {
            return lines + ["PROBE error sweep rows \(sweep.count) of \(entries.count * 2 * rowCount)"]
        }
        let ticks: [SnowflakeFoundrySweepRow] = Shared.every
        for row in sweep + Shared.fixtureScenes + ticks {
            if let problem = row.problems.first {
                lines.append("PROBE error sweep \(row.id) \(row.label) tick=\(row.tick) tier=\(row.tier) \(problem)")
            }
        }
        lines += sceneLines(sweep)
        lines += sceneLines(Shared.fixtureScenes)
        lines += rowLines(sweep)
        lines += cacheLines(entries)
        lines += counterexampleLines(entries)
        lines.append("PROBE records_digest last \(recordsDigest(sweep, every: rowCount))")
        lines.append("PROBE records_digest all \(recordsDigest(ticks, every: 1))")
        lines.append("PROBE counts_digest last \(countsDigest(sweep))")
        lines.append("PROBE counts_digest all \(countsDigest(ticks))")
        return lines
    }

    /// The 4 `piece` lines (14 pieces) and the 4 `rules_bound` lines (16 parts) through the compiler's seams, which
    /// validate every mesh closed.
    fileprivate static func seamLines() -> [String] {
        var lines: [String] = []
        for row in 0..<rowCount {
            do {
                var line: String = "PROBE piece row=\(row)"
                for piece in try SnowflakeFoundrySceneCompiler.pieceMeshes(row: row) {
                    line += " \(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)"
                }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0..<rowCount {
            do {
                let parts: [SnowflakeFoundryScenePart] = try SnowflakeFoundrySceneCompiler.rulesBoundParts(row: row)
                var vertices: Int = 0
                var triangles: Int = 0
                var largest: Int = 0
                for part in parts {
                    vertices += part.mesh.positions.count
                    triangles += part.mesh.triangleCount
                    largest = max(largest, part.mesh.positions.count)
                }
                lines.append("PROBE rules_bound row=\(row) vertices=\(vertices) triangles=\(triangles) "
                    + "parts=\(parts.count) largest=\(largest)")
            } catch {
                lines.append("PROBE error rules_bound row=\(row) \(error)")
            }
        }
        return lines
    }

    /// The `scene` lines of `rows`, which hold every scene as four rows of tiers 0 … 3 in order. Rows that do not come
    /// in such fours, or hold a failed compile, give an error line instead of their scene.
    fileprivate static func sceneLines(_ rows: [SnowflakeFoundrySweepRow]) -> [String] {
        guard rows.count % rowCount == 0 else { return ["PROBE error scene rows \(rows.count)"] }
        var lines: [String] = []
        for start in stride(from: 0, to: rows.count, by: rowCount) {
            let first: SnowflakeFoundrySweepRow = rows[start]
            var vertices: [Int] = []
            var triangles: [Int] = []
            for row in rows[start..<(start + rowCount)] {
                guard !row.kinds.isEmpty, row.id == first.id, row.label == first.label,
                      row.recordsText == first.recordsText, row.tier == vertices.count else { break }
                vertices.append(row.vertexCount)
                triangles.append(row.triangleCount)
            }
            guard vertices.count == rowCount else {
                lines.append("PROBE error scene \(first.id) \(first.label) has \(vertices.count) of 4 rows")
                continue
            }
            let records: String = StableHash.sha256Hex(Array(first.recordsText.utf8))
            lines.append("PROBE scene \(first.id) \(first.label) parts=\(first.kinds.count) "
                + "v0..v3=\(CurriculumText.joined(vertices)) t0..t3=\(CurriculumText.joined(triangles)) "
                + "records=\(records.prefix(16)) judgement=\(first.judgement)")
        }
        return lines
    }

    /// The 4 `rows_sum`, 4 `largest` and 4 `least` lines over the 200 scenes of each tier; the first scene in
    /// curriculum order wins a tie.
    fileprivate static func rowLines(_ sweep: [SnowflakeFoundrySweepRow]) -> [String] {
        var sums: [Int] = Array(repeating: 0, count: rowCount)
        var largest: [ProbeExtreme] = Array(repeating: ProbeExtreme(vertices: Int.min), count: rowCount)
        var least: [ProbeExtreme] = Array(repeating: ProbeExtreme(vertices: Int.max), count: rowCount)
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

    /// The 100 `cache_keys` lines, then their total: the part builds of one cache per level over its witness rules at
    /// every tick on row 3 (`all`), and of another at the last tick only (`last`). The total sums `all`.
    fileprivate static func cacheLines(_ entries: [SnowflakeFoundryCurriculumEntry]) -> [String] {
        let walk: [SnowflakeFoundryWitnessWalk] = Shared.walks
        guard walk.count == entries.count else {
            return ["PROBE error cache_keys levels \(walk.count) of \(entries.count)"]
        }
        var lines: [String] = []
        var sum: Int = 0
        for (index, level) in walk.enumerated() {
            if let problem = level.problems.first {
                lines.append("PROBE error cache_keys \(problem)")
            }
            let id: String = entries[index].level.id
            lines.append("PROBE cache_keys \(id) all=\(level.everyBuilds) last=\(level.lastBuilds)")
            sum += level.everyBuilds
        }
        lines.append("PROBE cache_keys total=\(sum)")
        return lines
    }

    /// The SHA-256 of the records texts of every `step`-th row, one after another.
    fileprivate static func recordsDigest(_ rows: [SnowflakeFoundrySweepRow], every step: Int) -> String {
        var text: String = ""
        for index in stride(from: 0, to: rows.count, by: step) { text += rows[index].recordsText }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line "<id> <start|target> <tick> <row> <parts> <vertices> <triangles>\n" per row.
    fileprivate static func countsDigest(_ rows: [SnowflakeFoundrySweepRow]) -> String {
        var text: String = ""
        for row in rows {
            text += "\(row.id) \(row.label) \(row.tick) \(row.tier) \(row.kinds.count) \(row.vertexCount) "
                + "\(row.triangleCount)\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    // MARK: Counterexamples

    /// The 3 `counterexample` lines, from the kernel's frames:
    /// - cx1: at sf-022's target the ice of the last frame and the cells that were ice in any frame;
    /// - cx2: at sf-041's start the judgement and the numbers of missing and of excess cells;
    /// - cx3: sf-001's target cells, the cells after turning them about the seed in six steps, and those of them
    ///   outside the mould.
    fileprivate static func counterexampleLines(_ entries: [SnowflakeFoundryCurriculumEntry]) -> [String] {
        var found: [String: SnowflakeFoundryCurriculumEntry] = [:]
        for entry in entries { found[entry.level.id] = entry }
        guard let thawed = found["sf-022"], let mixed = found["sf-041"], let corner = found["sf-001"],
              let seed = corner.level.seeds.first else { return ["PROBE error counterexample levels"] }

        let frames: [[SnowflakeFoundryCell]] = SnowflakeFoundryMould.frames(thawed.level, thawed.target)
        var ever: Set<SnowflakeFoundryCell> = []
        for frame in frames { ever.formUnion(frame) }

        let start: SnowflakeFoundryRule = mixed.level.startRule
        let ice: Set<SnowflakeFoundryCell> = Set(SnowflakeFoundryMould.frames(mixed.level, start).last ?? [])
        let wanted: Set<SnowflakeFoundryCell> = Set(mixed.level.target)
        let judgement: String = SnowflakeFoundryMould.physicalJudge(mixed.level, start).canonicalText

        var turned: Set<SnowflakeFoundryCell> = []
        for cell in corner.level.target {
            var q: Int = cell.q - seed.q
            var r: Int = cell.r - seed.r
            for _ in 0..<6 {
                turned.insert(SnowflakeFoundryCell(q: q + seed.q, r: r + seed.r))
                (q, r) = (-r, q + r)
            }
        }
        var outside: Int = 0
        for cell in turned where !SnowflakeFoundryMould.contains(corner.level, cell) { outside += 1 }

        return ["PROBE counterexample cx1 sf-022 ice=\(frames.last?.count ?? 0) ever=\(ever.count)",
                "PROBE counterexample cx2 sf-041 judgement=\(judgement) missing=\(wanted.subtracting(ice).count) "
                    + "excess=\(ice.subtracting(wanted).count)",
                "PROBE counterexample cx3 sf-001 target=\(corner.level.target.count) turned=\(turned.count) "
                    + "outside=\(outside)"]
    }
}
