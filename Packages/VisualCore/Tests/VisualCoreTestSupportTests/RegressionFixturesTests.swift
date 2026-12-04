// RegressionFixturesTests — feature R03-G03-09 T-R03G0309-004 (agent B) (FR-R03G0309-012; research D9): the
// fixture helpers lifted from Ripple Clockwork and Harmonic Helix (RegressionFixtures, ParityGrid,
// FootprintCycles.run) on in-memory values with the games' exact messages, then on the two games' committed fixtures
// read from disk (located from `#filePath`): each golden manifest and session transcript decodes and re-encodes
// byte-equal (`GoldenManifest.text`, `SessionTranscript.encoded`), and the bundle lookup finds them in the games'
// test folder. Synthetic 64-hex digests only. No clock, no random source.
import Foundation
import Testing
import VisualCoreTestSupport

/// A synthetic digest: 64 copies of `character`.
private func hex(_ character: Character) -> String {
    String(repeating: character, count: 64)
}

/// The repository's Packages folder: this file is Packages/VisualCore/Tests/VisualCoreTestSupportTests/<file>.
private func packagesFolder(_ file: String = #filePath) -> URL {
    var url: URL = URL(fileURLWithPath: file)
    for _ in 0..<4 { url = url.deletingLastPathComponent() }
    return url
}

/// The ExperienceTests folder of the round-three game `game`.
private func experienceTests(_ game: String) -> URL {
    packagesFolder().appendingPathComponent("ExperiencesRound03", isDirectory: true)
        .appendingPathComponent(game, isDirectory: true)
        .appendingPathComponent("ExperienceTests", isDirectory: true)
}

/// The committed fixture `<name>.json` of `game`.
private func committedFixture(_ game: String, _ name: String) -> URL {
    experienceTests(game).appendingPathComponent("Fixtures", isDirectory: true)
        .appendingPathComponent(name + ".json")
}

/// The two games whose fixtures are checked.
private let games: [String] = ["RippleClockwork", "HarmonicHelix"]

@Suite struct RegressionFixturesTests {
    // MARK: - Write switches

    @Test func writeSwitchesReadTheEnvironment() {
        #expect(RegressionFixtures.writeGoldensKey == "VC_WRITE_GOLDENS")
        #expect(RegressionFixtures.writeStillsKey == "VC_WRITE_STILLS")
        #expect(RegressionFixtures.isWritingGoldens(in: ["VC_WRITE_GOLDENS": "1"]))
        #expect(!RegressionFixtures.isWritingGoldens(in: ["VC_WRITE_GOLDENS": "true"]))
        #expect(!RegressionFixtures.isWritingGoldens(in: ["VC_WRITE_GOLDENS": ""]))
        #expect(!RegressionFixtures.isWritingGoldens(in: [:]))
        #expect(RegressionFixtures.stillsFolderSetting(in: ["VC_WRITE_STILLS": "stills"]) == "stills")
        #expect(RegressionFixtures.stillsFolderSetting(in: ["VC_WRITE_STILLS": ""]) == nil)
        #expect(RegressionFixtures.stillsFolderSetting(in: [:]) == nil)
    }

    // MARK: - Lookup and manifest

