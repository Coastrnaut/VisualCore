// BesselFountainGoldenFrameTests — feature R03-G07-09 T-R03G0709-009 (agent C) (US2; spec clarification 1;
// research D5; data-model.md "Golden frames", "Golden manifest", "Shader source pins"; tasks.md amendment A2;
// contracts/regression.md). The picture of Bessel Fountain does not drift (iOS simulator only). The scaffolding is
// the shared `GoldenFrameSuite` (key tiers, wanted keys, the committed pins, the shader source list) of
// VisualCoreTestSupport; the bodies are the shared `GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`,
// `alterationProblems` and `ShaderSourcePins.check` around `GoldenFrameRender.run` (VisualCoreRendering); nothing of
// an earlier game's wrappers is copied:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `FountainGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `FountainGolden.frames` is drawn by `BesselFountainLitDrawing` alone
//     (without the glow pass of its effect scene) at its level's stored target setting (`entry.target`), beat 0
//     (`frame.tick`, `setBeat`), clues off (`setClues(false)`), no highlight, no celebration call (the drawing's
//     default factor 1, amendment A2), its tier's look (`FountainLookTable.standard`, whose quality tier the drawing
//     compiles at) and the R03-G07-05 framing (`camera` nil: `BesselFountainSceneCompiler.camera`), built by
//     `BesselFountainLitStillTests.drawing`, off screen at 256 × 256 through `GoldenFrameRender.run`. The SHA-256
//     of the RGBA bytes equals the manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21
//     frames; every replaced drawing and the last one hold 0 `gpuParts` and the host leaks no GPU object. With
//     `VC_WRITE_GOLDENS=1` the manifest is written to the source fixture next to this file and the test fails on
//     purpose ("regenerated; commit and rerun"); `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the 16 expanded game shader sources (data-model.md): the part
//     vertex stage (`vertex`), the backdrop vertex stage (`backdrop-vertex`) and the fourteen fragment programs by
//     their file names (`BesselFountainShaders.fragmentName(program:)` for program classes 0 … 13: 0 rim, 1 emitter,
//     2 pump, 3 crowns, 4 lids, 5 sheet, 6 backdrop, 7 … 9 the highlight variants, 10 … 13 the clue variants), each
//     exactly the text the drawing compiles (`programSource(classIndex:)`), the shared `vc/…` includes resolved,
//     equals its pin; a pin "RECORD" prints `PROBE shader-digest <name> <sha256>` and records an issue (fail-closed),
//     so the lead fills it in from the iOS 27.2 run (T-R03G0709-011).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited crowns fragment (`shader bessel-fountain-crowns.frag:`, counterexample 1) each
//     give exactly the named failure. Before the manifest is generated the pins are well-formed stand-ins; while the
//     shader pins are "RECORD" the pinned-table part is skipped with a PROBE line and an in-memory pin proves it.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import BesselFountainExperience
@testable import BesselFountainScene

