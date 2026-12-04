// RegressionFixtures.swift — feature R03-G03-09 T-R03G0309-004 (agent B) (FR-R03G0309-012; research D9): the
// fixture helpers that Ripple Clockwork and Harmonic Helix each copied into their regression tests (the write
// switches, the bundle lookup of a fixture, the golden manifest load, the pinned session transcript, the save byte
// flip and the parity-grid worst error), lifted so Prism and every later game share them. Test-only (rule R5).
// Every message is byte-equal to the games' copies. No Testing import: a helper returns the reason and the caller
// records the issue. No clock, no random source; file access only where a name says load or write.
import Foundation

/// A fixture that is not in the test bundle, worded as the games word it.
public enum RegressionFixtureError: Error, Equatable, Sendable, CustomStringConvertible {
    /// The fixture `<folder>/<name>.json` was not found in the bundle (the payload is that relative path).
    case notInBundle(String)

    /// "<folder>/<name>.json is not in the test bundle". Cost: O(1).
    public var description: String {
        switch self {
        case .notInBundle(let path): return "\(path) is not in the test bundle"
        }
    }
}

/// The shared fixture helpers of a game's regression tests. Static functions; deterministic for equal inputs.
public enum RegressionFixtures {
    /// The switch that writes goldens and transcripts instead of comparing them.
    public static let writeGoldensKey: String = "VC_WRITE_GOLDENS"
    /// The switch naming the folder the PNG stills are written to.
    public static let writeStillsKey: String = "VC_WRITE_STILLS"
    /// The fixture folder of the games' test bundles.
    public static let fixturesFolder: String = "Fixtures"
    /// The resource name of the golden-frame manifest.
    public static let goldenManifestName: String = "golden-frames"
    /// The resource name of the pinned session transcript.
    public static let sessionTranscriptName: String = "session-transcript"
    /// The placeholder pin of a value still to be recorded (`ShaderSourcePins.record`).
    public static let record: String = ShaderSourcePins.record

    // MARK: - Write switches

    /// Whether `environment` asks to write goldens: `VC_WRITE_GOLDENS` is exactly "1". Cost: O(1).
    public static func isWritingGoldens(in environment: [String: String]) -> Bool {
        environment[writeGoldensKey] == "1"
    }

    /// The stills folder `environment` names in `VC_WRITE_STILLS`, or nil when it is unset or empty. Cost: O(1).
    public static func stillsFolderSetting(in environment: [String: String]) -> String? {
        guard let folder = environment[writeStillsKey], !folder.isEmpty else { return nil }
        return folder
    }

    /// Whether this process writes goldens instead of comparing (`isWritingGoldens(in:)` of its environment).
    public static var writingGoldens: Bool { isWritingGoldens(in: ProcessInfo.processInfo.environment) }

    /// This process's PNG stills folder, or nil (`stillsFolderSetting(in:)` of its environment).
    public static var stillsFolder: String? { stillsFolderSetting(in: ProcessInfo.processInfo.environment) }

    // MARK: - Fixture lookup

    /// The relative path of a fixture, "<folder>/<name>.json", as the games' messages name it. Cost: O(1).
    public static func relativePath(name: String, folder: String = fixturesFolder) -> String {
        "\(folder)/\(name).json"
    }

    /// The URL of `<folder>/<name>.json` in `bundle` (pass the test target's `Bundle.module`), or nil.
    /// Cost: one bundle lookup.
    public static func url(bundle: Bundle, name: String, folder: String = fixturesFolder) -> URL? {
        bundle.url(forResource: name, withExtension: "json", subdirectory: folder)
    }

    /// The bytes of `<folder>/<name>.json` in `bundle`. Throws `RegressionFixtureError.notInBundle` when the
    /// fixture is missing, else the read error. Cost: O(n) in the file size.
    public static func load(bundle: Bundle, name: String, folder: String = fixturesFolder) throws -> Data {
        guard let url = url(bundle: bundle, name: name, folder: folder) else {
            throw RegressionFixtureError.notInBundle(relativePath(name: name, folder: folder))
        }
        return try Data(contentsOf: url)
    }

    // MARK: - Golden manifest

