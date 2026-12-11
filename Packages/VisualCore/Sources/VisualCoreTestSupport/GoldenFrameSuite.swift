// GoldenFrameSuite.swift — feature R03-G05-09 T-R03G0509-003 (agent G) (research D9, lift M1): the golden-frame
// scaffolding Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix each held in their
// GoldenFrameTests (A 75-158, P 66-119, R 81-129, H 92-114 and 221-232): the golden set as (key, tier) pairs and as
// a key set, the committed pins of the frame test (or the issue naming why the manifest is unusable), the pins the
// alteration test alters, and the list of expanded shader sources with the issue of each source that does not
// expand. Additive: no existing signature or behaviour changes. Test-only (rule R5). No Testing import: a helper
// returns the issue texts and the caller records them, so every text is byte-equal to the games' copies; where the
// games differ, a parameter chooses. No clock, no random source; file access only through the bundle lookup.
// R03-G08-09 T-R03G0809-007 (agent H) (research D11, lift Q2): `shaderSources(vertices:fragments:expand:)`, several
// vertex stages and the fragment programs in one call (the two calls of Color Alchemy Spires 147-165, Gradient
// Locksmith 153-171 and Bessel Fountain 160-178), and `programs(count:name:)` (their `fragmentPrograms()`, S 83-89,
// L 89-95, BF 96-102). The one-vertex form forwards to the new one; its signature, defaults and output are unchanged.
import Foundation
import VisualCoreExperience

/// The shared golden-frame scaffolding of a game's GoldenFrameTests (see the file header).
///
/// Static functions; deterministic for equal inputs and an unchanged bundle. Host and iOS alike (no UIKit, no GPU).
public enum GoldenFrameSuite {
    // MARK: - The golden set

    /// The key and tier of each frame of `frames`, in frame order: the frame shape of `GoldenManifest.checkOrWrite`,
    /// `mismatches` and `alterationProblems` (the games' `keyTiers()`). Cost: O(n). Deterministic.
    public static func keyTiers(_ frames: [GoldenFrame]) -> [(key: String, tier: Int)] {
        keyTiers(frames, key: { (frame: GoldenFrame) -> String in frame.key },
                 tier: { (frame: GoldenFrame) -> Int in frame.tier })
    }

    /// The key and tier of each frame of `frames`, read by `key` and `tier`, in frame order: for a game whose frame
    /// is its own type (Harmonic Helix's `HelixGoldenFrame`, its `keyed(_:)`). Cost: O(n) calls of each closure.
    /// Deterministic when the closures are.
    public static func keyTiers<Frame>(_ frames: [Frame], key: (Frame) -> String,
                                       tier: (Frame) -> Int) -> [(key: String, tier: Int)] {
        var pairs: [(key: String, tier: Int)] = []
        pairs.reserveCapacity(frames.count)
        for frame in frames { pairs.append((key: key(frame), tier: tier(frame))) }
        return pairs
    }

    /// The keys of `frames` (the games' `wantedKeys()`), the `wanted` set of `GoldenManifest.namingProblems` and
    /// `alterationPins`. Cost: O(n). Deterministic.
    public static func wanted(_ frames: [GoldenFrame]) -> Set<String> {
        wanted(frames, key: { (frame: GoldenFrame) -> String in frame.key })
    }

    /// The keys of `frames` read by `key` (for a game's own frame type). Cost: O(n) calls of `key`. Deterministic
    /// when `key` is.
    public static func wanted<Frame>(_ frames: [Frame], key: (Frame) -> String) -> Set<String> {
        var keys: Set<String> = []
        for frame in frames { keys.insert(key(frame)) }
        return keys
    }

    // MARK: - The committed pins

    /// The pins of the frame test from a loaded manifest, as the games' `pins()` and Prism's inline switch give
    /// them: `writing` (`VC_WRITE_GOLDENS=1`) gives `([:], nil)` and `loaded` is not called; a usable manifest gives
    /// `(pins, nil)`; an unusable one gives `(nil, RegressionFixtures.manifestIssue(error))`, "golden manifest:
    /// <reason>", which the caller records before it returns. Cost: one call of `loaded` when not writing.
    /// Deterministic when `loaded` is.
    public static func pinsOrIssue(writing: Bool = false,
                                   loaded: () -> Result<[String: String], GoldenManifestError>)
        -> (pins: [String: String]?, issue: String?) {
        if writing { return ([:], nil) }
        switch loaded() {
        case .failure(let error):
            return (nil, RegressionFixtures.manifestIssue(error))
        case .success(let pins):
            return (pins, nil)
        }
    }

    /// `pinsOrIssue(writing:loaded:)` of `RegressionFixtures.manifestPins(bundle:name:folder:)`: pass the game's
    /// test `Bundle.module` (the four games use the default name "golden-frames" and folder "Fixtures"). A missing
    /// manifest gives "golden manifest: Fixtures/golden-frames.json is not in the test bundle". The frame test passes
    /// its `writing`; Helix's alteration test passes none (it loads even under the write switch). Cost: one bundle
    /// lookup and O(n) in the file size when not writing. Deterministic for an unchanged bundle.
    public static func pinsOrIssue(bundle: Bundle, name: String = RegressionFixtures.goldenManifestName,
                                   folder: String = RegressionFixtures.fixturesFolder,
                                   writing: Bool = false) -> (pins: [String: String]?, issue: String?) {
        pinsOrIssue(writing: writing, loaded: { () -> Result<[String: String], GoldenManifestError> in
            RegressionFixtures.manifestPins(bundle: bundle, name: name, folder: folder)
        })
    }

