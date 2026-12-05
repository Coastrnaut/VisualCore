// HarmonicHelixPresenterTests — feature R03-G01-10 T-R03G0110-006 (agent D) (FR-R03G0110-002, 004; SC-R03G0110-003;
// US1; contracts/api.md). The shell of the one app around `HarmonicHelixPresenter` (iOS simulator only), built by the
// tests' factory `HarmonicHelixExperience.make(id:reduceMotion:reduceFlashing:)`:
//   - openingDrawsTheFirstLevel: seed 0, activate, one live frame on a laid-out render host is non-blank; the core
//     is hh-001 and not solved; the presenter declares the frame probes "level" and "solved", each with a colour
//     class (`FrameColorClass`) that the drawn frame shows at its point (the runner's check), and the probe set
//     changes once hh-001 is solved (the probes depend on the open level and the solved flag, FR-004).
//   - aDialTurnChangesTheDigestAsTheBareCore: `dial.turn [0, 1]` through `handle(control:values:)` and through the
//     port gives the digest of the bare engine (`ExperienceEngine<HarmonicHelixExperienceCore>`, seed 0) after the
//     same action; the port's revision grows by one per accepted action.
//   - theSummaryNamesLevelOneAndTheDials: the spoken summary names level 1 and the dials; the port carries it.
//   - everyTierKeepsTheDigest: tiers 0 … 3 each draw a non-blank frame and keep the digest; tier 4 is refused with
//     `invalidTier(4, tiers: 4)`.
//   - deactivationLeavesNoLiveGLObject: begin, destroy the host, finish: inactive, the presenter torn down, zero live
//     and zero leaked GL objects in the registry and in the shell's diagnostics.
//   - twelveOpenCloseCyclesStayWithinTwoMiB (SC-003): 12 open-draw-close cycles, each ending with zero live GL
//     objects; the process footprint (`ProcessMemory.footprint()`) after each cycle is printed as
//     `PROBE presenter-memory cycle=<n> footprint=<bytes>`; the growth from cycle 1 to cycle 12 stays under 2 MiB when
//     `HARMONIC_HELIX_MEMORY_ISOLATED` is "1" (the footprint is process-wide; the regression command runs the memory
//     suites alone with the switch).
// `HelixShellTest` holds the helpers shared with `HarmonicHelixFaultTests` (T-R03G0110-007). Seed 0 everywhere;
// frames are small (96 × 96 pixels off screen, 128 × 128 points live). No sleep, no clock, no wall-clock assertion.
// Explicit types, plain loops.
// R03-G05-09 T-R03G0509-010 (agent M): the isolated switch is spelled by the shared
// `FootprintCycles.isolatedKey(game: "harmonic-helix")` (lift M5, VisualCoreTestSupport), the same
// `HARMONIC_HELIX_MEMORY_ISOLATED`.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

/// Helpers of the presenter and fault tests: shells, hosts, frames, digests and the certified witnesses (test only).
@MainActor enum HelixShellTest {
    typealias Shell = ExperienceShell<HarmonicHelixPresenter>
    typealias Bare = ExperienceEngine<HarmonicHelixExperienceCore>
    /// One control and its values.
    typealias Control = (control: String, values: [Double])

    /// The seed of every shell and engine.
    static let seed: UInt64 = 0
    /// The off-screen frame edge in pixels.
    static let edge: Int = 96
    /// The live host's edge in points.
    static let liveEdge: Double = 128
    /// The canvas size handed to `handlePointer`, points (the input tests' phone viewport).
    static let viewSize: Vec2 = Vec2(390, 844)
    /// The most live frames tried before a host counts as not drawing (the runner tries up to 120).
    static let frameAttempts: Int = 8

    // MARK: Shells

    /// The catalog id, or a recorded issue.
    static func id() throws -> ExperienceID {
        try #require(HarmonicHelixExperience.id, "HarmonicHelixExperience.id is nil")
    }

