// WavefrontWeaverSceneProbeTests — feature R03-G18-04 T-R03G1804-010 (phase 1, agent E1; installed at
// T-R03G1804-011) and T-R03G1804-026 (phase 2, agent E) (FR-R03G1804-010; research D1 … D7, D14; contract
// specs/r03-g18-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §5, §6; spec §Model predictions;
// checklist CHK023, CHK035 … CHK038). A non-failing probe: it asserts nothing and only prints PROBE lines; a thrown
// error is printed as `PROBE error <text>`.
//
// Phase 2 (through the scene compiler): `piecesAndRulesBound` prints `WavefrontWeaverSceneTests.promisedProbeLines`,
// the 340 lines of contract §5, in their order. Those lines are computed once per process in the scene suite (the
// sweep, the fixtures, the witness scenes, the crest search and one cache run per level); the probe reads them and
// runs no second sweep and no second cache run. Their first eight lines are the phase-1 lines (`PROBE piece` and
// `PROBE rules_bound`, rows 0 … 3), built by the compiler's seams `WavefrontWeaverSceneCompiler.pieceMeshes(row:)`
// and `rulesBoundParts(row:)`; the probe builds them once more through the same seams and prints `PROBE error
// phase-1 <k> …` only when one differs from the promised line (it never does: both read the same seams).
//
// The replay cost of research D14 is printed outside the 340: `probeReplayAllCost` compiles every witness state of
// the 100 curriculum levels (515 states, the starts included) twice at tier 3 with
// `WavefrontWeaverSceneCompiler.compile`, takes both scene digests and prints
//   PROBE replay-all-ms <ms>
// followed by the plain line `replay-all states=<n> equal=<n> distinct=<n> per-level-distinct=<n>` (states whose two
// compiles agree in snapshot and digest; distinct digests over all states; and summed over the levels). It is a
// test of its own because the probe test with it passed 30 s at the draft run (2026-12-26: 21.4 s for the 340 lines,
// 27.0 s for the replay; plan §Host SwiftPM commands). The time is printed only, never asserted.
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays, no random draw.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

/// The probe of the Wavefront Weaver scene (non-failing; see the file header).
@Suite("WavefrontWeaverSceneProbeTests", .serialized)
struct WavefrontWeaverSceneProbeTests {
    /// The tier every witness state is replayed at (research D14).
    static let replayTier: Int = 3

    /// "<vertices>/<triangles>" of `mesh`. Cost: O(1).
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// The eight phase-1 lines through the compiler's seams, in the promised order: `PROBE piece` rows 0 … 3, then
    /// `PROBE rules_bound` rows 0 … 3. A thrown error becomes a `PROBE error` line in place of its line.
    /// Cost: 4 × (12 pieces + 12 rules-bound parts). Deterministic.
    static func phaseOneLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do throws(WavefrontWeaverSceneError) {
                let pieces: [(name: String, mesh: Mesh)] = try WavefrontWeaverSceneCompiler.pieceMeshes(row: row)
                var line: String = "PROBE piece row=\(row)"
                for piece in pieces { line += " \(piece.name)=\(counts(piece.mesh))" }
                lines.append(line)
            } catch {
                lines.append("PROBE error piece row=\(row) \(error)")
            }
        }
        for row in 0...3 {
            do throws(WavefrontWeaverSceneError) {
                let parts: [WavefrontScenePart] = try WavefrontWeaverSceneCompiler.rulesBoundParts(row: row)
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

    /// Prints the 340 promised phase-2 lines (contract §5) and, only on a difference, `PROBE error phase-1 <k>` for a
    /// seam line that differs from its promised line; never fails.
    @Test func piecesAndRulesBound() {
        let promised: [String] = WavefrontWeaverSceneTests.promisedProbeLines
        for line in promised { print(line) }
        let own: [String] = Self.phaseOneLines()
        for index in 0..<own.count {
            let expected: String = index < promised.count ? promised[index] : "(missing)"
            if own[index] != expected {
                print("PROBE error phase-1 \(index) seam \"\(own[index])\" promised \"\(expected)\"")
            }
        }
    }

    /// Compiles every witness state (515) twice at tier 3 with its two scene digests and prints `PROBE
    /// replay-all-ms <ms>` and the plain `replay-all` count line (research D14; printed only, outside the 340); a
    /// thrown error prints `PROBE error replay-all <id> state <k> <error>` and the run goes on; never fails.
    @Test func probeReplayAllCost() {
        guard let curriculum = try? WavefrontWeaverSceneTests.loaded.get() else {
            print("PROBE error replay-all catalog does not load")
            return
        }
        let entries: [WeaveCurriculumEntry] = curriculum.entries
        let witnesses: [[WeaveState]] = WavefrontWeaverSceneTests.witnesses
        guard witnesses.count == entries.count else {
            print("PROBE error replay-all witnesses \(witnesses.count) for \(entries.count) levels")
            return
        }
        var states: Int = 0
        var equal: Int = 0
        var digests: Set<String> = []
        var perLevelDistinct: Int = 0
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for index in 0..<entries.count {
            let level: WavefrontWeaverLevel = entries[index].level
            var levelDigests: Set<String> = []
            for (step, state) in witnesses[index].enumerated() {
                states += 1
                do throws(WavefrontWeaverSceneError) {
                    let first: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(
                        level, state: state, tier: Self.replayTier)
                    let second: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(
                        level, state: state, tier: Self.replayTier)
                    let firstDigest: String = first.digest
                    let secondDigest: String = second.digest
                    if first == second && firstDigest == secondDigest { equal += 1 }
                    digests.insert(firstDigest)
                    levelDigests.insert(firstDigest)
                } catch {
                    print("PROBE error replay-all \(level.id) state \(step) \(error)")
                }
            }
            perLevelDistinct += levelDigests.count
        }
        let elapsed: Double = WavefrontWeaverSceneTests.milliseconds(clock.now - started)
        print("PROBE replay-all-ms \(String(format: "%.1f", elapsed))")
        print("replay-all states=\(states) equal=\(equal) distinct=\(digests.count) "
            + "per-level-distinct=\(perLevelDistinct)")
    }
}
