// PresenterChecks — feature R03-G05-10 T-R03G0510-002 (agent A) (FR-R03G0510-012; research R2, lift P2;
// contracts/api.md). The presenter test bodies the four round-three games repeated with only the nudge and a few
// per-game values changed: the first frame and its probes, every tier keeping the digest, the deactivation that
// leaves no GL object, the memory warning, and the 12 open-draw-close cycles of SC-003. Over `ExperienceShellKit`
// (lift P1); issues go to the kit's `record` with the games' texts; no test framework is imported. A check throws
// what the shell, the engine or a kit precondition throws (the games' `try`). No clock, no random source.
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

/// The shared presenter test bodies of the round-three games (test support; lift P2).
///
/// Cost: each check opens one shell (twelve for ``memoryCycles(_:nudge:cycles:bound:isolatedKey:)``) and draws a
/// few small frames. Deterministic apart from the process footprint readings.
@MainActor
public enum PresenterChecks {
    /// What the opening check expects of the presenter's frame probes.
    ///
    /// Cost: O(1).
    public enum ExpectedProbes: Sendable {
        /// Exactly these probes, in order (Harmonic Helix: `HarmonicHelixFrameProbes.probes`); the issue is
        /// "probes <names> are the declared backdrop probes".
        case exact([FrameProbe])
        /// These names in order, each declaring `colorClass`, and the probes as name → class equal to `declared`
        /// (Ripple Clockwork, Prism Symphony, Harmonic Archipelago).
        case named([String], colorClass: String, declared: [String: String])
    }