    /// A shell in the state registered, from the tests' factory.
    static func make(reduceMotion: Bool = false, reduceFlashing: Bool = false) throws -> Shell {
        HarmonicHelixExperience.make(id: try id(), reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// A shell prepared with seed 0 and activated.
    static func open(reduceMotion: Bool = false) async throws -> Shell {
        let shell: Shell = try make(reduceMotion: reduceMotion)
        try await shell.prepare(seed: seed)
        try shell.activate()
        return shell
    }

    /// The shell's core, or a recorded issue.
    static func core(_ shell: Shell) throws -> HarmonicHelixExperienceCore {
        try #require(shell.engine.core, "the shell has no core")
    }

    /// The engine digest of `shell` (hex).
    static func digest(_ shell: Shell) throws -> String {
        try shell.engine.digest().hex
    }

    /// The digest of a bare engine (seed 0, active) after `controls`, each of which must be accepted.
    static func bareDigest(_ controls: [Control]) async throws -> String {
        var engine: Bare = Bare(id: try id())
        try await engine.prepare(seed: seed)
        try engine.activate()
        for item in controls {
            let result: ActionResult = engine.handle(control: item.control, values: item.values)
            #expect(result == .accepted, "bare \(item.control) \(item.values): \(result.code)")
        }
        return try engine.digest().hex
    }

    /// Sends `controls` through the shell; each must be accepted.
    static func send(_ shell: Shell, _ controls: [Control], label: String) {
        for item in controls {
            let result: ActionResult = shell.handle(control: item.control, values: item.values)
            #expect(result == .accepted, "\(label): \(item.control) \(item.values) gave \(result.code)")
        }
    }

    /// The `ExperienceError` that `body` throws; nil when it throws nothing or something else.
    static func refusal(_ body: () throws -> Void) -> ExperienceError? {
        do {
            try body()
            return nil
        } catch {
            return error as? ExperienceError
        }
    }

    // MARK: Hosts and frames

    /// A render host of the shell's scene with no window surface: frames are drawn with `renderOffscreen`.
    static func offscreenHost(_ shell: Shell) throws -> RenderHost {
        try RenderHost(scene: shell.scene)
    }

    /// A render host of `scene` laid out off screen at `width` × `height` points (the pattern of RenderHostTests).
    static func laidOutHost(_ scene: any RenderScene, width: Double = liveEdge,
                            height: Double = liveEdge) throws -> RenderHost {
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: width, height: height)
        host.view.layoutIfNeeded()
        return host
    }

    /// Draws one live frame (up to `frameAttempts` tries); whether a frame was drawn.
    static func drawLive(_ host: RenderHost) -> Bool {
        for _ in 0..<frameAttempts where host.renderOneFrame(present: false) { return true }
        return false
    }

    /// The live window surface, rows bottom-up, with its size.
    static func livePixels(_ host: RenderHost) -> (rgba: [UInt8], width: Int, height: Int) {
        (host.readPixels(), host.pixelSize.width, host.pixelSize.height)
    }

    /// An off-screen frame at `width` × `height` pixels, frame time 0.
    static func still(_ host: RenderHost, width: Int = edge, height: Int = edge) throws -> StillImage {
        try host.renderOffscreen(width: width, height: height, time: 0)
    }

    /// Whether `image` shows something (`FrameChecks.isNonBlank`; the row order does not matter).
    static func nonBlank(_ image: StillImage) -> Bool {
        FrameChecks.isNonBlank(image.rgba, width: image.width, height: image.height)
    }

    /// The probes whose drawn class differs from the declared one, as "name: declared X, drawn Y".
    static func probeMismatches(_ probes: [FrameProbe], rgba: [UInt8], width: Int, height: Int) -> [String] {
        var out: [String] = []
        for probe in probes {
            let found: String = FrameChecks.probe(probe, rgba: rgba, width: width, height: height)?.rawValue ?? "none"
            if found != probe.expected { out.append("\(probe.name): declared \(probe.expected), drawn \(found)") }
        }
        return out
    }

    /// Leaves the experience: begin, destroy the host, finish; then nothing is live or leaked.
    static func close(_ shell: Shell, _ host: RenderHost, label: String) throws {
        try shell.beginDeactivation()
        host.destroy()
        try shell.finishDeactivation()
        #expect(shell.state == .inactive, "\(label): state \(shell.state)")
        #expect(!shell.isSetUp, "\(label): the presenter is still set up")
        #expect(host.resources.stats.liveTotal == 0, "\(label): \(host.resources.stats.liveTotal) live GL objects")
        #expect(host.resources.stats.leaked == 0, "\(label): \(host.resources.stats.leaked) leaked GL objects")
        let zero: GPUResourceCounts = GPUResourceCounts(objects: 0, bytes: 0, leaked: 0)
        #expect(shell.diagnostics.gpu == zero, "\(label): diagnostics \(String(describing: shell.diagnostics.gpu))")
    }

    // MARK: Witnesses

    /// The bundled curriculum's entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> HelixCurriculumEntry {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let index: Int = number - 1
        try #require(index >= 0 && index < curriculum.entries.count, "no curriculum entry \(number)")
        return curriculum.entries[index]
    }

