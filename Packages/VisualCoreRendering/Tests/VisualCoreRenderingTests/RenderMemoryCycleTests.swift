// RenderMemoryCycleTests — feature R03-G02-09 T-R03G0209-005. Runs on iOS simulators. `RenderMemoryCycle.run`
// reports nothing for a scene that releases its GPU part on the memory warning and at teardown, and names each
// broken check with Helix's text otherwise; `StillImageEncoder.writePNG` writes the encoder's bytes into a created
// folder. A one-buffer probe scene keeps every run to a few 16 × 16 frames. No clock, no sleep.
import Foundation
import UIKit
import XCTest
@testable import VisualCoreRendering

/// A scene with one GPU part (a 64-byte buffer) built on the first frame after setup or a release.
@MainActor
private final class MemoryProbeScene: RenderScene {
    /// Whether the memory warning releases the part.
    let releasesOnWarning: Bool
    /// Whether `teardown` releases the part.
    let releasesOnTeardown: Bool
    private var registry: ResourceRegistry?
    private var buffer: GPUBuffer?
    private var token: NSObjectProtocol?

    init(releasesOnWarning: Bool = true, releasesOnTeardown: Bool = true) {
        self.releasesOnWarning = releasesOnWarning
        self.releasesOnTeardown = releasesOnTeardown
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
            buffer = try context.resources.makeBuffer(bytes: 64, label: "memory-probe")
        }
    }

    func teardown(_ context: RenderContext) {
        if let token {
            NotificationCenter.default.removeObserver(token)
        }
        token = nil
        if releasesOnTeardown {
            releasePart()
        }
    }

    private func releasePart() {
        if let registry, let buffer {
            registry.release(buffer)
        }
        buffer = nil
    }
}

@MainActor
final class RenderMemoryCycleTests: XCTestCase {
    private let size: Int = 16

    func testAWellBehavedSceneHoldsEveryCheck() throws {
        let scene: MemoryProbeScene = MemoryProbeScene()
        let failures: [String] = try RenderMemoryCycle.run(scene: scene, gpuParts: { scene.gpuParts },
                                                           framesBeforeWarning: 3, size: size, label: "probe")
        XCTAssertEqual(failures, [])
        XCTAssertEqual(scene.gpuParts, 0)
    }

    func testASceneThatKeepsItsPartOnTheWarningIsNamed() throws {
        let scene: MemoryProbeScene = MemoryProbeScene(releasesOnWarning: false)
        let failures: [String] = try RenderMemoryCycle.run(scene: scene, gpuParts: { scene.gpuParts },
                                                           framesBeforeWarning: 3, size: size, label: "keeper")
        XCTAssertEqual(failures, ["keeper: 1 GPU parts after the memory warning"])
    }

    func testASceneThatLeaksAtCloseIsNamed() throws {
        let scene: MemoryProbeScene = MemoryProbeScene(releasesOnTeardown: false)
        let failures: [String] = try RenderMemoryCycle.run(scene: scene, gpuParts: { scene.gpuParts },
                                                           framesBeforeWarning: 2, size: size, label: "leaker")
        XCTAssertEqual(failures, ["leaker: 1 GPU parts after close", "leaker: leaked GPU objects"])
    }

    func testASceneWithNoPartIsNamedWithTheFrameCount() throws {
        let scene: ClearColorScene = ClearColorScene(red: 0.5)
        let failures: [String] = try RenderMemoryCycle.run(scene: scene, gpuParts: { 0 },
                                                           framesBeforeWarning: 3, size: size, label: "empty")
        XCTAssertEqual(failures, ["empty: no GPU part after 3 frames",
                                  "empty: the frame after the warning did not rebuild"])
    }

    func testWritePNGCreatesTheFolderAndWritesTheEncodedBytes() throws {
        let host: RenderHost = try RenderHost(scene: ClearColorScene(red: 0.25, green: 0.5, blue: 0.75))
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        host.destroy()
        let root: URL = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("render-memory-cycle-tests", isDirectory: true)
        let folder: URL = root.appendingPathComponent("nested", isDirectory: true)
        try? FileManager.default.removeItem(at: root)
        defer { try? FileManager.default.removeItem(at: root) }
        try StillImageEncoder.writePNG(image, name: "golden-probe.png", folder: folder.path)
        let written: Data = try Data(contentsOf: folder.appendingPathComponent("golden-probe.png"))
        let expected: Data = try StillImageEncoder.pngData(image)
        XCTAssertEqual(written, expected)
        XCTAssertEqual(Array(written.prefix(8)), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    }
}