    @Test func missingFixturesAreNamedAsTheGamesNameThem() {
        let missing: String = RegressionFixtures.relativePath(name: "golden-frames")
        #expect(missing == "Fixtures/golden-frames.json")
        switch RegressionFixtures.manifest(at: nil, missing: missing) {
        case .success:
            Issue.record("a nil URL gave a manifest")
        case .failure(let error):
            #expect(error.description == "Fixtures/golden-frames.json is not in the test bundle")
            #expect(RegressionFixtures.manifestIssue(error)
                    == "golden manifest: Fixtures/golden-frames.json is not in the test bundle")
        }
        let notInBundle: RegressionFixtureError = .notInBundle("Fixtures/session-transcript.json")
        #expect(notInBundle.description == "Fixtures/session-transcript.json is not in the test bundle")
        let unread: URL = packagesFolder().appendingPathComponent("no-such-fixture-\(hex("0")).json")
        switch RegressionFixtures.manifest(at: unread, missing: missing) {
        case .success:
            Issue.record("a missing file gave a manifest")
        case .failure(let error):
            #expect(error.description.hasPrefix("unreadable manifest: "))
        }
    }

    @Test func pinsSplitOutTheRecordEntriesSorted() {
        let split = RegressionFixtures.pins(["vertex": hex("a"), "fragment-ring": "RECORD",
                                             "fragment-matte": "RECORD", "fragment-path": hex("b")])
        #expect(split.pinned == ["vertex": hex("a"), "fragment-path": hex("b")])
        #expect(split.recording == ["fragment-matte", "fragment-ring"])
        let empty = RegressionFixtures.pins([:])
        #expect(empty.pinned.isEmpty && empty.recording.isEmpty)
    }

    // MARK: - Save bytes

    @Test func flippedTogglesBitZeroOfOneByte() {
        let data: Data = Data(Array("{\"a\":1}".utf8))
        let first: Data = RegressionFixtures.flipped(data, at: 0)
        #expect(Array(first) == [0x7A] + Array(data).dropFirst())
        #expect(RegressionFixtures.flipped(first, at: 0) == data)
        let last: Data = RegressionFixtures.flipped(data, at: data.count - 1)
        #expect(Array(last).last == 0x7C)
        #expect(Array(last).dropLast() == Array(data).dropLast())
    }

    @Test func firstQuoteIsZeroBased() {
        #expect(RegressionFixtures.firstQuote(Data(Array("{\"a\":1}".utf8))) == 1)
        #expect(RegressionFixtures.firstQuote(Data(Array("\"x\"".utf8))) == 0)
        #expect(RegressionFixtures.firstQuote(Data(Array("{}".utf8))) == nil)
        #expect(RegressionFixtures.firstQuote(Data()) == nil)
    }

    // MARK: - Transcript write and source URL

    @Test func sourceURLIsTheFolderNextToTheTestFile() {
        let url: URL = RegressionFixtures.sourceURL(testFile: "/r/Game/ExperienceTests/GameSessionTests.swift",
                                                    name: "session-transcript")
        #expect(url.path == "/r/Game/ExperienceTests/Fixtures/session-transcript.json")
    }

    @Test func writeStoresTheSharedEncoding() throws {
        let transcript: SessionTranscript = SessionTranscript(checkpoints: [
            SessionCheckpoint(name: "fresh", core: hex("a"), frame: hex("b"), accessibility: "status: fresh"),
        ])
        let folder: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("vc-regression-fixtures-\(hex("c").prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url: URL = folder.appendingPathComponent("session-transcript.json")
        try RegressionFixtures.write(transcript, to: url)
        let written: Data = try Data(contentsOf: url)
        #expect(written == (try transcript.encoded()))
        #expect(try SessionTranscript.decode(written) == transcript)
    }

    // MARK: - ParityGrid

    @Test func worstErrorComparesEveryCellWithItsColour() {
        let grid: Int = 2
        let width: Int = 4
        let height: Int = 4
        let expected: [SIMD3<Int>] = [SIMD3(10, 20, 30), SIMD3(40, 50, 60), SIMD3(70, 80, 90), SIMD3(100, 110, 120)]
        var pixels: [UInt8] = []
        for y in 0..<height {
            for x in 0..<width {
                let cell: Int = (y / 2) * grid + x / 2
                let want: SIMD3<Int> = expected[cell]
                pixels.append(contentsOf: [UInt8(want[0]), UInt8(want[1]), UInt8(want[2]), 255])
            }
        }
        #expect(ParityGrid.covers(pixels: pixels, width: width, height: height, grid: grid))
        let exact = ParityGrid.worstError(pixels: pixels, width: width, height: height, grid: grid,
                                          expected: expected)
        #expect(exact.worst == 0 && exact.cells == 4)
        var off: [UInt8] = pixels
        off[(3 * width + 3) * 4 + 1] = 113  // cell 3, green: 3 from 110
        off[(0 * width + 1) * 4 + 0] = 5  // cell 0, red: 5 from 10
        off[3] = 0  // alpha is not compared
        let worse = ParityGrid.worstError(pixels: off, width: width, height: height, grid: grid, expected: expected)
        #expect(worse.worst == 5 && worse.cells == 4)
        let short = ParityGrid.worstError(pixels: pixels, width: width, height: height, grid: grid,
                                          expected: Array(expected.prefix(2)))
        #expect(short.cells == 2, "cells outside the expected table are not counted")
        #expect(!ParityGrid.covers(pixels: Array(pixels.dropLast(4)), width: width, height: height, grid: grid))
        #expect(!ParityGrid.covers(pixels: pixels, width: width, height: height, grid: 5), "25 cells need 25 pixels")
    }

    @Test func worstErrorMapsPixelsToCellsAtTheirCentres() {
        // 3 pixels across 2 cells: x = 0 → ⌊0.5·2/3⌋ = 0, x = 1 → ⌊1.5·2/3⌋ = 1, x = 2 → ⌊2.5·2/3⌋ = 1; the one row
        // is cell row ⌊0.5·2/1⌋ = 1, so the cells are 2 and 3.
        let pixels: [UInt8] = [0, 0, 0, 255, 9, 0, 0, 255, 9, 0, 0, 255]
        let result = ParityGrid.worstError(pixels: pixels, width: 3, height: 1, grid: 2,
                                           expected: [SIMD3(7, 7, 7), SIMD3(7, 7, 7), SIMD3(0, 0, 0), SIMD3(9, 0, 0)])
        #expect(result.worst == 0 && result.cells == 2)
    }

    // MARK: - FootprintCycles.run

    @Test func runKeepsMessagesProbesAndDriftsOnlyWhenIsolated() async {
        let mb: Int = 1_048_576
        let readings: [Int] = [10 * mb, 10 * mb, 30 * mb]
        for isolated in [false, true] {
            var next: Int = 0
            let result = await FootprintCycles.run(cycles: 3, bound: 16 * mb, isolated: isolated, footprint: {
                defer { next += 1 }
                return readings[next]
            }, body: { cycle in
                cycle == 2 ? ["cycle 2 lit: leak"] : []
            })
            #expect(result.readings == readings)
            var wanted: [String] = ["cycle 2 lit: leak"]
            if isolated {
                wanted.append("cycle 3 is \(20 * mb) bytes from cycle 1 (bound \(16 * mb)): "
                              + "cycle 1: 10.00 MB, cycle 2: 10.00 MB, cycle 3: 30.00 MB")
            }
            #expect(result.messages == wanted)
        }
    }

    @Test func runStopsAtAnUnreadableFootprint() async {
        var calls: Int = 0
        var bodies: Int = 0
        let result = await FootprintCycles.run(cycles: 5, bound: 1, isolated: true, footprint: {
            calls += 1
            return calls == 3 ? nil : 2_097_152 * calls
        }, body: { _ in
            bodies += 1
            return []
        })
        #expect(bodies == 3 && result.readings == [2_097_152, 4_194_304])
        #expect(result.messages == ["cycle 3: ProcessMemory.footprint() gave no reading (task_info refused); "
                                    + "readings so far: cycle 1: 2.00 MB, cycle 2: 4.00 MB"])
        #expect(FootprintCycles.unreadable(cycle: 1, readings: [])
                == "cycle 1: ProcessMemory.footprint() gave no reading (task_info refused); readings so far: ")
    }

    @Test func runRethrowsTheBodysError() async {
        struct Stop: Error {}
        await #expect(throws: Stop.self) {
            _ = try await FootprintCycles.run(cycles: 2, bound: 1, isolated: false, footprint: { 1 },
                                              body: { _ in throw Stop() })
        }
    }

    // MARK: - The games' committed fixtures

    @Test(arguments: games) func committedManifestReencodesByteEqual(game: String) throws {
        let url: URL = committedFixture(game, "golden-frames")
        let data: Data = try Data(contentsOf: url)
        switch RegressionFixtures.manifest(at: url, missing: "Fixtures/golden-frames.json") {
        case .failure(let error):
            Issue.record("\(game): \(RegressionFixtures.manifestIssue(error))")
        case .success(let frames):
            let pins: [String: String] = GoldenManifest.pins(frames)
            #expect(pins.count == frames.count, "\(game): every frame value is a string")
            #expect(Data(Array(GoldenManifest.text(pins).utf8)) == data, "\(game): manifest re-encodes byte-equal")
        }
    }

    @Test(arguments: games) func committedTranscriptReencodesByteEqual(game: String) throws {
        let data: Data = try Data(contentsOf: committedFixture(game, "session-transcript"))
        let transcript: SessionTranscript = try SessionTranscript.decode(data)
        #expect(transcript.schema == SessionTranscript.currentSchema, "\(game): schema \(transcript.schema)")
        #expect(!transcript.checkpoints.isEmpty, "\(game): the transcript holds checkpoints")
        #expect(try transcript.encoded() == data, "\(game): transcript re-encodes byte-equal")
    }

    @Test(arguments: games) func bundleLookupFindsTheCommittedFixtures(game: String) throws {
        // The games' test folder opened as a flat bundle: `Fixtures/<name>.json` resolves as in `Bundle.module`.
        let bundle: Bundle = try #require(Bundle(url: experienceTests(game)), "\(game): no bundle")
        let transcript: SessionTranscript = try RegressionFixtures.pinnedTranscript(bundle: bundle)
        let onDisk: Data = try Data(contentsOf: committedFixture(game, "session-transcript"))
        #expect(try transcript.encoded() == onDisk)
        #expect(try RegressionFixtures.load(bundle: bundle, name: "golden-frames")
                == (try Data(contentsOf: committedFixture(game, "golden-frames"))))
        switch RegressionFixtures.manifestPins(bundle: bundle) {
        case .failure(let error):
            Issue.record("\(game): \(RegressionFixtures.manifestIssue(error))")
        case .success(let pins):
            #expect(pins["hero"].map(GoldenManifest.isDigest) == true, "\(game): the hero frame is pinned")
        }
        #expect(throws: RegressionFixtureError.notInBundle("Fixtures/no-such-fixture.json")) {
            _ = try RegressionFixtures.load(bundle: bundle, name: "no-such-fixture")
        }
    }
}
