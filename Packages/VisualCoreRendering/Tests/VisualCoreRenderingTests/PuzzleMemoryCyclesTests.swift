// PuzzleMemoryCyclesTests — feature R03-G05-09 (research D9, lift M5). Runs on iOS simulators.
// `PuzzleMemoryCycles.run` hands the frame the plan (name, 12 cycles, 16 MB), opens each cycle at tier 0, makes each
// drawing lazily after the previous drawing's cycle, labels the cycle "cycle <n> <drawing>", and delivers the
// failed-check messages either to the record closure (before the drawing's check) or back to the frame. The frame
// here is a plain loop (the games pass `FootprintCycles.recordRun`). A one-buffer probe scene keeps every frame
// cheap. No clock, no sleep.
import Foundation
import UIKit
import XCTest
@testable import VisualCoreRendering

/// A scene with one GPU part (a 64-byte buffer), built on a frame after setup or a release; it can keep the part on
/// the memory warning.
@MainActor
private final class PuzzleProbeScene: RenderScene {
    /// Whether the memory warning releases the part.
    let releasesOnWarning: Bool
    private var registry: ResourceRegistry?
    private var buffer: GPUBuffer?
    private var token: NSObjectProtocol?

    init(releasesOnWarning: Bool = true) {
        self.releasesOnWarning = releasesOnWarning
    }

    /// The live GPU parts (0 or 1).
    var gpuParts: Int { buffer == nil ? 0 : 1 }

    func setup(_ context: RenderContext) throws {
        registry = context.resources
        guard token == nil else { return }
        token = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.releasesOnWarning else { return }
                self.releasePart()
            }
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        registry = context.resources
        if buffer == nil {
            buffer = try context.resources.makeBuffer(bytes: 64, label: "puzzle-memory-probe")
        }
    }

    func teardown(_ context: RenderContext) {
        if let token {
            NotificationCenter.default.removeObserver(token)
        }
        token = nil
        releasePart()
    }

    private func releasePart() {
        if let registry, let buffer {
            registry.release(buffer)
        }
        buffer = nil
    }
}

@MainActor
final class PuzzleMemoryCyclesTests: XCTestCase {
    /// The cycles the test frame runs (the plan says 12; two keep the test short).
    private let testCycles: Int = 2

    func testTheConstantsAreTheGamesConstants() {
        XCTAssertEqual(PuzzleMemoryCycles.cycles, 12)
        XCTAssertEqual(PuzzleMemoryCycles.bound, 16_777_216)
        XCTAssertEqual(PuzzleMemoryCycles.tier, 0)
        XCTAssertEqual(PuzzleMemoryCycles.framesBeforeWarning, 3)
        XCTAssertEqual(PuzzleMemoryCycles.size, 128)
        XCTAssertEqual(PuzzleMemoryCycles.label(cycle: 7, drawing: "geometry"), "cycle 7 geometry")
    }

