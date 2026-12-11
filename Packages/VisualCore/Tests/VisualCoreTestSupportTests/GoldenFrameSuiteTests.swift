// GoldenFrameSuiteTests — feature R03-G05-09 T-R03G0509-003 (agent G) (research D9, lift M1): the shared golden-frame
// scaffolding (`GoldenFrameSuite`) on in-memory values with the texts Harmonic Archipelago, Prism Symphony, Ripple
// Clockwork and Harmonic Helix record today (written out by hand, byte for byte), then on the four games' committed
// manifests opened through their test folders as flat bundles (located from `#filePath`), where the suite's pins equal
// `RegressionFixtures.manifestPins`, the body of the games' `pins()`. Synthetic 64-hex digests only. No clock, no
// random source.
// R03-G08-09 T-R03G0809-006 (agent H) (research D11, lift Q2): `programs(count:name:)` and the several-vertex
// `shaderSources(vertices:fragments:expand:)`: source and issue order, issue texts, and the one-vertex form equal to
// the new form with one stage on the same inputs. Existing tests unchanged.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// A synthetic digest: 64 copies of `character`.
private func digest(_ character: Character) -> String {
    String(repeating: character, count: 64)
}

/// The repository's Packages folder: this file is Packages/VisualCore/Tests/VisualCoreTestSupportTests/<file>.
private func suitePackagesFolder(_ file: String = #filePath) -> URL {
    var url: URL = URL(fileURLWithPath: file)
    for _ in 0..<4 { url = url.deletingLastPathComponent() }
    return url
}

/// The ExperienceTests folder of the round-three game `game`, opened as a flat bundle in the tests.
private func suiteExperienceTests(_ game: String) -> URL {
    suitePackagesFolder().appendingPathComponent("ExperiencesRound03", isDirectory: true)
        .appendingPathComponent(game, isDirectory: true)
        .appendingPathComponent("ExperienceTests", isDirectory: true)
}

/// The four games whose copies the suite replaces.
private let suiteGames: [String] = ["HarmonicArchipelago", "PrismSymphony", "RippleClockwork", "HarmonicHelix"]

/// A frame of a game's own type, as Harmonic Helix's `HelixGoldenFrame` (spin in place of tick).
private struct OwnFrame {
    let key: String
    let level: String
    let tier: Int
    let spin: Int
    let size: Int
}

/// A shader that does not expand, with the description the games' interpolation prints.
private struct ExpandFailure: Error, CustomStringConvertible {
    let include: String
    var description: String { "no include \(include)" }
}

/// The (key, tier) pairs as "<key> <tier>" lines, so they compare with `==`.
private func lines(_ pairs: [(key: String, tier: Int)]) -> [String] {
    var result: [String] = []
    for pair in pairs { result.append("\(pair.key) \(pair.tier)") }
    return result
}

/// A vertex stage named `name` whose text is `text`.
private func stage(_ name: String, _ text: String) -> (name: String, text: () throws -> String) {
    (name: name, text: { () throws -> String in text })
}

/// A vertex stage named `name` that does not expand: it throws `ExpandFailure(include: include)`.
private func stage(_ name: String, failing include: String) -> (name: String, text: () throws -> String) {
    (name: name, text: { () throws -> String in throw ExpandFailure(include: include) })
}

/// The (name, program) list as "<name> <program>" lines, so it compares with `==`.
private func sourceLines(_ programs: [(name: String, partClass: Int)]) -> [String] {
    var result: [String] = []
    for program in programs { result.append("\(program.name) \(program.partClass)") }
    return result
}

/// The (name, text) sources as "<name>: <text>" lines, so they compare with `==` byte for byte.
private func textLines(_ sources: [(name: String, text: String)]) -> [String] {
    var result: [String] = []
    for source in sources { result.append("\(source.name): \(source.text)") }
    return result
}

@Suite struct GoldenFrameSuiteTests {
    // MARK: - The golden set

