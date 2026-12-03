// RegressionSupportTests — feature R03-G02-09 T-R03G0209-004 (agent B): the shared regression helpers lifted from
// Harmonic Helix (GoldenManifest, ShaderSourcePins, SessionTranscript, FootprintCycles) on in-memory values. Expected
// texts are written out by hand, byte for byte, in the format of Helix's committed fixtures. Synthetic 64-hex digests
// only. No clock, no random source, no file access.
import Foundation
import Testing
import VisualCoreTestSupport

/// A synthetic digest: 64 copies of `character`.
private func hex(_ character: Character) -> String {
    String(repeating: character, count: 64)
}

/// The reason `data` is refused by `GoldenManifest.parse`, or nil when it parses.
private func parseFailure(_ data: Data) -> String? {
    switch GoldenManifest.parse(data) {
    case .success:
        return nil
    case .failure(let error):
        return error.description
    }
}

/// Three checkpoints with synthetic digests.
private func sampleCheckpoints() -> [SessionCheckpoint] {
    var result: [SessionCheckpoint] = []
    let names: [String] = ["fresh", "undo", "save"]
    let letters: [Character] = ["a", "b", "c"]
    for index in 0..<names.count {
        result.append(SessionCheckpoint(name: names[index], core: hex(letters[index]), frame: hex("d"),
                                        accessibility: "status: \(names[index]) | Dial 1: step \(index) of 4"))
    }
    return result
}

@Suite struct RegressionSupportTests {
    // MARK: - GoldenManifest

    @Test func isDigestAcceptsOnly64LowercaseHex() {
        #expect(GoldenManifest.isDigest(hex("a")))
        #expect(GoldenManifest.isDigest("0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"))
        #expect(!GoldenManifest.isDigest(hex("A")))
        #expect(!GoldenManifest.isDigest(hex("g")))
        #expect(!GoldenManifest.isDigest(String(repeating: "a", count: 63)))
        #expect(!GoldenManifest.isDigest(String(repeating: "a", count: 65)))
        #expect(!GoldenManifest.isDigest(""))
        #expect(GoldenManifest.schema == 1)
    }

    @Test func parseNamesEachUnusableManifest() {
        let notJSON: String? = parseFailure(Data("not json".utf8))
        #expect((notJSON ?? "").hasPrefix("unreadable manifest: "), "\(notJSON ?? "nil")")
        #expect(parseFailure(Data("[1, 2]".utf8)) == "not a JSON object")
        #expect(parseFailure(Data("{\"frames\": {}, \"schema\": 2}".utf8)) == "schema Optional(2) is not 1")
        #expect(parseFailure(Data("{\"frames\": {}}".utf8)) == "schema nil is not 1")
        #expect(parseFailure(Data("{\"schema\": 1}".utf8)) == "no frames object")
        #expect(parseFailure(Data("{\"frames\": [], \"schema\": 1}".utf8)) == "no frames object")
        let error: GoldenManifestError = .unreadable("no frames object")
        #expect(error == GoldenManifestError.unreadable("no frames object"))
        #expect("\(error)" == "no frames object")
    }

    @Test func parseAndPinsKeepStringValues() {
        let json: String = "{\"frames\": {\"hero\": \"\(hex("a"))\", \"odd\": 5}, \"schema\": 1}"
        switch GoldenManifest.parse(Data(json.utf8)) {
        case .failure(let error):
            Issue.record("parse failed: \(error)")
        case .success(let raw):
            #expect(raw.count == 2)
            #expect(GoldenManifest.pins(raw) == ["hero": hex("a")])
        }
    }

    @Test func problemsNameMissingExtraAndMalformedKeys() {
        let wanted: Set<String> = ["hero", "lv-001-t0", "lv-001-t1"]
        var raw: [String: Any] = ["hero": hex("a"), "lv-001-t0": hex("b"), "lv-001-t1": hex("c")]
        #expect(GoldenManifest.problems(raw, wanted: wanted).isEmpty)

        var missing: [String: Any] = raw
        missing["lv-001-t0"] = nil
        #expect(GoldenManifest.problems(missing, wanted: wanted) == ["missing key lv-001-t0"])

        var extra: [String: Any] = raw
        extra["lv-099-t0"] = hex("e")
        #expect(GoldenManifest.problems(extra, wanted: wanted) == ["extra key lv-099-t0"])

        var malformed: [String: Any] = raw
        malformed["hero"] = "not-a-digest"
        malformed["lv-001-t1"] = 5
        let expected: [String] = ["malformed key hero (Optional(\"not-a-digest\"))",
                                  "malformed key lv-001-t1 (Optional(5))"]
        #expect(GoldenManifest.problems(malformed, wanted: wanted) == expected)

        // Order: missing (wanted sorted), extra (present sorted), malformed (present sorted).
        raw["lv-001-t0"] = nil
        raw["zz-extra"] = hex("f")
        raw["aa-extra"] = hex("f")
        raw["hero"] = hex("A")
        let ordered: [String] = ["missing key lv-001-t0", "extra key aa-extra", "extra key zz-extra",
                                 "malformed key hero (Optional(\"\(hex("A"))\"))"]
        #expect(GoldenManifest.problems(raw, wanted: wanted) == ordered)
    }

