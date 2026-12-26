// PendulumTimeglassSceneProbeTests — feature R03-G19-04 T-R03G1904-008 (phase 1, agent E1; installed at
// T-R03G1904-009) and T-R03G1904-024 (phase 2, agent E) (FR-R03G1904-010; research D1, D2, D6, D7, D14; contract
// specs/r03-g19-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §5, §6; spec §Model predictions,
// Pieces; checklist CHK002, CHK013, CHK025, CHK047 … CHK050). A non-failing probe: it asserts nothing and only
// prints PROBE lines; a thrown error is printed as `PROBE error <text>`.
//
// Phase 2 (through the scene compiler): the probe prints `PendulumTimeglassSceneTests.promisedProbeLines`, the 342
// lines of contract §5, and `PROBE replay-all-ms`. The 342 lines are computed once per process in the scene suite
// (the sweep, the tick sweep, the fixtures, `stepRows` and one `TimeglassSceneCache` per level over its witness
// settings, the 1,795-key cache walk); the probe reads that static and runs no second sweep, no second cache run and
// no second step walk (analyze A1). Line ownership (contract §5):
// - `piecesAndRulesBound` prints the 240 lines that need no witness walk: every kind of the table but `cache_keys`
//   and `steps`, in table order. Its first eight are the phase-1 lines (`PROBE piece` and `PROBE rules_bound`, rows
//   0 … 3); the test builds them once more through the compiler's seams `PendulumTimeglassSceneCompiler.
//   pieceMeshes(row:)` and `rulesBoundParts(row:)` (which replaced phase 1's inline copies of the part builders) and
//   prints `PROBE error phase-1 <k> …` only when one differs from its promised line.
// - `probeCacheAndSteps` prints the 101 `cache_keys` lines and the `steps` line of the same static, then compiles
//   the 466 witness settings of the 100 curriculum levels (the starts included) at tier 3 at their focus ticks,
//   serially and once each, with the public `compile` (a fresh cache per scene), and prints
//     PROBE replay-all-ms <ms>
//   followed by the plain line `replay-all settings=<n> failed=<n> vertices=<sum>` (research D14's cost bound;
//   813,161 vertices at row 3 by the model). The time is printed only, never asserted; it is outside the 342.
// 240 + 101 + 1 = 342. A `PROBE error cache_keys` line of the static goes with the cache lines, any other error line
// with the 240; a promised count other than 342 prints `PROBE error promised <n>`.
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import PendulumTimeglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PendulumTimeglassScene

/// The probe of the Pendulum Timeglass scene (non-failing; see the file header).
@Suite("PendulumTimeglassSceneProbeTests", .serialized)
struct PendulumTimeglassSceneProbeTests {
    /// The tier every witness setting is replayed at (research D14).
    static let replayTier: Int = 3

    /// The number of promised lines (contract §5).
    static let promisedCount: Int = 342

    /// "<vertices>/<triangles>" of `mesh`. Cost: O(1).
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// Whether `line` belongs to `probeCacheAndSteps` (the `cache_keys` and `steps` kinds and their errors).
    /// Cost: O(1).
    static func isCacheOrStep(_ line: String) -> Bool {
        line.hasPrefix("PROBE cache_keys ") || line.hasPrefix("PROBE steps ")
            || line.hasPrefix("PROBE error cache_keys")
    }

    /// The eight phase-1 lines through the compiler's seams, in the promised order: `PROBE piece` rows 0 … 3 (the
    /// 15 pieces of research D2), then `PROBE rules_bound` rows 0 … 3 (the 18 parts of research D6, contract §3).
    /// Every piece and part is validated closed by the seams. A thrown error becomes a `PROBE error` line in place of
    /// its line. Cost: 4 × (15 pieces + 18 rules-bound parts). Deterministic.
    static func phaseOneLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do throws(PendulumTimeglassSceneError) {
                let pieces: [(name: String, mesh: Mesh)] = try PendulumTimeglassSceneCompiler.pieceMeshes(row: row)
                var line: String = "PROBE piece row=\(row)"
                for piece in pieces { line += " \(piece.name)=\(counts(piece.mesh))" }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0...3 {
            do throws(PendulumTimeglassSceneError) {
                let parts: [TimeglassScenePart] = try PendulumTimeglassSceneCompiler.rulesBoundParts(row: row)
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

    /// Prints the 240 promised lines that need no witness walk (contract §5, table order) and, only on a difference,
    /// `PROBE error phase-1 <k>` for a seam line that differs from its promised line; never fails.
    @Test func piecesAndRulesBound() {
        let promised: [String] = PendulumTimeglassSceneTests.promisedProbeLines
        if promised.count != Self.promisedCount { print("PROBE error promised \(promised.count)") }
        for line in promised where !Self.isCacheOrStep(line) { print(line) }
        let own: [String] = Self.phaseOneLines()
        for index in 0..<own.count {
            let expected: String = index < promised.count ? promised[index] : "(missing)"
            if own[index] != expected {
                print("PROBE error phase-1 \(index) seam \"\(own[index])\" promised \"\(expected)\"")
            }
        }
    }

    /// Prints the 101 `cache_keys` lines and the `steps` line of the promised static, then compiles the 466 witness
    /// settings at tier 3 at their focus ticks, serially and once each, and prints `PROBE replay-all-ms <ms>` and the
    /// plain `replay-all` count line (research D14; printed only, outside the 342). A thrown error prints `PROBE error
    /// replay-all <id> setting <k> <error>` and the run goes on; never fails.
    @Test func probeCacheAndSteps() {
        let promised: [String] = PendulumTimeglassSceneTests.promisedProbeLines
        for line in promised where Self.isCacheOrStep(line) { print(line) }
        guard let curriculum = try? PendulumTimeglassSceneTests.loaded.get() else {
            print("PROBE error replay-all catalog does not load")
            return
        }
        let entries: [TimeglassCurriculumEntry] = curriculum.entries
        let witnesses: [[TimeglassSchedule]] = PendulumTimeglassSceneTests.witnesses
        guard witnesses.count == entries.count else {
            print("PROBE error replay-all witnesses \(witnesses.count) for \(entries.count) levels")
            return
        }
        var settings: Int = 0
        var failed: Int = 0
        var vertices: Int = 0
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for index in 0..<entries.count {
            let level: PendulumTimeglassLevel = entries[index].level
            for (step, schedule) in witnesses[index].enumerated() {
                settings += 1
                let tick: Int = PendulumTimeglassSceneCompiler.focusTick(level, schedule)
                do throws(PendulumTimeglassSceneError) {
                    let snapshot: TimeglassSceneSnapshot = try PendulumTimeglassSceneCompiler.compile(
                        level, schedule: schedule, tick: tick, tier: Self.replayTier)
                    vertices += snapshot.vertexCount
                } catch {
                    failed += 1
                    print("PROBE error replay-all \(level.id) setting \(step) \(error)")
                }
            }
        }
        let elapsed: Double = PendulumTimeglassSceneTests.milliseconds(clock.now - started)
        print("PROBE replay-all-ms \(String(format: "%.1f", elapsed))")
        print("replay-all settings=\(settings) failed=\(failed) vertices=\(vertices)")
    }
}