@Suite(.serialized) @MainActor struct BesselFountainGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The number of fragment programs pinned: the fourteen program classes 0 … 13.
    static let fragmentCount: Int = 14
    /// The pin name of the expanded part vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the expanded backdrop vertex stage.
    static let backdropVertexPinName: String = "backdrop-vertex"
    /// The program class of the edited source of the alteration test (counterexample 1: the crowns program).
    static let editedProgram: Int = BesselFountainShaders.crownsProgram
    /// The task that records the shader pins and the manifest on the iOS 27.2 run.
    static let recordTask: String = "T-R03G0709-011"
    /// The level id of the extra key of the alteration test (not in the golden set).
    static let extraLevel: String = "bf-099"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded by the
    /// iOS 27.2 run of T-R03G0709-011 from its `PROBE shader-digest` lines (a "RECORD" pin prints the value); the five
    /// highlight programs re-recorded by R03-G08-06 (pp-input-27) after adopting `vc_saturatedIfWhite` (lift M7).
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "backdrop-vertex": "34780b5451d9d51290de2176f21ddfb043909915697b1f978d723afab4dd8800",
        "bessel-fountain-rim.frag": "9611110f7c7dc6042b7f64088a413e6ad9787313c0175f1a2443ff685df10d32",
        "bessel-fountain-emitter.frag": "f5e3b5ad1062cd808e32f94e289b4245b8b7165f1914a0db66338405c750fcb9",
        "bessel-fountain-pump.frag": "2289ae859d8961db2949b80db3e1348c4f7a9ecd05b0a9cc61916335eee46b49",
        "bessel-fountain-crowns.frag": "7cc188cc54ece37c9f4f8ff9714b5995061e60780d1e3ff2362985d8d5075341",
        "bessel-fountain-lids.frag": "6684c45785eee7eed68fc992dc239055566e87681cf474675663630de4309e38",
        "bessel-fountain-sheet.frag": "b15c1f334aef13a35a2b1f6093dab9a6882a17a707e55d81faebbca42f34da3f",
        "bessel-fountain-backdrop.frag": "c0229ed95be8fae89d5388af5c9d01027713c5624accc148c7e8ceacb8431e9a",
        "bessel-fountain-emitter-highlight.frag":
            "a0a06cd392da8fb40d411b81c851cd4765cbea49c932d346f63393742c64abd0",
        "bessel-fountain-crowns-highlight.frag":
            "1d6bb761a3029098e794cce382e797e4429886512f90f42c7e0a9cd5e715991f",
        "bessel-fountain-lids-highlight.frag":
            "d22acf80b619471e143fdd53d8d9b4a72ffd2ba46b039222832ff8b72ab2b5bd",
        "bessel-fountain-crowns-clue.frag":
            "2ed95bf017684afe40ea33855ffcf8606f429aea06017e6dd2ab7ad96abcf680",
        "bessel-fountain-lids-clue.frag": "3a9bf2ed0eaa7245d931338515510699774d622a7d9e32bcad32aa0bb2a07490",
        "bessel-fountain-crowns-highlight-clue.frag":
            "b837d6e2104c6698ee522fe0c9bf55e7236b7cc28819a5977e0ec62f5f33104d",
        "bessel-fountain-lids-highlight-clue.frag":
            "e79617a3fd33fa62935cfb1157bba75555de1eb4946254e1ea12487e41415a4b",
    ]

    // MARK: - Helpers

    /// The pin name of fragment program class `program`: its file name, `fragmentName(program:)`.
    static func fragmentPinName(_ program: Int) -> String {
        BesselFountainShaders.fragmentName(program: program)
    }

    /// The fragment programs pinned, by pin name and program class, in class order 0 … 13.
    static func fragmentPrograms() -> [(name: String, partClass: Int)] {
        var programs: [(name: String, partClass: Int)] = []
        for program in 0..<fragmentCount {
            programs.append((name: fragmentPinName(program), partClass: program))
        }
        return programs
    }

    /// The expanded fragment of program class `program`, as the drawing's program table expands it: the backdrop
    /// fragment for class 6, else `fragment(program:)`, each under its `fragmentName(program:)`.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedFragment(_ program: Int) throws -> String {
        if program == BesselFountainShaders.backdropProgram {
            return try BesselFountainShaders.expanded(BesselFountainShaders.backdropFragment,
                                                      named: BesselFountainShaders.backdropFragmentName)
        }
        return try BesselFountainShaders.expanded(BesselFountainShaders.fragment(program: program),
                                                  named: BesselFountainShaders.fragmentName(program: program))
    }

    /// The manifest's frames as raw JSON values from the test bundle, or a named reason.
    static func loadManifest() -> Result<[String: Any], GoldenManifestError> {
        RegressionFixtures.manifest(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                    folder: RegressionFixtures.fixturesFolder)
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the stored target setting, its tier's look (the drawing
    /// compiles the snapshot at the look's quality tier), the beat `frame.tick` (0), clues off, no highlight, no
    /// celebration call and the framing camera (nil), built by `BesselFountainLitStillTests.drawing`.
    static func drawing(_ frame: GoldenFrame, curriculum: FountainCurriculum) throws -> BesselFountainLitDrawing {
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(frame.level, in: curriculum)
        let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(
            entry, setting: entry.target, tier: frame.tier)
        drawing.setBeat(frame.tick)
        drawing.setClues(false)
        return drawing
    }

    /// The drawing's own checks of one frame: no refused scene, every part coded, the beat and tier asked for, clues
    /// off, no highlight, the default celebration factor, the framing camera.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: BesselFountainLitDrawing) -> [String] {
        var problems: [String] = []
        let label: String = shot(frame).label
        if let reason = drawing.sceneReason { problems.append("\(label): scene \(reason)") }
        if let reason = drawing.codeReason { problems.append("\(label): \(reason)") }
        if drawing.beat != frame.tick { problems.append("\(label): beat \(drawing.beat), not \(frame.tick)") }
        if drawing.look.tier != frame.tier { problems.append("\(label): look tier \(drawing.look.tier)") }
        if drawing.cluesOn { problems.append("\(label): the clues are on") }
        if drawing.highlighted != nil { problems.append("\(label): a part is highlighted") }
        if drawing.celebrationFactor != 1 {
            problems.append("\(label): celebration factor \(drawing.celebrationFactor), not 1")
        }
        if drawing.camera != nil { problems.append("\(label): a camera overrides the framing") }
        return problems
    }

    /// The 16 game shader sources by pin name, with the issue of each that does not expand: the part vertex stage,
    /// the backdrop vertex stage, then the fourteen fragment programs in class order (`GoldenFrameSuite.shaderSources`,
    /// once per vertex stage).
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String]) {
        let noFragments: [(name: String, partClass: Int)] = []
        let parts: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: vertexPinName,
            vertex: { () throws -> String in
                try BesselFountainShaders.expanded(BesselFountainShaders.vertex,
                                                   named: BesselFountainShaders.vertexName)
            },
            fragments: noFragments, expand: { (program: Int) throws -> String in try Self.expandedFragment(program) })
        let backdrop: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: backdropVertexPinName,
            vertex: { () throws -> String in
                try BesselFountainShaders.expanded(BesselFountainShaders.backdropVertex,
                                                   named: BesselFountainShaders.backdropVertexName)
            },
            fragments: fragmentPrograms(),
            expand: { (program: Int) throws -> String in try Self.expandedFragment(program) })
        return (parts.sources + backdrop.sources, parts.issues + backdrop.issues)
    }

    // MARK: - T-R03G0709-009: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = FountainGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(wanted: GoldenFrameSuite.wanted(frames),
                                                             manifest: { Self.loadManifest() })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0709-009: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let frames: [GoldenFrame] = FountainGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let loaded: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: Bundle.module,
                                                                                            writing: writing)
        if let issue = loaded.issue { Issue.record(Comment(rawValue: issue)) }
        guard let pinned = loaded.pins else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> BesselFountainLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: BesselFountainLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: BesselFountainLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: BesselFountainLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: BesselFountainLitDrawing, digest: String) -> String in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) beat=\(drawing.beat) "
                    + "sha256=\(digest)"
            })
        for problem in result.problems {
            Issue.record(Comment(rawValue: problem))
        }
        let fixture: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.goldenManifestName)
        let issues: [String] = try GoldenManifest.checkOrWrite(digests: result.digests,
                                                               frames: GoldenFrameSuite.keyTiers(frames),
                                                               pins: pinned, fixture: fixture, writing: writing)
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0709-009: the 16 shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let listed: (sources: [(name: String, text: String)], issues: [String]) = Self.shaderSources()
        for issue in listed.issues {
            Issue.record(Comment(rawValue: issue))
        }
        let sources: [(name: String, text: String)] = listed.sources
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(BesselFountainShaders.programOrder.count == Self.fragmentCount,
                "every program class has a pinned fragment")
        var names: Set<String> = []
        for source in sources {
            names.insert(source.name)
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
            #expect(Self.pinnedShaderDigests[source.name] != nil, "shader \(source.name): no pin entry")
        }
        #expect(names.count == sources.count, "the shader pin names are not unique")
        // The pinned texts are the ones the drawing compiles.
        var byName: [String: String] = [:]
        for source in sources { byName[source.name] = source.text }
        for program in 0..<Self.fragmentCount {
            let compiled: LitProgramSource = BesselFountainShaders.programSource(classIndex: program)
            let name: String = Self.fragmentPinName(program)
            #expect(byName[name] == compiled.fragment, "shader \(name): not the fragment the drawing compiles")
            let vertexPin: String = program == BesselFountainShaders.backdropProgram
                ? Self.backdropVertexPinName : Self.vertexPinName
            let vertexText: String? = byName[vertexPin]
            let expandedCompiled: String? = try? BesselFountainShaders.expanded(compiled.vertex,
                                                                                named: compiled.vertexName)
            #expect(vertexText == expandedCompiled, "shader \(vertexPin): not the vertex stage of class \(program)")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0709-009: the manifest, frame and shader alteration kinds (counterexample 1)

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = FountainGolden.frames
        let committed: [String: String] = GoldenFrameSuite.committedPins(bundle: Bundle.module)
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed,
                                                                   wanted: GoldenFrameSuite.wanted(frames))
        let edited: String = try Self.expandedFragment(Self.editedProgram)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: GoldenFrameSuite.keyTiers(frames), pins: pins,
            extraKey: GoldenFrameSet.key(level: Self.extraLevel, tier: 0), heroKey: GoldenFrameSet.heroKey,
            shader: (name: Self.fragmentPinName(Self.editedProgram), text: edited),
            shaderPins: Self.pinnedShaderDigests, recordTask: Self.recordTask)
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }
    }
}
#endif