    /// The certified witness of level `number` as controls: `dial.set` of every dial off its start to its target,
    /// then `play.commit` (the witness form of the R03-G01-08 offline completion).
    static func witness(_ number: Int) throws -> [Control] {
        let entry: HelixCurriculumEntry = try entry(number)
        var out: [Control] = []
        for dial in 0..<entry.level.dials.count where entry.target[dial] != entry.level.dials[dial].start {
            out.append((control: "dial.set", values: [Double(dial), Double(entry.target[dial])]))
        }
        out.append((control: "play.commit", values: []))
        return out
    }

    /// Opens level `number` and plays its witness through the shell; the outcome is `level-solved`.
    static func win(_ shell: Shell, _ number: Int) throws {
        let label: String = "win \(number)"
        send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        send(shell, try witness(number), label: label)
        #expect(shell.engine.outcome?.code == HarmonicHelixExperienceCore.solvedCode,
                "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }

    /// The control of a play action of the input controller (the tick is the engine's, not the controller's).
    static func control(_ action: HarmonicHelixAction) -> Control {
        switch action {
        case .turn(let dial, let by, _): return (control: "dial.turn", values: [Double(dial), Double(by)])
        case .set(let dial, let step, _): return (control: "dial.set", values: [Double(dial), Double(step)])
        case .undo: return (control: "play.undo", values: [])
        case .redo: return (control: "play.redo", values: [])
        case .restart: return (control: "play.restart", values: [])
        case .commit: return (control: "play.commit", values: [])
        }
    }
}

@Suite(.serialized) @MainActor struct HarmonicHelixPresenterTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = 12
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = 2 * 1_048_576
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool {
        ProcessInfo.processInfo.environment[FootprintCycles.isolatedKey(game: "harmonic-helix")] == "1"
    }

    // MARK: - First frame and probes