    /// `openingDrawsTheFirstLevel`: a live frame on a laid-out host is non-blank; the core opens `openingID`
    /// unsolved; the probes are the expected ones, each a `FrameColorClass` the frame shows; after `win(shell, 1)`
    /// the outcome is `solvedCode` and the same probes hold. Prints `PROBE presenter-first-frame …`.
    /// Cost: two live frames and one witness.
    public static func opening<P>(_ kit: ExperienceShellKit<P>, openingID: String, solvedCode: String,
                                  probes expected: ExpectedProbes,
                                  win: ExperienceShellKit<P>.Win) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.laidOutHost(shell.scene)
        kit.expect(shell.isSetUp, "the presenter was set up by the host")
        kit.expect(kit.drawLive(host), "a live frame was drawn")
        let live: ExperienceShellKit<P>.LivePixels = kit.livePixels(host)
        kit.expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height),
                   "the first frame is blank")
        kit.expect(host.lastError == nil, "\(String(describing: host.lastError))")

        let core: P.Core = try kit.core(shell)
        let levelID: String = try kit.levelID(shell)
        kit.expect(levelID == openingID, "opened \(levelID)")
        kit.expect(core.outcome == nil, "\(openingID) is not solved at the opening")

        let probes: [FrameProbe] = shell.frameProbes
        var names: [String] = []
        for probe in probes {
            names.append(probe.name)
            kit.expect(FrameColorClass(rawValue: probe.expected) != nil, "\(probe.name): class \(probe.expected)")
            if case .named(_, let colorClass, _) = expected {
                kit.expect(probe.expected == colorClass, "\(probe.name): declared \(probe.expected)")
            }
        }
        switch expected {
        case .exact(let wanted):
            kit.expect(probes == wanted, "probes \(names) are the declared backdrop probes")
        case .named(let wantedNames, _, let wantedClasses):
            kit.expect(names == wantedNames, "probes \(names)")
            let declared: [String: String] = kit.probeClasses(probes)
            kit.expect(declared == wantedClasses, "probes \(declared) are the declared backdrop probes")
        }
        let mismatches: [String] = kit.probeMismatches(probes, rgba: live.rgba, width: live.width,
                                                       height: live.height)
        kit.expect(mismatches.isEmpty, "opening probes: " + mismatches.joined(separator: "; "))

        try win(shell, 1)
        kit.expect(kit.drawLive(host), "a frame after the win")
        let won: ExperienceShellKit<P>.LivePixels = kit.livePixels(host)
        let after: [FrameProbe] = shell.frameProbes
        kit.expect(after == probes, "the backdrop probes hold after the win")
        let solved: P.Core = try kit.core(shell)
        kit.expect(solved.outcome?.code == solvedCode, "\(openingID) is solved")
        let wonMismatches: [String] = kit.probeMismatches(after, rgba: won.rgba, width: won.width,
                                                          height: won.height)
        kit.expect(wonMismatches.isEmpty, "solved probes: " + wonMismatches.joined(separator: "; "))
        print("PROBE presenter-first-frame level=\(levelID) probes=\(names.joined(separator: ","))")
        try kit.close(shell, host, label: "first frame")
    }

    /// `everyTierKeepsTheDigest`: after the nudge, tiers 0 ..< `Core.qualityTiers` each draw a non-blank frame
    /// and keep the digest, the engine and the core (`coreTier`) take the tier, and the tier one past the last is
    /// refused with `invalidTier(n, tiers: n)` and keeps the digest. Cost: one frame per tier.
    public static func tiers<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge,
                                coreTier: (P.Core) -> Int) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "tiers")
        let digest: String = try kit.digest(shell)
        let tiers: Int = P.Core.qualityTiers
        kit.expect(shell.qualityProfile.count == tiers, "\(spelled(tiers)) quality levels")
        for tier in 0..<tiers {
            try shell.setQualityTier(tier)
            kit.expect(shell.engine.qualityTier == tier, "tier \(tier) taken")
            kit.expect(coreTier(try kit.core(shell)) == tier, "the core's tier \(tier)")
            let image: StillImage = try kit.still(host)
            kit.expect(kit.nonBlank(image), "tier \(tier): blank frame")
            kit.expect(try kit.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        let refused: ExperienceError? = kit.refusal { try shell.setQualityTier(tiers) }
        kit.expect(refused == .invalidTier(tiers, tiers: tiers), "tier \(tiers): \(String(describing: refused))")
        kit.expect(try kit.digest(shell) == digest, "a refused tier keeps the digest")
        try kit.close(shell, host, label: "tiers")
    }

    /// `deactivationLeavesNoLiveGLObject`: a live frame, GL objects and diagnostics while open, then the close
    /// leaves nothing live or leaked, drops the state and empties the summary. Cost: one live frame.
    public static func deactivation<P>(_ kit: ExperienceShellKit<P>) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.laidOutHost(shell.scene)
        kit.expect(kit.drawLive(host), "a live frame was drawn")
        kit.expect(host.resources.stats.liveTotal > 0, "the drawing holds GL objects while open")
        let open: GPUResourceCounts? = shell.diagnostics.gpu
        kit.expect((open?.objects ?? 0) > 0, "diagnostics while open: \(String(describing: open))")
        try kit.close(shell, host, label: "deactivation")
        kit.expect(shell.engine.core == nil, "the state was dropped")
        kit.expect(shell.accessibilitySummary.isEmpty, "no summary without a state")
    }

    /// `aMemoryWarningThenCloseLeavesNoLiveGLObject`: after the nudge and a frame, the system memory warning and
    /// `shedCaches()` grow no GL object, the next frame is non-blank, the digest is kept, nothing leaks; prints
    /// `PROBE presenter-memory-warning …`. Cost: two frames.
    public static func memoryWarning<P>(_ kit: ExperienceShellKit<P>,
                                        nudge: ExperienceShellKit<P>.Nudge) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        kit.send(shell, [try nudge(shell)], label: "warning")
        _ = try kit.still(host)
        let digest: String = try kit.digest(shell)
        let before: Int = host.resources.stats.liveTotal
        kit.expect(before > 0, "the drawing holds GL objects before the warning")
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        try shell.shedCaches()
        let shed: Int = host.resources.stats.liveTotal
        kit.expect(shed <= before, "the warning grew the GL objects: \(shed) after \(before)")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the warning is blank")
        kit.expect(try kit.digest(shell) == digest, "the warning changed the digest")
        kit.expect(host.resources.stats.leaked == 0, "leaked GL objects after the warning")
        print("PROBE presenter-memory-warning live-before=\(before) live-after=\(shed)")
        try kit.close(shell, host, label: "memory warning")
    }

    /// `twelveOpenCloseCyclesStayWithinTwoMiB` (SC-003): `cycles` open-draw-nudge-draw-close cycles, each frame
    /// non-blank and each close clean; the footprint after each cycle is printed as `PROBE presenter-memory
    /// cycle=<n> footprint=<bytes>`; the growth from the first to the last reading must stay under `bound` only
    /// when the environment switch `isolatedKey` is "1" (the caller passes `FootprintCycles.isolatedKey(game:)`).
    /// A missing footprint reading records the issue and ends the check. Cost: `cycles` shells and two frames each.
    public static func memoryCycles<P>(_ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge,
                                       cycles: Int = 12, bound: Int = 2 * 1_048_576,
                                       isolatedKey: String) async throws {
        let isolated: Bool = ProcessInfo.processInfo.environment[isolatedKey] == "1"
        var readings: [Int] = []
        for cycle in 1...cycles {
            let label: String = "cycle \(cycle)"
            let shell: ExperienceShell<P> = try await kit.open()
            let host: RenderHost = try kit.offscreenHost(shell)
            let first: StillImage = try kit.still(host)
            kit.send(shell, [try nudge(shell)], label: label)
            let second: StillImage = try kit.still(host)
            kit.expect(kit.nonBlank(first) && kit.nonBlank(second), "\(label): blank frame")
            try kit.close(shell, host, label: label)
            guard let footprint: Int = ProcessMemory.footprint() else {
                kit.record("\(label): ProcessMemory.footprint() gave no reading (task_info refused)")
                return
            }
            print("PROBE presenter-memory cycle=\(cycle) footprint=\(footprint)")
            readings.append(footprint)
        }
        kit.expect(readings.count == cycles, "\(readings.count) readings")
        guard let first: Int = readings.first, let last: Int = readings.last else { return }
        let growth: Int = last - first
        print("PROBE presenter-memory growth=\(growth) bound=\(bound) isolated=\(isolated)")
        guard isolated else { return }
        kit.expect(growth < bound, "growth \(growth) bytes from cycle 1 to cycle \(cycles) (bound \(bound))")
    }

    /// `count` in English words for 0 … 12 ("four" for the games' four tiers), else its digits. Cost: O(1).
    public static func spelled(_ count: Int) -> String {
        let words: [String] = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine",
                               "ten", "eleven", "twelve"]
        return count >= 0 && count < words.count ? words[count] : String(count)
    }
}
#endif
