// RegressionBodiesTests — feature R03-G04-09 T-R03G0409-005 (agent C) (research D9, lifts L6, L8, L9): the shared
// regression bodies (`GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`, `alterationProblems`,
// `ShaderSourcePins.check`, `FootprintCycles.recordRun`, `SessionCheckpoint.probe`, `SessionTranscript.checkOrWrite`)
// on in-memory values, with every logged line and issue text compared with the literal Prism Symphony, Ripple
// Clockwork and Harmonic Helix print or record today; then the three games' committed fixtures written back through
// the write path byte-equal. Writes go to a fresh folder under the temporary directory. Synthetic digests only. No
// clock, no random source.
import Foundation
import Testing
import VisualCoreTestSupport

/// A synthetic digest: 64 copies of `character`.
private func hex(_ character: Character) -> String {
    String(repeating: character, count: 64)
}

/// A fresh, empty folder under the temporary directory, named after `name`.
private func scratchFolder(_ name: String) throws -> URL {
    let url: URL = FileManager.default.temporaryDirectory
        .appendingPathComponent("vc-regression-bodies-" + name, isDirectory: true)
    if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
    }
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// The committed fixture `<name>.json` of round-three game `game` (this file is
/// Packages/VisualCore/Tests/VisualCoreTestSupportTests/<file>).
private func committedFixture(_ game: String, _ name: String, file: String = #filePath) -> URL {
    var url: URL = URL(fileURLWithPath: file)
    for _ in 0..<4 { url = url.deletingLastPathComponent() }
    return url.appendingPathComponent("ExperiencesRound03", isDirectory: true)
        .appendingPathComponent(game, isDirectory: true)
        .appendingPathComponent("ExperienceTests", isDirectory: true)
        .appendingPathComponent("Fixtures", isDirectory: true)
        .appendingPathComponent(name + ".json")
}

/// The three games whose copies the bodies replace.
private let games: [String] = ["PrismSymphony", "RippleClockwork", "HarmonicHelix"]

/// A small golden set: two level frames and the hero.
private let frames: [(key: String, tier: Int)] = [("xx-001-t0", 0), ("xx-001-t1", 1), ("hero", 0)]

/// Well-formed pins for `frames`.
// The hero pin is not a palindrome, so its reversal (the altered-hero case) is a different digest, as a real one is.
private let framePins: [String: String] = ["xx-001-t0": hex("a"), "xx-001-t1": hex("b"),
                                           "hero": String(hex("c").dropLast()) + "d"]

/// A checkpoint with synthetic digests.
private func checkpoint(_ name: String, _ character: Character) -> SessionCheckpoint {
    SessionCheckpoint(name: name, core: hex(character), frame: hex("f"), accessibility: "Status \(name)")
}

/// An error that is not a missing fixture.
private struct DecodeFailure: Error, CustomStringConvertible {
    var description: String { "the transcript does not decode" }
}

@Suite struct RegressionBodiesTests {
    // MARK: - L6: the manifest names every frame

    @Test func namingProblemsSkipUnderTheWriteSwitch() {
        var lines: [String] = []
        var loads: Int = 0
        let issues: [String] = GoldenManifest.namingProblems(
            wanted: ["hero"], writing: true,
            manifest: { () -> Result<[String: Any], GoldenManifestError> in
                loads += 1
                return .success([:])
            },
            log: { lines.append($0) })
        #expect(issues.isEmpty)
        #expect(loads == 0)
        #expect(lines == ["PROBE golden-manifest check skipped (VC_WRITE_GOLDENS=1 writes it)"])
    }

    @Test func namingProblemsNameTheManifestAsTheGamesDo() {
        var lines: [String] = []
        let unusable: [String] = GoldenManifest.namingProblems(
            wanted: ["hero"], writing: false,
            manifest: { .failure(.unreadable("no frames object")) }, log: { lines.append($0) })
        #expect(unusable == ["golden manifest: no frames object"])
        #expect(lines.isEmpty)

        let raw: [String: Any] = ["hero": hex("c"), "xx-099-t0": hex("d")]
        let wanted: Set<String> = ["hero", "xx-001-t0"]
        let found: [String] = GoldenManifest.namingProblems(wanted: wanted, writing: false,
                                                            manifest: { .success(raw) }, log: { lines.append($0) })
        #expect(found == ["golden manifest: missing key xx-001-t0", "golden manifest: extra key xx-099-t0"])
        #expect(lines == ["PROBE golden-manifest keys=2 wanted=2"])
    }

