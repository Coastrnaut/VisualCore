// PhotonOrchardSceneProbeTests — feature R03-G17-04 T-R03G1704-009 (phase 1, drafted by agent E1) and T-R03G1704-023
// (phase 2, lead; drafted by agent E) (FR-R03G1704-010; research D2, D4, D6, D14; contract
// specs/r03-g17-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §5; spec §Model predictions, Pieces,
// §Replay strategy; checklist CHK002, CHK012, CHK015, CHK029). A non-failing probe: it asserts nothing and only prints
// PROBE lines; a thrown error is printed as `PROBE error <text>`.
//
// Phase 2 (through the compiler): the phase-1 helpers are gone. The 13 pieces and the 17 rules-bound parts come from
// `PhotonOrchardSceneCompiler.pieceMeshes(row:)` and `rulesBoundParts(row:)` and print exactly as phase 1 did, per
// detail row k = 0 … 3:
//   PROBE piece row=<k> ground=<v>/<t> leaf=… lantern=… prism-body=… pointer-sphere=… pointer-cube=…
//         crystal=… badge-min=… badge-max=… tube-p0=… tube-p1=… tube-p8=… crown=…
//   PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=17 largest=<v>
// These 8 lines are compared with the first 8 of `PhotonOrchardSceneTests.promisedProbeLines` (a difference prints
// `PROBE error promised line <i> …`), then the other 328 promised lines are printed in order, so a passing run prints
// the 336 lines of contract §5 exactly once. The promised lines are the scene suite's shared, once-per-process value:
// the probe runs no second sweep and no second cache run.
//
// Outside the 336 (research D14, printed only): `PROBE replay-all-ms <ms>`, the wall time of compiling every witness
// setting (the start and every turn of the 100 catalog witnesses, 518 settings) twice at tier 3 on one thread,
// comparing the two snapshots and reading the first one's scene digest. A second compile that differs, or a setting
// count other than 518, prints a `PROBE error replay-all …` line. With the measurement in the first test its printed
// duration passed 30 s (38.4 s at implement), so the measurement is the suite's second test, `probeReplayAllCost`
// (plan §Host SwiftPM commands); the suite is serialized so the measurement never overlaps the shared sweep.
import Foundation
import PhotonOrchardCore
import Testing
import VisualCoreScenes
@testable import PhotonOrchardScene

/// The probe of the Photon Orchard scene (non-failing, serialized; see the file header).
@Suite("PhotonOrchardSceneProbeTests", .serialized)
struct PhotonOrchardSceneProbeTests {
    /// "<vertices>/<triangles>" of `mesh`. Cost: O(1).
    static func counts(_ mesh: Mesh) -> String {
        "\(mesh.positions.count)/\(mesh.triangleCount)"
    }

    /// The `PROBE error` text of a compiler error raised while building row `row`'s `what` ("piece" or
    /// "rules_bound"): "<what> row=<k> <part>: <reason>" for a mesh failure (phase 1's form), else the error itself.
    /// Cost: O(1).
    static func errorText(_ error: PhotonOrchardSceneError, what: String, row: Int) -> String {
        if case let .mesh(part, reason) = error { return "PROBE error \(what) row=\(row) \(part): \(reason)" }
        return "PROBE error \(what) row=\(row) \(error)"
    }

    /// The 8 phase-1 lines through the compiler: the `PROBE piece` line of rows 0 … 3, then the `PROBE rules_bound`
    /// line of rows 0 … 3 (a failure gives a `PROBE error` line in its place). Cost: O(the pieces and the rules bound
    /// of four rows). Deterministic.
    static func phaseOneLines() -> [String] {
        var lines: [String] = []
        for row in 0...3 {
            do throws(PhotonOrchardSceneError) {
                var line: String = "PROBE piece row=\(row)"
                for piece in try PhotonOrchardSceneCompiler.pieceMeshes(row: row) {
                    line += " \(piece.name)=\(Self.counts(piece.mesh))"
                }
                lines.append(line)
            } catch {
                lines.append(Self.errorText(error, what: "piece", row: row))
            }
        }
        for row in 0...3 {
            do throws(PhotonOrchardSceneError) {
                let parts: [PhotonScenePart] = try PhotonOrchardSceneCompiler.rulesBoundParts(row: row)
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
                lines.append(Self.errorText(error, what: "rules_bound", row: row))
            }
        }
        return lines
    }

    /// Compiles every witness setting (518) twice at tier 3 on one thread, compares the two snapshots and reads the
    /// first one's scene digest; returns the elapsed milliseconds and the `PROBE error` lines (a second compile that
    /// differs, a compile that throws, a setting count other than 518, a catalog that does not load). Cost: 1,036
    /// compiles and 518 scene digests (research D14). Deterministic apart from the measured time.
    static func replayAll() -> (milliseconds: Double, errors: [String]) {
        var errors: [String] = []
        guard let curriculum = try? PhotonOrchardSceneTests.loaded.get() else {
            return (0, ["PROBE error replay-all catalog"])
        }
        let entries: [PhotonCurriculumEntry] = curriculum.entries
        let witnesses: [[PhotonSetting]] = PhotonOrchardSceneTests.witnesses
        var settings: Int = 0
        var digests: Int = 0
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for (index, witness) in witnesses.enumerated() where index < entries.count {
            let level: PhotonOrchardLevel = entries[index].level
            for setting in witness {
                settings += 1
                do throws(PhotonOrchardSceneError) {
                    let first: PhotonSceneSnapshot = try PhotonOrchardSceneCompiler.compile(level, setting: setting,
                                                                                            tier: 3)
                    let second: PhotonSceneSnapshot = try PhotonOrchardSceneCompiler.compile(level, setting: setting,
                                                                                             tier: 3)
                    if first != second {
                        errors.append("PROBE error replay-all \(level.id) \(setting.line): the second compile differs")
                    }
                    if first.digest.count == 64 { digests += 1 }
                } catch {
                    errors.append("PROBE error replay-all \(level.id) \(setting.line): \(error)")
                }
            }
        }
        let elapsed: Duration = clock.now - started
        if settings != 518 || digests != settings {
            errors.append("PROBE error replay-all settings=\(settings) digests=\(digests)")
        }
        return (PhotonOrchardSceneTests.milliseconds(elapsed), errors)
    }

    /// Prints the 336 promised lines of contract §5 (the 8 phase-1 lines through the compiler, checked against the
    /// promised list's first 8, then the other 328); never fails.
    @Test func piecesAndRulesBound() {
        let direct: [String] = Self.phaseOneLines()
        for line in direct { print(line) }
        let promised: [String] = PhotonOrchardSceneTests.promisedProbeLines
        for (index, line) in direct.enumerated() where index >= promised.count || promised[index] != line {
            let other: String = index < promised.count ? promised[index] : "missing"
            print("PROBE error promised line \(index) differs: \(other)")
        }
        for line in promised.dropFirst(direct.count) { print(line) }
    }

    /// Prints `PROBE replay-all-ms` (research D14): every witness setting compiled twice at tier 3 plus its digests;
    /// never fails.
    @Test func probeReplayAllCost() {
        let replay: (milliseconds: Double, errors: [String]) = Self.replayAll()
        for line in replay.errors { print(line) }
        print("PROBE replay-all-ms \(String(format: "%.3f", replay.milliseconds))")
    }
}