    /// The frames of the manifest at `url` as raw JSON values, or the reason, worded as the games' `loadManifest`:
    /// "<folder>/<name>.json is not in the test bundle" (nil `url`; `missing` is that relative path), "unreadable
    /// manifest: <error>" (the read failed), else `GoldenManifest.parse`'s reasons. Cost: O(n) in the file size.
    public static func manifest(at url: URL?, missing: String) -> Result<[String: Any], GoldenManifestError> {
        guard let url else {
            return .failure(.unreadable(RegressionFixtureError.notInBundle(missing).description))
        }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            return .failure(.unreadable("unreadable manifest: \(error)"))
        }
        return GoldenManifest.parse(data)
    }

    /// The frames of `<folder>/<name>.json` in `bundle` (`manifest(at:missing:)` of the bundle lookup).
    /// Cost: O(n) in the file size.
    public static func manifest(bundle: Bundle, name: String = goldenManifestName,
                                folder: String = fixturesFolder) -> Result<[String: Any], GoldenManifestError> {
        manifest(at: url(bundle: bundle, name: name, folder: folder), missing: relativePath(name: name, folder: folder))
    }

    /// The pinned digests by key of `<folder>/<name>.json` in `bundle` (`GoldenManifest.pins` of the frames), or
    /// the reason; the caller records `manifestIssue(_:)`. Cost: O(n) in the file size.
    public static func manifestPins(bundle: Bundle, name: String = goldenManifestName,
                                    folder: String = fixturesFolder) -> Result<[String: String], GoldenManifestError> {
        manifest(bundle: bundle, name: name, folder: folder).map { GoldenManifest.pins($0) }
    }

    /// The issue text of an unusable manifest, "golden manifest: <reason>", as the games record it. Cost: O(1).
    public static func manifestIssue(_ error: GoldenManifestError) -> String {
        "golden manifest: \(error)"
    }

    /// `pins` split into the recorded ones and the names still "RECORD" (sorted). Cost: O(k log k).
    public static func pins(_ pins: [String: String]) -> (pinned: [String: String], recording: [String]) {
        var pinned: [String: String] = [:]
        var recording: [String] = []
        for (name, value) in pins {
            if value == record {
                recording.append(name)
            } else {
                pinned[name] = value
            }
        }
        return (pinned, recording.sorted())
    }

    // MARK: - Save bytes

    /// `data` with bit 0 of the byte at `index` flipped (`index` must be in range). Cost: O(n).
    public static func flipped(_ data: Data, at index: Int) -> Data {
        var bytes: [UInt8] = Array(data)
        bytes[index] ^= 0x01
        return Data(bytes)
    }

    /// The index of the first `"` in `data` (a JSON object's first key's opening quote), counted from 0, or nil.
    /// Cost: O(n).
    public static func firstQuote(_ data: Data) -> Int? {
        let bytes: [UInt8] = Array(data)
        for index in 0..<bytes.count where bytes[index] == 0x22 { return index }
        return nil
    }

    // MARK: - Session transcript

    /// The pinned transcript `<folder>/<name>.json` in `bundle`. Throws `RegressionFixtureError.notInBundle`
    /// ("Fixtures/session-transcript.json is not in the test bundle"; the caller records it), the read error or the
    /// decoder's error. Cost: O(n) in the file size.
    public static func pinnedTranscript(bundle: Bundle, name: String = sessionTranscriptName,
                                        folder: String = fixturesFolder) throws -> SessionTranscript {
        try SessionTranscript.decode(load(bundle: bundle, name: name, folder: folder))
    }

    /// Writes `transcript` to `url` atomically with `SessionTranscript.encoded()` (sorted keys, one final LF). The
    /// caller prints its own probe line. Throws the encoder's or the write's error. Cost: O(n) in the checkpoints.
    public static func write(_ transcript: SessionTranscript, to url: URL) throws {
        let data: Data = try transcript.encoded()
        try data.write(to: url, options: .atomic)
    }

    /// The source path of a fixture next to a test file (`GoldenManifest.sourceURL`): pass `#filePath`.
    /// Path math only. Cost: O(path length).
    public static func sourceURL(testFile: String, name: String, folder: String = fixturesFolder) -> URL {
        GoldenManifest.sourceURL(testFile: testFile, folder: folder, name: name)
    }
}

/// The comparison of a parity grid drawn on the GPU with its CPU twin, one expected colour per cell.
public enum ParityGrid {
    /// Whether a `width` × `height` RGBA frame of `pixels` can hold a `grid` × `grid` comparison: at least one pixel
    /// per cell and exactly 4 bytes per pixel (the games' `covered`). Cost: O(1).
    public static func covers(pixels: [UInt8], width: Int, height: Int, grid: Int) -> Bool {
        width * height >= grid * grid && pixels.count == width * height * 4
    }

    /// The largest absolute byte difference over R, G and B between each pixel and the expected colour of its cell,
    /// and the number of distinct cells compared. Pixel (x, y) falls in cell cy * grid + cx with
    /// cx = ⌊(x + 0.5) · grid / width⌋ and cy = ⌊(y + 0.5) · grid / height⌋, row 0 first, exactly as the games
    /// compute it; `expected` holds grid × grid colours in that order. A pixel outside `pixels` or whose cell is
    /// outside `expected` is skipped and its cell not counted, so `cells == grid * grid` proves full coverage.
    /// Cost: O(width · height).
    public static func worstError(pixels: [UInt8], width: Int, height: Int, grid: Int,
                                  expected: [SIMD3<Int>]) -> (worst: Int, cells: Int) {
        var worst: Int = 0
        var cellsSeen: Set<Int> = []
        guard width > 0, height > 0, grid > 0 else { return (0, 0) }
        for y in 0..<height {
            let cy: Int = Int(((Double(y) + 0.5) * Double(grid) / Double(height)).rounded(.down))
            for x in 0..<width {
                let cx: Int = Int(((Double(x) + 0.5) * Double(grid) / Double(width)).rounded(.down))
                let cell: Int = cy * grid + cx
                let i: Int = (y * width + x) * 4
                guard cell >= 0, cell < expected.count, i + 2 < pixels.count else { continue }
                cellsSeen.insert(cell)
                let want: SIMD3<Int> = expected[cell]
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want[c])) }
            }
        }
        return (worst, cellsSeen.count)
    }
}