    // MARK: - L6: compare or write

    @Test func checkOrWriteComparesWithThePins() throws {
        var lines: [String] = []
        let url: URL = try scratchFolder("compare").appendingPathComponent("golden-frames.json")
        var drawn: [String: String] = framePins
        drawn["hero"] = hex("e")
        drawn["xx-001-t1"] = nil
        var pins: [String: String] = framePins
        pins["xx-001-t0"] = nil
        let issues: [String] = try GoldenManifest.checkOrWrite(digests: drawn, frames: frames, pins: pins,
                                                               fixture: url, writing: false,
                                                               log: { lines.append($0) })
        #expect(issues == ["xx-001-t0 tier 0: no pin in the golden manifest",
                           "hero tier 0: sha256 \(hex("e")), pinned \(framePins["hero"] ?? "")"])
        #expect(lines.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path), "comparing writes nothing")
        let clean: [String] = try GoldenManifest.checkOrWrite(digests: framePins, frames: frames, pins: framePins,
                                                              fixture: url, writing: false)
        #expect(clean.isEmpty)
    }

    @Test func checkOrWriteWritesTheManifestAndFailsOnPurpose() throws {
        var lines: [String] = []
        let url: URL = try scratchFolder("write").appendingPathComponent("golden-frames.json")
        let issues: [String] = try GoldenManifest.checkOrWrite(digests: framePins, frames: frames, pins: [:],
                                                               fixture: url, writing: true,
                                                               log: { lines.append($0) })
        let note: String = "golden manifest regenerated (VC_WRITE_GOLDENS=1); commit it and rerun without the switch"
        #expect(issues == [note])
        #expect(GoldenManifest.regeneratedNote == note)
        #expect(lines == ["PROBE golden-manifest written frames=3 path=\(url.path)"])
        let written: Data = try Data(contentsOf: url)
        #expect(written == Data(GoldenManifest.text(framePins).utf8))
    }

    // MARK: - L6: alterations

    @Test func alterationPinsKeepCompleteCommittedPins() {
        var lines: [String] = []
        let wanted: Set<String> = ["hero", "xx-001-t0", "xx-001-t1"]
        let kept: [String: String] = GoldenManifest.alterationPins(committed: framePins, wanted: wanted,
                                                                   log: { lines.append($0) })
        #expect(kept == framePins)
        #expect(lines.isEmpty)

        var partial: [String: String] = framePins
        partial["hero"] = "RECORD"
        let standIn: [String: String] = GoldenManifest.alterationPins(committed: partial, wanted: wanted,
                                                                      log: { lines.append($0) })
        #expect(lines == ["PROBE golden-alterations stand-in digests (the manifest does not name every frame yet)"])
        #expect(standIn.count == 3)
        #expect(standIn["hero"] == ShaderSourcePins.digest("golden-stand-in-hero"))
        #expect(GoldenManifest.isDigest(standIn["xx-001-t0"] ?? ""))
    }

    @Test func alterationsAreNamedWithRecordedShaderPins() {
        var lines: [String] = []
        let shader: (name: String, text: String) = ("vertex", "void main() { gl_Position = vec4(0.0); }\n")
        let shaderPins: [String: String] = ["vertex": ShaderSourcePins.digest(shader.text), "fragment-x": hex("1")]
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: frames, pins: framePins, extraKey: "xx-099-t0", shader: shader, shaderPins: shaderPins,
            recordTask: "T-R03G0309-017", log: { lines.append($0) })
        #expect(failures.isEmpty, "\(failures)")
        #expect(lines == ["PROBE golden-alterations missing extra malformed frame shader: named"])
    }

    @Test func alterationsSkipTheRecordTableOnlyWhenAsked() {
        let shader: (name: String, text: String) = ("fragment-prism", "void main() {}\n")
        let recording: [String: String] = ["vertex": "RECORD", "fragment-prism": "RECORD"]
        var lines: [String] = []
        let skipped: [String] = GoldenManifest.alterationProblems(
            frames: frames, pins: framePins, extraKey: "xx-099-t0", shader: shader, shaderPins: recording,
            recordTask: "T-R03G0209-015", log: { lines.append($0) })
        #expect(skipped.isEmpty, "\(skipped)")
        #expect(lines == [
            "PROBE golden-alterations shader pinned part skipped: the shader pins are RECORD (T-R03G0209-015)",
            "PROBE golden-alterations missing extra malformed frame shader: named",
        ])
        // Helix passes no task: a RECORD table cannot name the edit, which is a failure.
        let helix: [String] = GoldenManifest.alterationProblems(
            frames: frames, pins: framePins, extraKey: "xx-099-t0", shader: shader, shaderPins: recording,
            recordTask: nil, log: { _ in })
        #expect(helix.count == 1 && (helix.first ?? "").hasPrefix("edited shader fragment-prism, pinned pins"),
                "\(helix)")
    }

    @Test func alterationsReportPinsThatDoNotNameEveryFrame() {
        var pins: [String: String] = framePins
        pins["xx-001-t1"] = nil
        let shader: (name: String, text: String) = ("vertex", "x\n")
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: frames, pins: pins, extraKey: "xx-099-t0", shader: shader,
            shaderPins: ["vertex": ShaderSourcePins.digest(shader.text)], recordTask: nil, log: { _ in })
        #expect(!failures.isEmpty)
        #expect((failures.first ?? "").hasPrefix("the unaltered pins have problems: "), "\(failures)")
    }

    // MARK: - L6: shader pins

    @Test func shaderCheckPrintsAndRecordsAsTheGamesDo() {
        let sources: [(name: String, text: String)] = [("vertex", "a\n"), ("fragment-ring", "b\n"),
                                                        ("fragment-link", "c\n")]
        let ring: String = ShaderSourcePins.digest("b\n")
        let link: String = ShaderSourcePins.digest("c\n")
        let pins: [String: String] = ["vertex": hex("0"), "fragment-ring": "RECORD"]
        var prism: [String] = []
        let prismIssues: [String] = ShaderSourcePins.check(sources, pins: pins, probe: ShaderSourcePins.pinProbe,
                                                           log: { prism.append($0) })
        #expect(prism == ["PROBE shader-pin fragment-ring \(ring)", "PROBE shader-pin fragment-link \(link)"])
        #expect(prismIssues == [
            "shader fragment-ring not pinned yet; record this value: \(ring)",
            "shader fragment-link not pinned yet; record this value: \(link)",
            "shader vertex: sha256 \(ShaderSourcePins.digest("a\n")), pinned \(hex("0"))",
        ])
        var ripple: [String] = []
        let rippleIssues: [String] = ShaderSourcePins.check(sources, pins: pins, log: { ripple.append($0) })
        #expect(ripple == ["PROBE shader-digest fragment-ring \(ring)", "PROBE shader-digest fragment-link \(link)"])
        #expect(rippleIssues == prismIssues)
        var none: [String] = []
        let all: [String: String] = ["vertex": ShaderSourcePins.digest("a\n"), "fragment-ring": ring,
                                     "fragment-link": link]
        #expect(ShaderSourcePins.check(sources, pins: all, log: { none.append($0) }).isEmpty)
        #expect(none.isEmpty)
    }

    // MARK: - L8: the memory frame

    @Test func memoryScriptAndNoteAreTheGames() {
        #expect(FootprintCycles.regressionScript(name: "prism-symphony") == "scripts/prism_symphony_regression.py")
        #expect(FootprintCycles.notIsolatedLine(name: "harmonic-helix")
                    == "harmonic-helix memory: footprint bound not applied (not isolated; run "
                    + "scripts/harmonic_helix_regression.py --only memory)")
        #expect(FootprintCycles.notIsolatedLine(name: "ripple-clockwork")
                    == "ripple-clockwork memory: footprint bound not applied (not isolated; run "
                    + "scripts/ripple_clockwork_regression.py --only memory)")
    }

    @Test func recordRunNotIsolatedRecordsNothingAndSaysWhy() async {
        var lines: [String] = []
        var index: Int = 0
        let readings: [Int] = [1_048_576, 100 * 1_048_576, 1_048_576]
        let result: (messages: [String], readings: [Int]) = await FootprintCycles.recordRun(
            cycles: 3, bound: 1_048_576, isolatedKey: "RIPPLE_CLOCKWORK_MEMORY_ISOLATED", name: "ripple-clockwork",
            environment: [:], log: { lines.append($0) },
            footprint: { () -> Int? in
                defer { index += 1 }
                return readings[index]
            },
            body: { (_: Int) async -> [String] in [] })
        #expect(result.messages.isEmpty)
        #expect(result.readings == readings)
        #expect(lines == [
            "ripple-clockwork memory: cycle 1: 1.00 MB, cycle 2: 100.00 MB, cycle 3: 1.00 MB",
            "ripple-clockwork memory: footprint bound not applied (not isolated; run "
                + "scripts/ripple_clockwork_regression.py --only memory)",
        ])
    }

    @Test func recordRunIsolatedReturnsTheDrifts() async {
        var lines: [String] = []
        var index: Int = 0
        let readings: [Int] = [1_048_576, 100 * 1_048_576]
        let result: (messages: [String], readings: [Int]) = await FootprintCycles.recordRun(
            cycles: 2, bound: 1_048_576, isolatedKey: "HARMONIC_HELIX_MEMORY_ISOLATED", name: "harmonic-helix",
            environment: ["HARMONIC_HELIX_MEMORY_ISOLATED": "1"], log: { lines.append($0) },
            footprint: { () -> Int? in
                defer { index += 1 }
                return readings[index]
            },
            body: { (_: Int) async -> [String] in [] })
        #expect(result.messages == FootprintCycles.drifts(readings, bound: 1_048_576))
        #expect(result.messages.count == 1)
        #expect(lines == ["harmonic-helix memory: cycle 1: 1.00 MB, cycle 2: 100.00 MB"])
    }

    @Test func recordRunEarlyStopFollowsTheGame() async {
        // Ripple and Helix: the unreadable note alone, no summary.
        var lines: [String] = []
        let stopped: (messages: [String], readings: [Int]) = await FootprintCycles.recordRun(
            cycles: 3, bound: 1, isolatedKey: "K", name: "harmonic-helix", environment: [:],
            log: { lines.append($0) }, footprint: { () -> Int? in nil },
            body: { (cycle: Int) async -> [String] in ["cycle \(cycle) body"] })
        #expect(stopped.messages == ["cycle 1 body", FootprintCycles.unreadable(cycle: 1, readings: [])])
        #expect(lines.isEmpty)

        // Prism: every message, the summary, the count note, the not-isolated line.
        var prism: [String] = []
        let summarized: (messages: [String], readings: [Int]) = await FootprintCycles.recordRun(
            cycles: 3, bound: 1, isolatedKey: "PRISM_SYMPHONY_MEMORY_ISOLATED", name: "prism-symphony",
            earlyStop: .summarize, environment: [:], log: { prism.append($0) }, footprint: { () -> Int? in nil },
            body: { (cycle: Int) async -> [String] in ["cycle \(cycle) body"] })
        #expect(summarized.messages == ["cycle 1 body", FootprintCycles.unreadable(cycle: 1, readings: []),
                                        "0 readings: "])
        #expect(prism == ["prism-symphony memory: ",
                          "prism-symphony memory: footprint bound not applied (not isolated; run "
                            + "scripts/prism_symphony_regression.py --only memory)"])
    }

    @Test func recordRunPrismKeepsTheBodyMessages() async {
        var lines: [String] = []
        let result: (messages: [String], readings: [Int]) = await FootprintCycles.recordRun(
            cycles: 2, bound: 1, isolatedKey: "PRISM_SYMPHONY_MEMORY_ISOLATED", name: "prism-symphony",
            earlyStop: .summarize, environment: ["PRISM_SYMPHONY_MEMORY_ISOLATED": "1"], log: { lines.append($0) },
            footprint: { () -> Int? in 2_097_152 },
            body: { (cycle: Int) async -> [String] in ["cycle \(cycle) lit: leaked"] })
        #expect(result.messages == ["cycle 1 lit: leaked", "cycle 2 lit: leaked"])
        #expect(lines == ["prism-symphony memory: cycle 1: 2.00 MB, cycle 2: 2.00 MB"])
    }

    // MARK: - L9: the session transcript

    @Test func checkpointProbeIsTheGamesLine() {
        let point: SessionCheckpoint = SessionCheckpoint(name: "touch-turn", core: hex("a"), frame: hex("b"),
                                                         accessibility: "Level 1. Ring 2 selected")
        #expect(point.probe(code: "accepted")
                    == "PROBE session touch-turn core=aaaaaaaaaaaa frame=bbbbbbbbbbbb code=accepted "
                    + "a11y=\"Level 1. Ring 2 selected\"")
    }

    @Test func sessionWritesNamingTheFileAndFailsForPrismAndRipple() throws {
        let url: URL = try scratchFolder("session-file").appendingPathComponent("session-transcript.json")
        let session: [SessionCheckpoint] = [checkpoint("fresh", "1"), checkpoint("undo", "2")]
        var lines: [String] = []
        var issues: [String] = []
        try SessionTranscript.checkOrWrite(session, names: ["fresh", "undo"], fixture: url, writing: true,
                                           writtenName: .fileName, failAfterWriting: true,
                                           loadFailure: .recordAndReturn,
                                           pinned: { () throws -> SessionTranscript in throw DecodeFailure() },
                                           record: { issues.append($0) }, log: { lines.append($0) })
        #expect(lines == ["PROBE session-transcript written=session-transcript.json checkpoints=2"])
        #expect(issues == ["session-transcript.json was written (VC_WRITE_GOLDENS=1); run again without it to compare"])
        #expect(try Data(contentsOf: url) == SessionTranscript(checkpoints: session).encoded())
    }

    @Test func sessionWritesNamingThePathForHelix() throws {
        let url: URL = try scratchFolder("session-path").appendingPathComponent("session-transcript.json")
        let session: [SessionCheckpoint] = [checkpoint("fresh", "1")]
        var lines: [String] = []
        var issues: [String] = []
        try SessionTranscript.checkOrWrite(session, names: ["fresh"], fixture: url, writing: true,
                                           writtenName: .path, failAfterWriting: false,
                                           loadFailure: .recordMissingAndThrow,
                                           pinned: { () throws -> SessionTranscript in throw DecodeFailure() },
                                           record: { issues.append($0) }, log: { lines.append($0) })
        #expect(lines == ["PROBE session-transcript written=\(url.path) checkpoints=1"])
        #expect(issues.isEmpty)
    }

    @Test func sessionComparesWithThePinnedTranscript() throws {
        let url: URL = try scratchFolder("session-compare").appendingPathComponent("session-transcript.json")
        let session: [SessionCheckpoint] = [checkpoint("fresh", "1"), checkpoint("undo", "2")]
        let pinned: SessionTranscript = SessionTranscript(checkpoints: [checkpoint("fresh", "1"),
                                                                        checkpoint("undo", "3")])
        var issues: [String] = []
        var lines: [String] = []
        try SessionTranscript.checkOrWrite(session, names: ["fresh", "undo"], fixture: url, writing: false,
                                           writtenName: .fileName, failAfterWriting: true,
                                           loadFailure: .recordMissingAndThrow, pinned: { pinned },
                                           record: { issues.append($0) }, log: { lines.append($0) })
        #expect(issues == ["undo: core digest \(hex("2")), pinned \(hex("3"))"])
        #expect(issues == SessionTranscript.differences(session, pinned: pinned, names: ["fresh", "undo"]))
        #expect(lines.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path), "comparing writes nothing")
    }

    @Test func sessionLoadFailuresFollowTheGame() throws {
        let url: URL = FileManager.default.temporaryDirectory.appendingPathComponent("vc-unused.json")
        let missing: RegressionFixtureError = .notInBundle("Fixtures/session-transcript.json")
        // Prism: any load error is recorded as "<error>" and the test returns.
        var prism: [String] = []
        try SessionTranscript.checkOrWrite([], names: [], fixture: url, writing: false, writtenName: .fileName,
                                           failAfterWriting: true, loadFailure: .recordAndReturn,
                                           pinned: { () throws -> SessionTranscript in throw missing },
                                           record: { prism.append($0) })
        #expect(prism == ["Fixtures/session-transcript.json is not in the test bundle"])
        try SessionTranscript.checkOrWrite([], names: [], fixture: url, writing: false, writtenName: .fileName,
                                           failAfterWriting: true, loadFailure: .recordAndReturn,
                                           pinned: { () throws -> SessionTranscript in throw DecodeFailure() },
                                           record: { prism.append($0) })
        #expect(prism.last == "the transcript does not decode")

        // Ripple and Helix: a missing fixture is recorded, then CocoaError(.fileNoSuchFile) is thrown.
        var ripple: [String] = []
        var thrown: (any Error)? = nil
        do {
            try SessionTranscript.checkOrWrite([], names: [], fixture: url, writing: false, writtenName: .fileName,
                                               failAfterWriting: true, loadFailure: .recordMissingAndThrow,
                                               pinned: { () throws -> SessionTranscript in throw missing },
                                               record: { ripple.append($0) })
        } catch {
            thrown = error
        }
        #expect(ripple == ["Fixtures/session-transcript.json is not in the test bundle"])
        #expect((thrown as? CocoaError)?.code == .fileNoSuchFile)
        // Any other load error is rethrown unrecorded.
        #expect(throws: DecodeFailure.self) {
            try SessionTranscript.checkOrWrite([], names: [], fixture: url, writing: false, writtenName: .path,
                                               failAfterWriting: false, loadFailure: .recordMissingAndThrow,
                                               pinned: { () throws -> SessionTranscript in throw DecodeFailure() },
                                               record: { ripple.append($0) })
        }
        #expect(ripple.count == 1)
    }

    // MARK: - The committed fixtures written back byte-equal

    @Test(arguments: games)
    func committedManifestWritesBackByteEqual(game: String) throws {
        let committed: URL = committedFixture(game, "golden-frames")
        let data: Data = try Data(contentsOf: committed)
        let pins: [String: String]
        switch GoldenManifest.parse(data) {
        case .failure(let error):
            Issue.record(Comment(rawValue: "\(game): \(error)"))
            return
        case .success(let raw):
            pins = GoldenManifest.pins(raw)
        }
        var keyed: [(key: String, tier: Int)] = []
        for key in pins.keys.sorted() { keyed.append((key, 0)) }
        let url: URL = try scratchFolder("manifest-" + game).appendingPathComponent("golden-frames.json")
        let compared: [String] = try GoldenManifest.checkOrWrite(digests: pins, frames: keyed, pins: pins,
                                                                 fixture: url, writing: false)
        #expect(compared.isEmpty, "\(game): \(compared)")
        _ = try GoldenManifest.checkOrWrite(digests: pins, frames: keyed, pins: [:], fixture: url, writing: true,
                                            log: { _ in })
        #expect(try Data(contentsOf: url) == data, "\(game): the written manifest differs from the committed one")
        var lines: [String] = []
        let named: [String] = GoldenManifest.namingProblems(wanted: Set(pins.keys), writing: false,
                                                            manifest: { GoldenManifest.parse(data) },
                                                            log: { lines.append($0) })
        #expect(named.isEmpty, "\(game): \(named)")
        #expect(lines == ["PROBE golden-manifest keys=21 wanted=21"], "\(game): \(lines)")
    }

    @Test(arguments: games)
    func committedTranscriptWritesBackByteEqual(game: String) throws {
        let committed: URL = committedFixture(game, "session-transcript")
        let data: Data = try Data(contentsOf: committed)
        let transcript: SessionTranscript = try SessionTranscript.decode(data)
        var names: [String] = []
        for point in transcript.checkpoints { names.append(point.name) }
        let url: URL = try scratchFolder("session-" + game).appendingPathComponent("session-transcript.json")
        var issues: [String] = []
        try SessionTranscript.checkOrWrite(transcript.checkpoints, names: names, fixture: url, writing: false,
                                           writtenName: .fileName, failAfterWriting: true,
                                           loadFailure: .recordMissingAndThrow, pinned: { transcript },
                                           record: { issues.append($0) })
        #expect(issues.isEmpty, "\(game): \(issues)")
        try SessionTranscript.checkOrWrite(transcript.checkpoints, names: names, fixture: url, writing: true,
                                           writtenName: .fileName, failAfterWriting: false,
                                           loadFailure: .recordMissingAndThrow, pinned: { transcript },
                                           record: { issues.append($0) }, log: { _ in })
        #expect(issues.isEmpty)
        #expect(try Data(contentsOf: url) == data, "\(game): the written transcript differs from the committed one")
    }
}