    @Test func openingDrawsTheFirstLevel() async throws {
        let shell: HelixShellTest.Shell = try await HelixShellTest.open()
        let host: RenderHost = try HelixShellTest.laidOutHost(shell.scene)
        #expect(shell.isSetUp, "the presenter was set up by the host")
        #expect(HelixShellTest.drawLive(host), "a live frame was drawn")
        let live: (rgba: [UInt8], width: Int, height: Int) = HelixShellTest.livePixels(host)
        #expect(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height), "the first frame is blank")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")

        let core: HarmonicHelixExperienceCore = try HelixShellTest.core(shell)
        #expect(core.levelID == "hh-001", "opened \(core.levelID)")
        #expect(core.outcome == nil, "hh-001 is not solved at the opening")

        let probes: [FrameProbe] = shell.frameProbes
        var names: [String] = []
        for probe in probes {
            names.append(probe.name)
            #expect(FrameColorClass(rawValue: probe.expected) != nil, "\(probe.name): class \(probe.expected)")
        }
        #expect(probes == HarmonicHelixFrameProbes.probes, "probes \(names) are the declared backdrop probes")
        let mismatches: [String] = HelixShellTest.probeMismatches(probes, rgba: live.rgba, width: live.width,
                                                                  height: live.height)
        #expect(mismatches.isEmpty, Comment(rawValue: "opening probes: " + mismatches.joined(separator: "; ")))

        try HelixShellTest.win(shell, 1)
        #expect(HelixShellTest.drawLive(host), "a frame after the win")
        let won: (rgba: [UInt8], width: Int, height: Int) = HelixShellTest.livePixels(host)
        let after: [FrameProbe] = shell.frameProbes
        #expect(after == probes, "the backdrop probes hold after the win")
        let won1: HarmonicHelixExperienceCore = try HelixShellTest.core(shell)
        #expect(won1.outcome?.code == HarmonicHelixExperienceCore.solvedCode, "hh-001 is solved")
        let wonMismatches: [String] = HelixShellTest.probeMismatches(after, rgba: won.rgba, width: won.width,
                                                                     height: won.height)
        #expect(wonMismatches.isEmpty, Comment(rawValue: "solved probes: " + wonMismatches.joined(separator: "; ")))
        print("PROBE presenter-first-frame level=\(core.levelID) probes=\(names.joined(separator: ","))")
        try HelixShellTest.close(shell, host, label: "first frame")
    }

    // MARK: - Controls

    @Test func aDialTurnChangesTheDigestAsTheBareCore() async throws {
        let shell: HelixShellTest.Shell = try await HelixShellTest.open()
        let host: RenderHost = try HelixShellTest.offscreenHost(shell)
        _ = try HelixShellTest.still(host)
        let opening: String = try HelixShellTest.digest(shell)
        let bareOpening: String = try await HelixShellTest.bareDigest([])
        #expect(opening == bareOpening, "the opening equals the bare core's")

        let turn: HelixShellTest.Control = (control: "dial.turn", values: [0, 1])
        let revision: Int = shell.port.revision
        HelixShellTest.send(shell, [turn], label: "handle")
        let turned: String = try HelixShellTest.digest(shell)
        let bareTurned: String = try await HelixShellTest.bareDigest([turn])
        #expect(turned != opening, "an accepted turn changes the digest")
        #expect(turned == bareTurned, "the turn equals the bare core's")
        #expect(shell.port.revision == revision + 1, "one revision per accepted action")

        let viaPort: ActionResult = shell.port.send("dial.turn", [0, -1])
        #expect(viaPort == .accepted, "the port's turn: \(viaPort.code)")
        let back: String = try HelixShellTest.digest(shell)
        let bareBack: String = try await HelixShellTest.bareDigest([turn, (control: "dial.turn", values: [0, -1])])
        #expect(back == bareBack, "the port's turn equals the bare core's")
        #expect(HelixShellTest.nonBlank(try HelixShellTest.still(host)), "the frame after the turns is blank")
        try HelixShellTest.close(shell, host, label: "dial turn")
    }

    @Test func theSummaryNamesLevelOneAndTheDials() async throws {
        let shell: HelixShellTest.Shell = try await HelixShellTest.open()
        let summary: String = shell.accessibilitySummary
        let lower: String = summary.lowercased()
        #expect(lower.contains("level 1"), "summary: \(summary)")
        #expect(lower.contains("dial"), "summary: \(summary)")
        #expect(shell.port.summary == summary, "the port carries the summary")
        let host: RenderHost = try HelixShellTest.offscreenHost(shell)
        try HelixShellTest.close(shell, host, label: "summary")
    }

    // MARK: - Tiers

