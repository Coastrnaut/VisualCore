// StillProbePublishTests — feature R03-G06-06 T-R03G0606-039 (agent S). iOS simulator tests of the probe publisher
// the input tests share (StillProbe.swift):
//   - `line(probe:id:sha256:)` is "PROBE <probe> <id> sha256=<hex>" and equals `line(id:sha256:)` for "lit-still";
//   - `publish` returns the hex `record` returns for the same image and writes the same PNG bytes to a folder.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Foundation
import Testing
@testable import VisualCoreRendering

@Suite struct StillProbePublishTests {
    @Test func probeLineNamesTheProbe() {
        #expect(StillProbe.line(probe: "input-still", id: "gl-001-wheel", sha256: "ab")
                == "PROBE input-still gl-001-wheel sha256=ab", "the input-still line")
        #expect(StillProbe.line(probe: "lit-still", id: "x", sha256: "cd") == StillProbe.line(id: "x", sha256: "cd"),
                "lit-still equals the lit still line")
    }

    @Test func publishRecordsLikeRecord() throws {
        var rgba: [UInt8] = []
        for i in 0..<16 { rgba.append(contentsOf: [UInt8(i * 16), 0, UInt8(255 - i * 16), 255]) }
        let image: StillImage = try #require(StillImage(width: 4, height: 4, topDownRGBA: rgba))
        let expected: String = try StillProbe.record(image, id: "probe-publish", folder: nil)
        let folder: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("still-probe-publish-\(UUID().uuidString)", isDirectory: true)
        let hex: String = try StillProbe.publish(image, probe: "input-still", id: "probe-publish", folder: folder.path)
        #expect(hex == expected, "publish returns the record hex")
        let written: Data = try Data(contentsOf: folder.appendingPathComponent("probe-publish.png"))
        #expect(written == (try StillImageEncoder.pngData(image)), "the written PNG is the encoder's bytes")
        try? FileManager.default.removeItem(at: folder)
    }
}
#endif
