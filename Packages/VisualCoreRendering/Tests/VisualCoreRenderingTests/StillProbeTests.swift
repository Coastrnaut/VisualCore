// StillProbeTests — feature R03-G05-05 T-R03G0505-036 (CLAUDE.md rule 13). iOS simulator tests of the lit stills'
// shared probe writer, pixel count, leak-counting destroy and retire-bound expectation (StillProbe.swift):
//   - the probe line is "PROBE lit-still <id> sha256=<hex>";
//   - `record` returns the SHA-256 hex of the PNG bytes, writes exactly those bytes as <id>.png when a folder is given
//     (creating it) and writes nothing without one;
//   - a pixel is lit when a colour byte exceeds 8 (alpha ignored), and `litPixels` counts those;
//   - `destroyCountingLeaks` returns 0 for a scene that releases what it made, 1 for a scene that keeps a render
//     target, and 0 again on a second call;
//   - `expectedBuilds` gives the changed parts below the retire bound (16 retired renderers) and, past it, the
//     changed parts plus every part once and every class's program once.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import CVisualCoreGL
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreRendering

/// A scene that clears to a colour and, when `keepTarget`, makes a render target in `setup` that it never releases.
@MainActor
private final class ProbeTestScene: RenderScene {
    let keepTarget: Bool
    var target: RenderTarget?

    init(keepTarget: Bool) { self.keepTarget = keepTarget }

    func setup(_ context: RenderContext) throws {
        if keepTarget, target == nil {
            target = try context.resources.makeRenderTarget(width: 4, height: 4, label: "still-probe-kept")
        }
    }

    func resize(_ context: RenderContext) {}

    func teardown(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        vcglClearColor(0.2, 0.6, 1.0, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
    }
}

/// A 2 × 2 still with the given RGBA bytes.
private func still(_ rgba: [UInt8]) -> StillImage? {
    StillImage(width: 2, height: 2, topDownRGBA: rgba)
}

@Suite(.serialized) @MainActor struct StillProbeTests {
    @Test func probeLineIsTheGamesText() {
        #expect(StillProbe.line(id: "cas-001", sha256: "ab12") == "PROBE lit-still cas-001 sha256=ab12")
        #expect(StillProbe.blackThreshold == 8)
    }

    @Test func recordHashesAndWritesThePNG() throws {
        var bytes: [UInt8] = []
        for p in 0..<4 {
            bytes.append(UInt8(40 * p))
            bytes.append(UInt8(255 - 40 * p))
            bytes.append(128)
            bytes.append(255)
        }
        guard let image = still(bytes) else {
            Issue.record("the 2 × 2 still")
            return
        }
        let png: Data = try StillImageEncoder.pngData(image)
        let expected: String = StableHash.sha256Hex([UInt8](png))
        #expect(expected.count == 64)
        #expect(try StillProbe.record(image, id: "probe", folder: nil) == expected)

        let root: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("still-probe-tests-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
        let folder: URL = root.appendingPathComponent("nested", isDirectory: true)
        try? FileManager.default.removeItem(at: root)
        #expect(try StillProbe.record(image, id: "probe", folder: folder.path) == expected)
        let written: Data = try Data(contentsOf: folder.appendingPathComponent("probe.png"))
        #expect(written == png, "the written file holds the hashed PNG bytes")
        let listing: [String] = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(listing == ["probe.png"])
        try FileManager.default.removeItem(at: root)
    }

    @Test func litPixelsCountBytesAboveEight() {
        // Pixel 0: all 8 (black); pixel 1: red 9; pixel 2: alpha only; pixel 3: blue 255.
        let bytes: [UInt8] = [8, 8, 8, 255, 9, 0, 0, 255, 0, 0, 0, 200, 0, 0, 255, 255]
        guard let image = still(bytes) else {
            Issue.record("the 2 × 2 still")
            return
        }
        #expect(!StillProbe.isLit(bytes, offset: 0))
        #expect(StillProbe.isLit(bytes, offset: 4))
        #expect(!StillProbe.isLit(bytes, offset: 8))
        #expect(StillProbe.isLit(bytes, offset: 12))
        #expect(StillProbe.litPixels(image) == 2)
        #expect(StillProbe.litPixels(image, threshold: 7) == 3)
    }

    @Test func destroyCountsLeakedObjects() throws {
        let clean: RenderHost = try RenderHost(scene: ProbeTestScene(keepTarget: false))
        _ = try clean.renderOffscreen(width: 8, height: 8, time: 0)
        #expect(clean.destroyCountingLeaks() == 0)
        #expect(clean.destroyCountingLeaks() == 0, "a second destroy is a no-op")

        let leaking: RenderHost = try RenderHost(scene: ProbeTestScene(keepTarget: true))
        _ = try leaking.renderOffscreen(width: 8, height: 8, time: 0)
        #expect(leaking.destroyCountingLeaks() == 1, "the kept render target is counted as leaked")
    }

    @Test func expectedBuildsFollowTheRetireBound() {
        let limit: Int = LitPartDrawing<Int>.retiredLimit
        #expect(limit == 16)
        let below: LitRebuildExpectation = LitPartDrawing<Int>.expectedBuilds(
            builds: 20, programs: 3, retired: 10, changed: 6, parts: 20, classes: 3)
        #expect(below == LitRebuildExpectation(bounded: false, partBuilds: 26, programBuilds: 3))
        let past: LitRebuildExpectation = LitPartDrawing<Int>.expectedBuilds(
            builds: 20, programs: 3, retired: 10, changed: 7, parts: 21, classes: 4)
        #expect(past == LitRebuildExpectation(bounded: true, partBuilds: 48, programBuilds: 7))
    }
}
#endif