    /// The committed pins the alteration test hands to `GoldenManifest.alterationPins`: `[:]` when `writing`
    /// (`loaded` is not called), the loaded pins when the manifest is usable, else `[:]`. An unusable manifest is
    /// passed to `record` as "golden manifest: <reason>" when `record` is non-nil (Ripple, whose alteration test reads
    /// through its `pins()`); Archipelago and Prism pass nil and stay silent. Cost: one call of `loaded` when not
    /// writing. Deterministic when `loaded` is.
    public static func committedPins(writing: Bool, record: ((String) -> Void)? = nil,
                                     loaded: () -> Result<[String: String], GoldenManifestError>)
        -> [String: String] {
        if writing { return [:] }
        switch loaded() {
        case .failure(let error):
            record?(RegressionFixtures.manifestIssue(error))
            return [:]
        case .success(let pins):
            return pins
        }
    }

    /// `committedPins(writing:record:loaded:)` of `RegressionFixtures.manifestPins(bundle:name:folder:)` with the
    /// process's write switch by default: pass the game's test `Bundle.module`. Cost: one bundle lookup and O(n) in
    /// the file size when not writing. Deterministic for an unchanged bundle and environment.
    public static func committedPins(bundle: Bundle, name: String = RegressionFixtures.goldenManifestName,
                                     folder: String = RegressionFixtures.fixturesFolder,
                                     writing: Bool = RegressionFixtures.writingGoldens,
                                     record: ((String) -> Void)? = nil) -> [String: String] {
        committedPins(writing: writing, record: record,
                      loaded: { () -> Result<[String: String], GoldenManifestError> in
                          RegressionFixtures.manifestPins(bundle: bundle, name: name, folder: folder)
                      })
    }

    // MARK: - The shader sources

    /// The issue text of a vertex stage that does not expand: "<name>: the vertex stage does not expand: <error>"
    /// (Archipelago, Prism). Cost: O(length).
    public static func vertexIssue(name: String, error: any Error) -> String {
        "\(name): the vertex stage does not expand: \(error)"
    }

    /// The issue text of a fragment that does not expand: "<name>: the fragment does not expand: <error>" (all four
    /// games). Cost: O(length).
    public static func fragmentIssue(name: String, error: any Error) -> String {
        "\(name): the fragment does not expand: \(error)"
    }

    /// The game shader sources by pin name, as the games' `shaderSources()` builds them: first (`vertexName`,
    /// `vertex()`), then (`name`, `expand(partClass)`) for each of `fragments` in order. A source whose closure
    /// throws is left out and its issue (`vertexIssue` or `fragmentIssue`) is returned instead, in source order, for
    /// the caller to record (`Issue.record(Comment(rawValue:))`; the texts equal the games' `Issue.record("…")`).
    /// Archipelago and Prism pass their throwing `expanded(vertex, named:)`; Ripple and Helix pass the plain vertex
    /// text (`{ RippleClockworkShaders.vertex }`), which never throws. The "RECORD" pins are then handled by
    /// `ShaderSourcePins.check` on the returned sources, unchanged. Cost: one `vertex` and one `expand` call per
    /// fragment. Deterministic when the closures are. Since R03-G08-09 it is `shaderSources(vertices:fragments:
    /// expand:)` with the one stage (`vertexName`, `vertex`), passed through `withoutActuallyEscaping`.
    public static func shaderSources<Part>(vertexName: String = "vertex", vertex: () throws -> String,
                                           fragments: [(name: String, partClass: Part)],
                                           expand: (Part) throws -> String)
        -> (sources: [(name: String, text: String)], issues: [String]) {
        withoutActuallyEscaping(vertex) { (escapable: @escaping () throws -> String)
            -> (sources: [(name: String, text: String)], issues: [String]) in
            shaderSources(vertices: [(name: vertexName, text: escapable)], fragments: fragments, expand: expand)
        }
    }

    /// The game shader sources by pin name for several vertex stages: (`name`, `text()`) for each of `vertices` in
    /// order, then (`name`, `expand(partClass)`) for each of `fragments` in order: the part vertex stage, the backdrop
    /// vertex stage and the fragment programs of Color Alchemy Spires, Gradient Locksmith and Bessel Fountain in one
    /// call, where each made two calls of the one-vertex form (the first with no fragments). A source whose closure
    /// throws is left out and its issue (`vertexIssue` or `fragmentIssue`) is returned instead, in source order, so
    /// sources and issues equal the concatenation of the two earlier calls. Cost: one call per vertex stage and one
    /// `expand` call per fragment. Deterministic when the closures are.
    public static func shaderSources<Part>(vertices: [(name: String, text: () throws -> String)],
                                           fragments: [(name: String, partClass: Part)],
                                           expand: (Part) throws -> String)
        -> (sources: [(name: String, text: String)], issues: [String]) {
        var sources: [(name: String, text: String)] = []
        var issues: [String] = []
        for stage in vertices {
            do {
                let text: String = try stage.text()
                sources.append((name: stage.name, text: text))
            } catch {
                issues.append(vertexIssue(name: stage.name, error: error))
            }
        }
        for item in fragments {
            do {
                let text: String = try expand(item.partClass)
                sources.append((name: item.name, text: text))
            } catch {
                issues.append(fragmentIssue(name: item.name, error: error))
            }
        }
        return (sources, issues)
    }

    /// The fragment programs pinned, by pin name and program class, in class order 0 ..< `count`: (`name(program)`,
    /// `program`), the games' `fragmentPrograms()`. Empty for a `count` below 1. Cost: O(count) calls of `name`.
    /// Deterministic when `name` is.
    public static func programs(count: Int, name: (Int) -> String) -> [(name: String, partClass: Int)] {
        var programs: [(name: String, partClass: Int)] = []
        guard count > 0 else { return programs }
        programs.reserveCapacity(count)
        for program in 0..<count { programs.append((name: name(program), partClass: program)) }
        return programs
    }
}