    func testRecordEachOpensMakesCyclesRecordsAndChecksInOrder() async throws {
        var events: [String] = []
        var plans: [PuzzleMemoryCycles.Plan] = []
        let cycles: Int = testCycles
        let returned: [String] = try await PuzzleMemoryCycles.run(
            name: "probe-game",
            messages: .recordEach({ (messages: [String]) in events.append("record \(messages)") }),
            prepare: { (cycle: Int, tier: Int) async throws -> Int in
                events.append("prepare \(cycle) tier \(tier)")
                return cycle * 10
            },
            drawings: [
                { (prepared: Int, cycle: Int) throws -> PuzzleMemoryDrawing in
                    events.append("make lit \(cycle) from \(prepared)")
                    let scene: PuzzleProbeScene = PuzzleProbeScene()
                    return PuzzleMemoryDrawing(label: "lit", scene: scene, gpuParts: { scene.gpuParts },
                                               check: { events.append("check lit \(cycle) parts \(scene.gpuParts)") })
                },
                { (prepared: Int, cycle: Int) throws -> PuzzleMemoryDrawing in
                    events.append("make geometry \(cycle) from \(prepared)")
                    let scene: PuzzleProbeScene = PuzzleProbeScene()
                    return PuzzleMemoryDrawing(label: "geometry", scene: scene, gpuParts: { scene.gpuParts },
                                               check: { events.append("check geometry \(cycle)") })
                },
            ],
            frame: { (plan: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                plans.append(plan)
                var kept: [String] = []
                for cycle in 1...cycles {
                    kept.append(contentsOf: try await body(cycle))
                }
                return kept
            })
        XCTAssertEqual(returned, [])
        XCTAssertEqual(plans, [PuzzleMemoryCycles.Plan(name: "probe-game", cycles: 12, bound: 16_777_216)])
        var expected: [String] = []
        for cycle in 1...cycles {
            expected.append("prepare \(cycle) tier 0")
            expected.append("make lit \(cycle) from \(cycle * 10)")
            expected.append("record []")
            expected.append("check lit \(cycle) parts 0")
            expected.append("make geometry \(cycle) from \(cycle * 10)")
            expected.append("record []")
            expected.append("check geometry \(cycle)")
        }
        XCTAssertEqual(events, expected)
    }

    func testRecordEachPassesTheLabelledFailuresBeforeTheCheck() async throws {
        var events: [String] = []
        _ = try await PuzzleMemoryCycles.run(
            name: "probe-game",
            messages: .recordEach({ (messages: [String]) in events.append(contentsOf: messages) }),
            prepare: { (_: Int, _: Int) async throws -> Int in 0 },
            drawings: [
                { (_: Int, cycle: Int) throws -> PuzzleMemoryDrawing in
                    let scene: PuzzleProbeScene = PuzzleProbeScene(releasesOnWarning: false)
                    return PuzzleMemoryDrawing(label: "keeper", scene: scene, gpuParts: { scene.gpuParts },
                                               check: { events.append("check keeper \(cycle)") })
                },
            ],
            frame: { (_: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await body(3)
            })
        XCTAssertEqual(events, ["cycle 3 keeper: 1 GPU parts after the memory warning", "check keeper 3"])
    }

    func testReturnToFrameKeepsTheFailuresInDrawingOrder() async throws {
        var recorded: [String] = []
        let returned: [String] = try await PuzzleMemoryCycles.run(
            name: "probe-game",
            messages: .returnToFrame,
            prepare: { (_: Int, _: Int) async throws -> Int in 0 },
            drawings: [
                { (_: Int, _: Int) throws -> PuzzleMemoryDrawing in
                    let scene: PuzzleProbeScene = PuzzleProbeScene(releasesOnWarning: false)
                    return PuzzleMemoryDrawing(label: "lit", scene: scene, gpuParts: { scene.gpuParts },
                                               check: { recorded.append("check lit") })
                },
                { (_: Int, _: Int) throws -> PuzzleMemoryDrawing in
                    let scene: PuzzleProbeScene = PuzzleProbeScene()
                    return PuzzleMemoryDrawing(label: "geometry", scene: scene, gpuParts: { scene.gpuParts })
                },
                { (_: Int, _: Int) throws -> PuzzleMemoryDrawing in
                    let scene: PuzzleProbeScene = PuzzleProbeScene(releasesOnWarning: false)
                    return PuzzleMemoryDrawing(label: "glow", scene: scene, gpuParts: { scene.gpuParts })
                },
            ],
            frame: { (_: PuzzleMemoryCycles.Plan, body: (Int) async throws -> [String]) async throws -> [String] in
                try await body(1)
            })
        XCTAssertEqual(returned, ["cycle 1 lit: 1 GPU parts after the memory warning",
                                  "cycle 1 glow: 1 GPU parts after the memory warning"])
        XCTAssertEqual(recorded, ["check lit"])
    }
}
