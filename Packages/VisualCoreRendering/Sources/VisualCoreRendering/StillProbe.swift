// StillProbe.swift — feature R03-G05-05 T-R03G0505-036 (CLAUDE.md rule 13). The still-test pieces that the lit still
// tests of Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix each kept
// privately, lifted unchanged so that every game shares one copy:
//   - `StillProbe.record(_:id:folder:)`: the PNG of a still (`StillImageEncoder.pngData`), its SHA-256 hex
//     (`StableHash.sha256Hex` of the PNG bytes) and, when a folder is given, the same bytes written as `<id>.png`
//     (the folder and its parents created); `StillProbe.line(id:sha256:)` is the exact probe text the games print,
//     "PROBE lit-still <id> sha256=<hex>" (the writer prints nothing itself);
//   - `StillProbe.publish(_:probe:id:folder:)` (R03-G06-06 T-R03G0606-039, test builds only): `record`, then the
//     line "PROBE <probe> <id> sha256=<hex>" printed, as the input tests' `publish` copies did ("input-still");
//   - `StillProbe.isLit` and `StillProbe.litPixels`: a pixel is lit when one of its R, G, B bytes exceeds 8;
//   - `RenderHost.destroyCountingLeaks()`: `destroy()`, then the GPU objects the registry counted as leaked;
//   - `LitPartDrawing.expectedBuilds(...)`: the part and program builds one change of a lit drawing must show after
//     the frame that applied it — exactly the changed parts, or, once the superseded renderers pass the shared retire
//     bound (`retiredLimit`), those plus every part once and every class's program once (`LitRebuildExpectation`).
// The folder is the caller's (the games pass `RegressionFixtures.stillsFolder`, `VC_WRITE_STILLS` when set and not
// empty). No clock, no random source; file access only in `record` with a folder.
import Foundation
import VisualCoreMath

/// The shared probe writer and pixel count of the lit still tests (see the file header).
///
/// Cost: as each function states. Deterministic: equal images give equal bytes, hashes and counts.
public enum StillProbe {
    /// A colour byte above this value is not black: 8.
    public static let blackThreshold: UInt8 = 8

    /// The probe line of a still, "PROBE lit-still <id> sha256=<hex>", byte-equal to the games' text. Cost: O(1).
    public static func line(id: String, sha256: String) -> String {
        "PROBE lit-still \(id) sha256=\(sha256)"
    }

    /// Encodes `image` as PNG, returns the SHA-256 hex (64 lowercase digits) of the PNG bytes and, when `folder` is
    /// given, writes those bytes to `<folder>/<id>.png` (creating the folder and its parents, replacing a file).
    /// Prints nothing.
    ///
    /// - Throws: the encoder's `OffscreenRenderError` or the file system's error.
    /// - Complexity: one PNG encode, one hash of the PNG bytes and at most one file write. Deterministic.
    @discardableResult
    public static func record(_ image: StillImage, id: String, folder: String?) throws -> String {
        let png: Data = try StillImageEncoder.pngData(image)
        let hex: String = StableHash.sha256Hex([UInt8](png))
        if let folder {
            let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try png.write(to: directory.appendingPathComponent("\(id).png"))
        }
        return hex
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// The probe line "PROBE <probe> <id> sha256=<hex>"; `line(id:sha256:)` is this with probe "lit-still".
    /// Cost: O(1).
    public static func line(probe: String, id: String, sha256: String) -> String {
        "PROBE \(probe) \(id) sha256=\(sha256)"
    }

    /// Records `image` as ``record(_:id:folder:)`` does (the PNG's SHA-256 hex; with a folder, `<folder>/<id>.png`),
    /// prints ``line(probe:id:sha256:)`` and returns the hex. Test support: compiled only with `DEBUG` or
    /// `VISUALCORE_AUTOMATION`.
    ///
    /// - Throws: the encoder's `OffscreenRenderError` or the file system's error (nothing is printed then).
    /// - Complexity: as ``record(_:id:folder:)`` plus one print. Deterministic.
    @discardableResult
    public static func publish(_ image: StillImage, probe: String, id: String, folder: String?) throws -> String {
        let hex: String = try record(image, id: id, folder: folder)
        print(line(probe: probe, id: id, sha256: hex))
        return hex
    }
    #endif

    /// Whether the pixel at byte offset `offset` of `rgba` has an R, G or B byte above `threshold`. Precondition:
    /// `offset + 2 < rgba.count`. Cost: O(1). Deterministic.
    public static func isLit(_ rgba: [UInt8], offset: Int, threshold: UInt8 = blackThreshold) -> Bool {
        rgba[offset] > threshold || rgba[offset + 1] > threshold || rgba[offset + 2] > threshold
    }

    /// The number of pixels of `image` with an R, G or B byte above `threshold` (0 … width · height).
    /// Cost: O(width · height). Deterministic.
    public static func litPixels(_ image: StillImage, threshold: UInt8 = blackThreshold) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) where isLit(image.rgba, offset: p * 4, threshold: threshold) {
            count += 1
        }
        return count
    }
}

extension RenderHost {
    /// Destroys the host (`destroy()`, a no-op when already destroyed) and returns the number of GPU objects its
    /// registry counted as leaked (0 when every scene released what it made). Cost: as `destroy()`.
    public func destroyCountingLeaks() -> Int {
        destroy()
        return resources.stats.leaked
    }
}

/// The builds a lit drawing must show after one change (see `LitPartDrawing.expectedBuilds`).
///
/// Range: counts ≥ 0 when the inputs are. Cost: O(1). Deterministic.
public struct LitRebuildExpectation: Sendable, Equatable {
    /// Whether the superseded renderers pass the shared retire bound, so everything is released and rebuilt once.
    public let bounded: Bool
    /// The expected `partBuilds` after the frame.
    public let partBuilds: Int
    /// The expected `programBuilds` after the frame.
    public let programBuilds: Int

    /// An expectation of the given values (not checked). Cost: O(1).
    public init(bounded: Bool, partBuilds: Int, programBuilds: Int) {
        self.bounded = bounded
        self.partBuilds = partBuilds
        self.programBuilds = programBuilds
    }
}

extension LitPartDrawing {
    /// The builds after the frame that applies one change of `changed` parts, from the counts before it: `builds`
    /// part and `programs` program builds and `retired` retired renderers. When `retired + changed` exceeds
    /// `retiredLimit` the bound releases everything, so all `parts` renderers and `classes` programs are built once
    /// more (`partBuilds = builds + changed + parts`, `programBuilds = programs + classes`, no retired renderer left);
    /// otherwise only the changed parts are rebuilt (`builds + changed`) and no program is (`programs`).
    ///
    /// Range: any counts ≥ 0. Cost: O(1). Deterministic.
    public static func expectedBuilds(builds: Int, programs: Int, retired: Int, changed: Int, parts: Int,
                                      classes: Int) -> LitRebuildExpectation {
        let bounded: Bool = retired + changed > retiredLimit
        if bounded {
            return LitRebuildExpectation(bounded: true, partBuilds: builds + changed + parts,
                                         programBuilds: programs + classes)
        }
        return LitRebuildExpectation(bounded: false, partBuilds: builds + changed, programBuilds: programs)
    }
}