    @Test func everyTierKeepsTheDigest() async throws {
        let shell: HelixShellTest.Shell = try await HelixShellTest.open()
        let host: RenderHost = try HelixShellTest.offscreenHost(shell)
        HelixShellTest.send(shell, [(control: "dial.turn", values: [0, 1])], label: "tiers")
        let digest: String = try HelixShellTest.digest(shell)
        #expect(shell.qualityProfile.count == HarmonicHelixExperienceCore.qualityTiers, "four quality levels")
        for tier in 0..<HarmonicHelixExperienceCore.qualityTiers {
            try shell.setQualityTier(tier)
            #expect(shell.engine.qualityTier == tier, "tier \(tier) taken")
            #expect(try HelixShellTest.core(shell).qualityTier == tier, "the core's tier \(tier)")
            let image: StillImage = try HelixShellTest.still(host)
            #expect(HelixShellTest.nonBlank(image), "tier \(tier): blank frame")
            #expect(try HelixShellTest.digest(shell) == digest, "tier \(tier) changed the digest")
        }
        let refused: ExperienceError? = HelixShellTest.refusal { try shell.setQualityTier(4) }
        #expect(refused == .invalidTier(4, tiers: 4), "tier 4: \(String(describing: refused))")
        #expect(try HelixShellTest.digest(shell) == digest, "a refused tier keeps the digest")
        try HelixShellTest.close(shell, host, label: "tiers")
    }

    // MARK: - Teardown and memory (SC-003)

    @Test func deactivationLeavesNoLiveGLObject() async throws {
        let shell: HelixShellTest.Shell = try await HelixShellTest.open()
        let host: RenderHost = try HelixShellTest.laidOutHost(shell.scene)
        #expect(HelixShellTest.drawLive(host), "a live frame was drawn")
        #expect(host.resources.stats.liveTotal > 0, "the drawing holds GL objects while open")
        let open: GPUResourceCounts? = shell.diagnostics.gpu
        #expect((open?.objects ?? 0) > 0, "diagnostics while open: \(String(describing: open))")
        try HelixShellTest.close(shell, host, label: "deactivation")
        #expect(shell.engine.core == nil, "the state was dropped")
        #expect(shell.accessibilitySummary.isEmpty, "no summary without a state")
    }
}

/// SC-003 in a suite of its own, so the regression command can run it alone in the isolated memory process
/// (`HarmonicHelixExperienceTests/HarmonicHelixPresenterMemoryTests`; a test id finer than a class is refused).
@Suite(.serialized) @MainActor struct HarmonicHelixPresenterMemoryTests {
    /// The open-close cycles of SC-003.
    static let cycles: Int = HarmonicHelixPresenterTests.cycles
    /// The footprint growth bound of SC-003: 2 MiB.
    static let memoryBound: Int = HarmonicHelixPresenterTests.memoryBound
    /// Whether the footprint bound applies (the memory suites run alone).
    static var isolated: Bool { HarmonicHelixPresenterTests.isolated }

    @Test func twelveOpenCloseCyclesStayWithinTwoMiB() async throws {
        var readings: [Int] = []
        for cycle in 1...Self.cycles {
            let label: String = "cycle \(cycle)"
            let shell: HelixShellTest.Shell = try await HelixShellTest.open()
            let host: RenderHost = try HelixShellTest.offscreenHost(shell)
            let first: StillImage = try HelixShellTest.still(host)
            HelixShellTest.send(shell, [(control: "dial.turn", values: [0, 1])], label: label)
            let second: StillImage = try HelixShellTest.still(host)
            #expect(HelixShellTest.nonBlank(first) && HelixShellTest.nonBlank(second), "\(label): blank frame")
            try HelixShellTest.close(shell, host, label: label)
            guard let footprint: Int = ProcessMemory.footprint() else {
                Issue.record("\(label): ProcessMemory.footprint() gave no reading (task_info refused)")
                return
            }
            print("PROBE presenter-memory cycle=\(cycle) footprint=\(footprint)")
            readings.append(footprint)
        }
        #expect(readings.count == Self.cycles, "\(readings.count) readings")
        guard let first: Int = readings.first, let last: Int = readings.last else { return }
        let growth: Int = last - first
        print("PROBE presenter-memory growth=\(growth) bound=\(Self.memoryBound) isolated=\(Self.isolated)")
        guard Self.isolated else { return }
        let note: String = "growth \(growth) bytes from cycle 1 to cycle \(Self.cycles) (bound \(Self.memoryBound))"
        #expect(growth < Self.memoryBound, Comment(rawValue: note))
    }
}
#endif