    @Test func mismatchesNameKeyAndTierInFrameOrder() {
        let frames: [(key: String, tier: Int)] = [("lv-001-t0", 0), ("lv-001-t3", 3), ("hero", 0), ("lv-002-t1", 1)]
        let pins: [String: String] = ["lv-001-t0": hex("a"), "lv-001-t3": hex("b"), "hero": hex("c")]
        var drawn: [String: String] = pins
        #expect(GoldenManifest.mismatches(frames: frames, digests: drawn, pins: pins).isEmpty)

        drawn["hero"] = hex("e")
        drawn["lv-001-t3"] = hex("f")
        drawn["lv-002-t1"] = hex("1")
        let expected: [String] = [
            "lv-001-t3 tier 3: sha256 \(hex("f")), pinned \(hex("b"))",
            "hero tier 0: sha256 \(hex("e")), pinned \(hex("c"))",
            "lv-002-t1 tier 1: no pin in the golden manifest",
        ]
        #expect(GoldenManifest.mismatches(frames: frames, digests: drawn, pins: pins) == expected)

        // A frame that was not drawn is skipped.
        var partial: [String: String] = pins
        partial["hero"] = nil
        #expect(GoldenManifest.mismatches(frames: frames, digests: partial, pins: pins).isEmpty)
    }

    @Test func textIsByteEqualToTheCommittedManifestFormat() {
        // The format of Packages/ExperiencesRound03/HarmonicHelix/ExperienceTests/Fixtures/golden-frames.json,
        // written out by hand for two keys.
        let committed: String = "{\n"
            + "  \"frames\": {\n"
            + "    \"hero\": \"\(hex("a"))\",\n"
            + "    \"lv-001-t0\": \"\(hex("b"))\"\n"
            + "  },\n"
            + "  \"schema\": 1\n"
            + "}\n"
        let digests: [String: String] = ["lv-001-t0": hex("b"), "hero": hex("a")]
        #expect(GoldenManifest.text(digests) == committed)

        // Parsing the committed text and writing its pins gives the same bytes.
        switch GoldenManifest.parse(Data(committed.utf8)) {
        case .failure(let error):
            Issue.record("parse failed: \(error)")
        case .success(let raw):
            let pins: [String: String] = GoldenManifest.pins(raw)
            #expect(Data(GoldenManifest.text(pins).utf8) == Data(committed.utf8))
            #expect(GoldenManifest.problems(raw, wanted: ["hero", "lv-001-t0"]).isEmpty)
        }
        #expect(GoldenManifest.text([:]) == "{\n  \"frames\": {\n\n  },\n  \"schema\": 1\n}\n")
    }

    @Test func sourceURLIsNextToTheTestFile() {
        let url: URL = GoldenManifest.sourceURL(testFile: "/repo/Game/ExperienceTests/GameGoldenTests.swift",
                                                folder: "Fixtures", name: "golden-frames")
        #expect(url.path == "/repo/Game/ExperienceTests/Fixtures/golden-frames.json")
    }

    // MARK: - ShaderSourcePins

    @Test func shaderDigestIsSHA256OfUTF8() {
        #expect(ShaderSourcePins.digest("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(ShaderSourcePins.digest("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        #expect(ShaderSourcePins.record == "RECORD")
    }

    @Test func shaderMismatchesAndUnrecorded() {
        let abc: String = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        let edited: String = ShaderSourcePins.digest("abc\n// edited\n")
        let sources: [(name: String, text: String)] = [("vertex", "abc"), ("fragment-a", "abc"),
                                                      ("fragment-b", "abc"), ("fragment-c", "abc")]
        let pins: [String: String] = ["vertex": abc, "fragment-a": "RECORD", "fragment-c": hex("a")]
        let changed: [String] = ["shader fragment-c: sha256 \(abc), pinned \(hex("a"))"]
        #expect(ShaderSourcePins.mismatches(sources, pins: pins) == changed)
        let editedSources: [(name: String, text: String)] = [("vertex", "abc\n// edited\n")]
        let editedNote: [String] = ["shader vertex: sha256 \(edited), pinned \(abc)"]
        #expect(ShaderSourcePins.mismatches(editedSources, pins: pins) == editedNote)

        let unrecorded: [(name: String, digest: String)] = ShaderSourcePins.unrecorded(sources, pins: pins)
        #expect(unrecorded.count == 2)
        if unrecorded.count == 2 {
            #expect(unrecorded[0].name == "fragment-a" && unrecorded[0].digest == abc)
            #expect(unrecorded[1].name == "fragment-b" && unrecorded[1].digest == abc)
        }
        #expect(ShaderSourcePins.unrecorded([("vertex", "abc")], pins: pins).isEmpty)
    }

    // MARK: - SessionTranscript