    @Test func keyTiersFollowTheFrameOrder() {
        let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: ["ha-001", "ha-041"], tiers: 4, heroLevel: "ha-041",
                                                          tick: 0, size: 256)
        let wantedLines: [String] = ["ha-001-t0 0", "ha-001-t1 1", "ha-001-t2 2", "ha-001-t3 3", "ha-041-t0 0",
                                     "ha-041-t1 1", "ha-041-t2 2", "ha-041-t3 3", "hero 0"]
        #expect(lines(GoldenFrameSuite.keyTiers(frames)) == wantedLines)
        var keys: Set<String> = []
        for frame in frames { keys.insert(frame.key) }
        #expect(GoldenFrameSuite.wanted(frames) == keys)
        #expect(GoldenFrameSuite.wanted(frames).count == 9)
        #expect(GoldenFrameSuite.keyTiers([GoldenFrame]()).isEmpty)
        #expect(GoldenFrameSuite.wanted([GoldenFrame]()).isEmpty)
    }

    @Test func ownFrameTypesReadThroughClosures() {
        // Helix's `keyed(_:)`: the frame type is the game's own; key and tier are read by closure.
        var frames: [OwnFrame] = []
        for tier in 0..<4 {
            frames.append(OwnFrame(key: "hh-001-t\(tier)", level: "hh-001", tier: tier, spin: 0, size: 256))
        }
        frames.append(OwnFrame(key: "hero", level: "hh-041", tier: 0, spin: 0, size: 256))
        let pairs: [(key: String, tier: Int)] = GoldenFrameSuite.keyTiers(
            frames, key: { (frame: OwnFrame) -> String in frame.key }, tier: { (frame: OwnFrame) -> Int in frame.tier })
        #expect(lines(pairs) == ["hh-001-t0 0", "hh-001-t1 1", "hh-001-t2 2", "hh-001-t3 3", "hero 0"])
        let keys: Set<String> = GoldenFrameSuite.wanted(frames, key: { (frame: OwnFrame) -> String in frame.key })
        #expect(keys == ["hh-001-t0", "hh-001-t1", "hh-001-t2", "hh-001-t3", "hero"])
    }

    // MARK: - The frame test's pins

    @Test func pinsOrIssueSkipsTheLoadWhenWriting() {
        var loads: Int = 0
        let result: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(
            writing: true, loaded: { () -> Result<[String: String], GoldenManifestError> in
                loads += 1
                return .failure(.unreadable("no frames object"))
            })
        #expect(result.pins?.isEmpty == true)
        #expect(result.issue == nil)
        #expect(loads == 0, "the manifest is not read under the write switch")
    }

    @Test func pinsOrIssueNamesAnUnusableManifest() {
        let reasons: [String] = ["no frames object", "not a JSON object", "schema Optional(2) is not 1",
                                 "Fixtures/golden-frames.json is not in the test bundle"]
        for reason in reasons {
            let result: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(
                loaded: { () -> Result<[String: String], GoldenManifestError> in .failure(.unreadable(reason)) })
            #expect(result.pins == nil)
            #expect(result.issue == "golden manifest: " + reason)
        }
        let pins: [String: String] = ["hero": digest("a")]
        let usable: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(
            writing: false, loaded: { () -> Result<[String: String], GoldenManifestError> in .success(pins) })
        #expect(usable.pins == pins)
        #expect(usable.issue == nil)
    }

    // MARK: - The alteration test's pins

    @Test func committedPinsFollowTheGames() {
        let pins: [String: String] = ["hero": digest("b")]
        var recorded: [String] = []
        var loads: Int = 0
        // Writing: no load, no record (all four games).
        let writing: [String: String] = GoldenFrameSuite.committedPins(
            writing: true, record: { recorded.append($0) },
            loaded: { () -> Result<[String: String], GoldenManifestError> in
                loads += 1
                return .success(pins)
            })
        #expect(writing == [:] && loads == 0 && recorded.isEmpty)
        // Archipelago and Prism: an unusable manifest gives no pins and no issue.
        let silent: [String: String] = GoldenFrameSuite.committedPins(
            writing: false, loaded: { () -> Result<[String: String], GoldenManifestError> in
                .failure(.unreadable("no frames object"))
            })
        #expect(silent == [:])
        // Ripple: the same manifest is recorded through its `pins()` wording.
        let named: [String: String] = GoldenFrameSuite.committedPins(
            writing: false, record: { recorded.append($0) },
            loaded: { () -> Result<[String: String], GoldenManifestError> in
                .failure(.unreadable("no frames object"))
            })
        #expect(named == [:])
        #expect(recorded == ["golden manifest: no frames object"])
        let usable: [String: String] = GoldenFrameSuite.committedPins(
            writing: false, record: { recorded.append($0) },
            loaded: { () -> Result<[String: String], GoldenManifestError> in .success(pins) })
        #expect(usable == pins)
        #expect(recorded.count == 1)
    }

    // MARK: - The shader sources

    @Test func shaderSourcesKeepOrderAndNameEachFailure() {
        let fragments: [(name: String, partClass: Int)] = [("fragment-island", 0), ("fragment-membrane", 1),
                                                           ("fragment-stone", 2), ("fragment-storm", 3)]
        // Archipelago and Prism: an expanding vertex stage; one fragment fails.
        let built: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertex: { () throws -> String in "void main() {}" }, fragments: fragments,
            expand: { (partClass: Int) throws -> String in
                if partClass == 2 { throw ExpandFailure(include: "vc/fit.glsl") }
                return "fragment \(partClass)"
            })
        var names: [String] = []
        for source in built.sources { names.append(source.name) }
        #expect(names == ["vertex", "fragment-island", "fragment-membrane", "fragment-storm"])
        #expect(built.sources.first?.text == "void main() {}")
        #expect(built.sources.last?.text == "fragment 3")
        #expect(built.issues == ["fragment-stone: the fragment does not expand: no include vc/fit.glsl"])

        // A vertex stage that does not expand is left out and named first.
        let failing: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertex: { () throws -> String in throw ExpandFailure(include: "vc/wave.glsl") }, fragments: fragments,
            expand: { (partClass: Int) throws -> String in
                if partClass == 0 { throw ExpandFailure(include: "vc/color.glsl") }
                return "fragment \(partClass)"
            })
        #expect(failing.sources.count == 3)
        #expect(failing.issues == ["vertex: the vertex stage does not expand: no include vc/wave.glsl",
                                   "fragment-island: the fragment does not expand: no include vc/color.glsl"])

        // Ripple and Helix: the plain vertex text, never failing; a custom vertex pin name is kept.
        let plain: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: "vertex", vertex: { "plain vertex" }, fragments: [(name: "fragment-matte", partClass: 0)],
            expand: { (_: Int) -> String in "matte" })
        #expect(plain.issues.isEmpty)
        #expect(plain.sources.count == 2 && plain.sources[0].text == "plain vertex")
        #expect(GoldenFrameSuite.vertexIssue(name: "vertex-x", error: ExpandFailure(include: "a"))
                == "vertex-x: the vertex stage does not expand: no include a")
    }

    // MARK: - R03-G08-09: several vertex stages (lift Q2)

    @Test func programsListEachClassInOrder() {
        let programs: [(name: String, partClass: Int)] = GoldenFrameSuite.programs(
            count: 3, name: { (program: Int) -> String in "p\(program)" })
        #expect(sourceLines(programs) == ["p0 0", "p1 1", "p2 2"])
        #expect(GoldenFrameSuite.programs(count: 0, name: { (program: Int) -> String in "p\(program)" }).isEmpty)
    }

    @Test func severalVertexStagesComeFirstInOrder() {
        let vertices: [(name: String, text: () throws -> String)] = [stage("vertex", "part vertex"),
                                                                     stage("backdrop-vertex", "backdrop vertex")]
        let programs: [(name: String, partClass: Int)] = GoldenFrameSuite.programs(
            count: 3, name: { (program: Int) -> String in "p\(program)" })
        let built: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertices: vertices, fragments: programs,
            expand: { (program: Int) throws -> String in "fragment \(program)" })
        #expect(textLines(built.sources) == ["vertex: part vertex", "backdrop-vertex: backdrop vertex",
                                             "p0: fragment 0", "p1: fragment 1", "p2: fragment 2"])
        #expect(built.issues.isEmpty)
    }

    @Test func failingStagesAreNamedInSourceOrder() {
        let vertices: [(name: String, text: () throws -> String)] = [stage("vertex", "part vertex"),
                                                                     stage("backdrop-vertex", failing: "vc/sky.glsl")]
        let programs: [(name: String, partClass: Int)] = [("p0", 0), ("p1", 1), ("p2", 2)]
        let built: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertices: vertices, fragments: programs,
            expand: { (program: Int) throws -> String in
                if program == 1 { throw ExpandFailure(include: "vc/lit.glsl") }
                return "fragment \(program)"
            })
        #expect(textLines(built.sources) == ["vertex: part vertex", "p0: fragment 0", "p2: fragment 2"])
        #expect(built.issues == [
            GoldenFrameSuite.vertexIssue(name: "backdrop-vertex", error: ExpandFailure(include: "vc/sky.glsl")),
            GoldenFrameSuite.fragmentIssue(name: "p1", error: ExpandFailure(include: "vc/lit.glsl")),
        ])
        #expect(built.issues == ["backdrop-vertex: the vertex stage does not expand: no include vc/sky.glsl",
                                 "p1: the fragment does not expand: no include vc/lit.glsl"])
    }

    @Test func severalStagesEqualTheTwoEarlierCalls() {
        // The adopters' earlier `shaderSources()`: the part stage with no fragments, then the backdrop stage with
        // every fragment, concatenated.
        let programs: [(name: String, partClass: Int)] = [("p0", 0), ("p1", 1), ("p2", 2)]
        let noFragments: [(name: String, partClass: Int)] = []
        let expand: (Int) throws -> String = { (program: Int) throws -> String in
            if program == 2 { throw ExpandFailure(include: "vc/glow.glsl") }
            return "fragment \(program)"
        }
        let parts: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: "vertex", vertex: { () throws -> String in throw ExpandFailure(include: "vc/part.glsl") },
            fragments: noFragments, expand: expand)
        let backdrop: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: "backdrop-vertex", vertex: { () throws -> String in "backdrop vertex" },
            fragments: programs, expand: expand)
        let vertices: [(name: String, text: () throws -> String)] = [stage("vertex", failing: "vc/part.glsl"),
                                                                     stage("backdrop-vertex", "backdrop vertex")]
        let joined: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertices: vertices, fragments: programs, expand: expand)
        #expect(textLines(joined.sources) == textLines(parts.sources + backdrop.sources))
        #expect(joined.issues == parts.issues + backdrop.issues)
    }

    @Test func oneVertexFormEqualsTheNewForm() {
        let programs: [(name: String, partClass: Int)] = [("fragment-a", 0), ("fragment-b", 1), ("fragment-c", 2)]
        let expand: (Int) throws -> String = { (program: Int) throws -> String in
            if program == 1 { throw ExpandFailure(include: "vc/b.glsl") }
            return "fragment \(program)"
        }
        let texts: [String?] = ["vertex text", nil]
        for text in texts {
            let vertex: () throws -> String = { () throws -> String in
                guard let text else { throw ExpandFailure(include: "vc/v.glsl") }
                return text
            }
            let old: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
                vertexName: "vertex-x", vertex: vertex, fragments: programs, expand: expand)
            let new: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
                vertices: [(name: "vertex-x", text: vertex)], fragments: programs, expand: expand)
            #expect(textLines(old.sources) == textLines(new.sources))
            #expect(old.issues == new.issues)
            #expect(old.issues.count == (text == nil ? 2 : 1))
            let defaulted: (sources: [(name: String, text: String)], issues: [String]) =
                GoldenFrameSuite.shaderSources(vertex: vertex, fragments: programs, expand: expand)
            let named: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
                vertices: [(name: "vertex", text: vertex)], fragments: programs, expand: expand)
            #expect(textLines(defaulted.sources) == textLines(named.sources))
            #expect(defaulted.issues == named.issues)
        }
    }

    // MARK: - The games' committed manifests

    @Test(arguments: suiteGames) func bundlePinsEqualTheGamesPins(game: String) throws {
        // The games' test folder opened as a flat bundle: `Fixtures/golden-frames.json` resolves as in `Bundle.module`.
        let bundle: Bundle = try #require(Bundle(url: suiteExperienceTests(game)), "\(game): no bundle")
        let result: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: bundle)
        #expect(result.issue == nil, "\(game): \(result.issue ?? "")")
        let pins: [String: String] = try #require(result.pins, "\(game): no pins")
        switch RegressionFixtures.manifestPins(bundle: bundle) {
        case .failure(let error):
            Issue.record("\(game): \(RegressionFixtures.manifestIssue(error))")
        case .success(let shared):
            #expect(pins == shared, "\(game): the suite's pins are the games' pins")
        }
        #expect(pins.count == 21, "\(game): \(pins.count) pinned frames")
        #expect(pins["hero"].map(GoldenManifest.isDigest) == true, "\(game): the hero frame is pinned")
        #expect(GoldenFrameSuite.committedPins(bundle: bundle, writing: false) == pins)
        #expect(GoldenFrameSuite.committedPins(bundle: bundle, writing: true).isEmpty)
        #expect(GoldenFrameSuite.pinsOrIssue(bundle: bundle, writing: true).pins?.isEmpty == true)

        // A missing manifest is named as the games' `pins()` names it.
        let missing: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(
            bundle: bundle, name: "no-such-manifest")
        #expect(missing.pins == nil)
        #expect(missing.issue == "golden manifest: Fixtures/no-such-manifest.json is not in the test bundle")
        var recorded: [String] = []
        let none: [String: String] = GoldenFrameSuite.committedPins(bundle: bundle, name: "no-such-manifest",
                                                                    writing: false,
                                                                    record: { recorded.append($0) })
        #expect(none.isEmpty)
        #expect(recorded == ["golden manifest: Fixtures/no-such-manifest.json is not in the test bundle"])
    }
}
