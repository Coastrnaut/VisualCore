// TimeLockLabyrinthSceneProbeTests — feature R03-G20-04 T-R03G2004-012 (phase 1) and T-R03G2004-028 (phase 2;
// FR-R03G2004-009, -010; contract specs/r03-g20-04-procedural-geometry-scene-compiler/contracts/scene.md §5). A
// non-failing probe: it asserts nothing and only prints; a thrown error is printed as `PROBE error <text>`.
//
// The 343 promised lines are `TimeLockLabyrinthSceneTests.promisedProbeLines`, built once per process from the scene
// suite's shared walks; the probe walks nothing twice.
// - `piecesAndRulesBound` prints the 241 lines other than `cache_keys` and `steps`, builds the first eight (the phase-1
//   lines) again through the compiler's seams `pieceMeshes(row:)` and `rulesBoundParts(row:)`, and prints only a
//   difference, as `PROBE error phase-1 …`.
// - `probeCacheAndSteps` prints the 101 `cache_keys` lines and the `steps` line, compiles the 462 witness settings once
//   at tier 3 and prints `PROBE replay-all-ms <ms>`, outside the 343.
// The log is compared with the model's `probe.txt` by the shell step of contract §5; the order is not promised.
//
// Explicit types, plain loops, no time assertion, no random draw.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
@testable import TimeLockLabyrinthScene

/// The probe of the Time-Lock Labyrinth scene (non-failing; see the file header).
@Suite("TimeLockLabyrinthSceneProbeTests", .serialized)
struct TimeLockLabyrinthSceneProbeTests {
    /// The number of promised lines (contract §5).
    static let promisedCount: Int = 343
    /// The tier of the full replay.
    static let replayTier: Int = 3

    /// Whether `line` belongs to `probeCacheAndSteps`: the `cache_keys` and `steps` kinds and their errors.
    static func isCacheOrStep(_ line: String) -> Bool {
        line.hasPrefix("PROBE cache_keys ") || line.hasPrefix("PROBE steps ")
            || line.hasPrefix("PROBE error cache_keys ")
    }

    /// Prints the 241 promised lines that need no witness replay and, only on a difference, an error line for a
    /// phase-1 line built again; never fails.
    @Test func piecesAndRulesBound() {
        let promised: [String] = TimeLockLabyrinthSceneTests.promisedProbeLines
        if promised.count != Self.promisedCount { print("PROBE error promised \(promised.count)") }
        for line in promised where !Self.isCacheOrStep(line) { print(line) }
        for (index, line) in TimeLockLabyrinthSceneTests.pieceLines().enumerated() {
            let expected: String = index < promised.count ? promised[index] : "(missing)"
            if line != expected { print("PROBE error phase-1 \(index): \"\(line)\", promised \"\(expected)\"") }
        }
    }

    /// Prints the 101 `cache_keys` lines and the `steps` line, then compiles the 462 witness settings at tier 3 at
    /// their focus ticks, serially and once each with the public `compile`, and prints `PROBE replay-all-ms <ms>` and a
    /// plain count line; an error is printed and the run goes on; never fails.
    @Test func probeCacheAndSteps() {
        for line in TimeLockLabyrinthSceneTests.promisedProbeLines where Self.isCacheOrStep(line) { print(line) }
        let entries: [LabyrinthCurriculumEntry] = TimeLockLabyrinthSceneTests.entries
        let witnesses: [[LabyrinthPatterns]] = TimeLockLabyrinthSceneTests.witnesses
        var settings: Int = 0
        var vertices: Int = 0
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for (index, walk) in witnesses.enumerated() {
            let level: TimeLockLabyrinthLevel = entries[index].level
            for patterns in walk {
                settings += 1
                let tick: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, patterns)
                do throws(TimeLockLabyrinthSceneError) {
                    let snapshot: LabyrinthSceneSnapshot = try TimeLockLabyrinthSceneCompiler.compile(
                        level, patterns: patterns, tick: tick, tier: Self.replayTier)
                    vertices += snapshot.vertexCount
                } catch {
                    print("PROBE error replay-all \(level.id) \(patterns.line) \(error)")
                }
            }
        }
        let elapsed: Double = TimeLockLabyrinthSceneTests.milliseconds(clock.now - started)
        print("PROBE replay-all-ms \(String(format: "%.1f", elapsed))")
        print("scene-tests replay-all settings=\(settings) vertices=\(vertices)")
    }
}