    @Test func transcriptRoundTripsAndEncodesInTheFixtureFormat() throws {
        let checkpoints: [SessionCheckpoint] = sampleCheckpoints()
        let transcript: SessionTranscript = SessionTranscript(checkpoints: checkpoints)
        #expect(transcript.schema == 1 && SessionTranscript.currentSchema == 1)
        let data: Data = try transcript.encoded()
        #expect(try SessionTranscript.decode(data) == transcript)

        // The format of Helix's Fixtures/session-transcript.json, written out by hand for one checkpoint.
        let one: SessionTranscript = SessionTranscript(checkpoints: [
            SessionCheckpoint(name: "fresh", core: hex("a"), frame: hex("b"), accessibility: "status: a/b | Dial 1"),
        ])
        let expected: String = "{\n"
            + "  \"checkpoints\" : [\n"
            + "    {\n"
            + "      \"accessibility\" : \"status: a/b | Dial 1\",\n"
            + "      \"core\" : \"\(hex("a"))\",\n"
            + "      \"frame\" : \"\(hex("b"))\",\n"
            + "      \"name\" : \"fresh\"\n"
            + "    }\n"
            + "  ],\n"
            + "  \"schema\" : 1\n"
            + "}\n"
        let encoded: Data = try one.encoded()
        #expect(String(decoding: encoded, as: UTF8.self) == expected)
        #expect(try SessionTranscript.decode(Data(expected.utf8)) == one)
    }

    @Test func differencesAreEmptyWhenTheSessionMatches() {
        let checkpoints: [SessionCheckpoint] = sampleCheckpoints()
        let names: [String] = ["fresh", "undo", "save"]
        let pinned: SessionTranscript = SessionTranscript(checkpoints: checkpoints)
        #expect(SessionTranscript.differences(checkpoints, pinned: pinned, names: names).isEmpty)
    }

    @Test func differencesNameEachFailingField() {
        let names: [String] = ["fresh", "undo", "save"]
        let pinned: SessionTranscript = SessionTranscript(checkpoints: sampleCheckpoints())
        var session: [SessionCheckpoint] = sampleCheckpoints()
        session[0].name = "fresh-2"
        session[1].core = hex("e")
        session[1].frame = hex("f")
        session[2].accessibility = "status: other"
        let expected: [String] = [
            "checkpoint 1: pinned fresh, session fresh-2",
            "undo: core digest \(hex("e")), pinned \(hex("b"))",
            "undo: frame digest \(hex("f")), pinned \(hex("d"))",
            "save: accessibility \"status: other\", pinned \"status: save | Dial 1: step 2 of 4\"",
        ]
        #expect(SessionTranscript.differences(session, pinned: pinned, names: names) == expected)
    }

    @Test func differencesNameSchemaCountAndMissingCheckpoints() {
        let names: [String] = ["fresh", "undo", "save"]
        let session: [SessionCheckpoint] = sampleCheckpoints()
        let short: SessionTranscript = SessionTranscript(checkpoints: [session[0]], schema: 2)
        let expected: [String] = [
            "the pinned transcript has schema 2, not 1",
            "the pinned transcript holds 1 checkpoints, not 3 (generate it with VC_WRITE_GOLDENS=1)",
            "undo: missing from the pinned transcript",
            "save: missing from the pinned transcript",
        ]
        #expect(SessionTranscript.differences(session, pinned: short, names: names) == expected)

        let empty: SessionTranscript = SessionTranscript(checkpoints: [])
        let countOnly: [String] = SessionTranscript.differences([], pinned: empty, names: names)
        #expect(countOnly == ["the pinned transcript holds 0 checkpoints, not 3 (generate it with VC_WRITE_GOLDENS=1)"])
    }

    // MARK: - FootprintCycles

    @Test func describeWritesMegabytesWithTwoDecimals() {
        #expect(FootprintCycles.describe([]) == "")
        let readings: [Int] = [1_048_576, 2_621_440, 0]
        #expect(FootprintCycles.describe(readings) == "cycle 1: 1.00 MB, cycle 2: 2.50 MB, cycle 3: 0.00 MB")
    }

    @Test func driftsNameOnlyCyclesBeyondTheBound() {
        let bound: Int = 1_048_576
        let readings: [Int] = [10_485_760, 10_485_770, 12_582_912, 9_437_184, 8_388_608]
        let text: String = "cycle 1: 10.00 MB, cycle 2: 10.00 MB, cycle 3: 12.00 MB, cycle 4: 9.00 MB, "
            + "cycle 5: 8.00 MB"
        #expect(FootprintCycles.describe(readings) == text)
        let expected: [String] = [
            "cycle 3 is 2097152 bytes from cycle 1 (bound 1048576): " + text,
            "cycle 5 is -2097152 bytes from cycle 1 (bound 1048576): " + text,
        ]
        // Cycle 4 is exactly the bound away (-1048576): within it.
        #expect(FootprintCycles.drifts(readings, bound: bound) == expected)
        #expect(FootprintCycles.drifts([], bound: bound).isEmpty)
        #expect(FootprintCycles.drifts([5], bound: 0).isEmpty)
    }
}
