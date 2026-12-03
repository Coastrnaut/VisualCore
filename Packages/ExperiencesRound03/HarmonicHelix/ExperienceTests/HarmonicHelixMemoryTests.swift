// HarmonicHelixMemoryTests — feature R03-G01-09 T-R03G0109-014 (agent C) (FR-R03G0109-009; SC-R03G0109-005; US4 AC1;
// clarification 5; research D7; after AuroraLoomRegressionMemoryTests). Opening and closing never grows the game
// (iOS simulator only). 12 cycles; each opens a core (`HarmonicHelixExperienceCore.prepare(seed: 0)`, hh-001 fresh,
// quality tier 0) and draws its play twice, once with each drawing (`HarmonicHelixLitDrawing` at
// `HelixLookTable.standard.tiers[0]` with the R03-G01-05 camera, then `HarmonicHelixGeometryDrawing`), each on a host
// of its own so a memory warning never releases one drawing's objects while the other's context is current. For each
// drawing: 3 frames, `gpuParts` > 0; `UIApplication.didReceiveMemoryWarningNotification` posted, `gpuParts` == 0; 1
// frame, `gpuParts` > 0 (rebuilt); close (host destroyed), `gpuParts` == 0 and no leaked GPU object. The process
// footprint (`ProcessMemory.footprint()`) is read after each cycle and printed as
// `PROBE memory cycle=<n> footprint=<bytes>`; an unavailable reading fails with a named reason. Cycles 2 … 12 stay
// within 16 MB of cycle 1 only when `HARMONIC_HELIX_MEMORY_ISOLATED` is "1" (the footprint is process-wide, so other
// suites in the same process move it; the regression command runs this suite alone with the switch). Small 128 × 128
// frames keep the run short. No sleep, no clock, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

@Suite(.serialized) @MainActor struct HarmonicHelixMemoryTests {
    /// The number of open-draw-warn-close cycles.
    static let cycles: Int = 12
    /// The footprint bound of clarification 5: 16 MB.
    static let bound: Int = 16 * 1_048_576
    /// The seed of every core (the game is seed-independent).
    static let seed: UInt64 = 0
    /// The quality tier of every frame.
    static let tier: Int = 0
    /// The frames before the warning.
    static let framesBeforeWarning: Int = 3
    /// The frame edge in pixels.
    static let size: Int = 128
    /// Whether the footprint bound applies (the suite runs alone).
    static var isolated: Bool { ProcessInfo.processInfo.environment["HARMONIC_HELIX_MEMORY_ISOLATED"] == "1" }

    /// The readings in MB with two decimals, for the issue messages.
    static func describe(_ readings: [Int]) -> String {
        var parts: [String] = []
        for (index, bytes) in readings.enumerated() {
            parts.append(String(format: "cycle %ld: %.2f MB", index + 1, Double(bytes) / 1_048_576))
        }
        return parts.joined(separator: ", ")
    }

    /// Renders `count` frames of `host`'s scene at `size` × `size`, frame time 0.
    static func draw(_ host: RenderHost, frames count: Int) throws {
        for _ in 0..<count {
            _ = try host.renderOffscreen(width: size, height: size, time: 0)
        }
    }

    /// One drawing's part of a cycle: 3 frames, the memory warning, 1 frame, close. `gpuParts` reads the drawing's
    /// live part renderers.
    static func cycle(_ drawing: RenderScene, gpuParts: () -> Int, label: String) throws {
        let host: RenderHost = try RenderHost(scene: drawing)
        try draw(host, frames: framesBeforeWarning)
        #expect(gpuParts() > 0, "\(label): no GPU part after \(framesBeforeWarning) frames")
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(gpuParts() == 0, "\(label): \(gpuParts()) GPU parts after the memory warning")
        try draw(host, frames: 1)
        #expect(gpuParts() > 0, "\(label): the frame after the warning did not rebuild")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        host.destroy()
        #expect(gpuParts() == 0, "\(label): \(gpuParts()) GPU parts after close")
        #expect(host.resources.stats.leaked == 0, "\(label): leaked GPU objects")
    }

    // MARK: - T-R03G0109-014 (US4)

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws {
        var readings: [Int] = []
        let looks: [HelixLook] = HelixLookTable.standard.tiers
        guard Self.tier < looks.count else {
            Issue.record("the standard look table has no tier \(Self.tier)")
            return
        }
        let look: HelixLook = looks[Self.tier]
        for cycle in 1...Self.cycles {
            var core: HarmonicHelixExperienceCore = try await HarmonicHelixExperienceCore.prepare(seed: Self.seed)
            core.setQualityTier(Self.tier)
            #expect(core.levelID == "hh-001", "cycle \(cycle): opened \(core.levelID)")
            #expect(core.qualityTier == Self.tier, "cycle \(cycle): tier \(core.qualityTier)")
            let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(
                core.play.level, steps: core.playState.steps, spinTick: 0, tier: core.qualityTier)

            let lit: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                       camera: HelixSceneFraming.camera(snapshot))
            try Self.cycle(lit, gpuParts: { lit.gpuParts }, label: "cycle \(cycle) lit")
            #expect(lit.fallbackReason == nil, "cycle \(cycle) lit: \(lit.fallbackReason ?? "")")

            let geometry: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
            try Self.cycle(geometry, gpuParts: { geometry.gpuParts }, label: "cycle \(cycle) geometry")
            #expect(geometry.failureReason == nil, "cycle \(cycle) geometry: \(geometry.failureReason ?? "")")

            guard let footprint: Int = ProcessMemory.footprint() else {
                let message: String = "cycle \(cycle): ProcessMemory.footprint() gave no reading (task_info refused); "
                    + "readings so far: \(Self.describe(readings))"
                Issue.record(Comment(rawValue: message))
                return
            }
            print("PROBE memory cycle=\(cycle) footprint=\(footprint)")
            readings.append(footprint)
        }
        print("harmonic-helix memory: \(Self.describe(readings))")
        #expect(readings.count == Self.cycles, "\(readings.count) readings: \(Self.describe(readings))")
        guard let first: Int = readings.first else { return }
        guard Self.isolated else {
            print("harmonic-helix memory: footprint bound not applied (not isolated; run "
                  + "scripts/harmonic_helix_regression.py --only memory)")
            return
        }
        for index in 1..<readings.count {
            let drift: Int = readings[index] - first
            let note: String = "cycle \(index + 1) is \(drift) bytes from cycle 1 (bound \(Self.bound)): "
                + Self.describe(readings)
            #expect(abs(drift) <= Self.bound, Comment(rawValue: note))
        }
    }
}
#endif
