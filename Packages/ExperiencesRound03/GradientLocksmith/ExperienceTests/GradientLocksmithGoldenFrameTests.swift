// GradientLocksmithGoldenFrameTests — feature R03-G06-09 T-R03G0609-012 (agent C) (US2; spec clarification 1;
// research D4, D5; data-model.md "Golden manifest", "Shader source pins"; tasks.md amendment A2;
// contracts/regression.md). The picture of Gradient Locksmith does not drift (iOS simulator only). The scaffolding is
// the shared `GoldenFrameSuite` (key tiers, wanted keys, the committed pins, the shader source list) of
// VisualCoreTestSupport; the bodies are the shared `GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`,
// `alterationProblems` and `ShaderSourcePins.check` around `GoldenFrameRender.run` (VisualCoreRendering); nothing of
// an earlier game's wrappers is copied:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `LockGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `LockGolden.frames` is drawn by `GradientLocksmithLitDrawing` alone
//     (without the glow pass of its effect scene) at its level's stored target offsets (`entry.target`), beat 0
//     (`frame.tick`, `setBeat`), clues off (`setClues(false)`), no highlight, no celebration call (the drawing's
//     default factor 1, amendment A2), its tier's look (`LockLookTable.standard`, whose quality tier the drawing
//     compiles at) and the R03-G06-05 framing (`camera` nil: `GradientLocksmithSceneCompiler.camera`), built by
//     `GradientLocksmithLitStillTests.drawing`, off screen at 256 × 256 through `GoldenFrameRender.run`. The SHA-256
//     of the RGBA bytes equals the manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21
//     frames; every replaced drawing and the last one hold 0 `gpuParts` and the host leaks no GPU object. With
//     `VC_WRITE_GOLDENS=1` the manifest is written to the source fixture next to this file and the test fails on
//     purpose ("regenerated; commit and rerun"); `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the 14 expanded game shader sources (research D5): the part vertex
//     stage (`vertex`), the backdrop vertex stage (`backdrop-vertex`) and the twelve fragment programs `fragment-0` …
//     `fragment-11` by program class (0 wheel, 1 pins, 2 belt, 3 hub, 4 backdrop, 5 … 7 the highlight variants,
//     8 … 11 the clue variants), each exactly the text the drawing compiles (`programSource(classIndex:)`), the
//     shared `vc/…` includes resolved, equals its pin; a pin "RECORD" prints `PROBE shader-digest <name> <sha256>`
//     and records an issue (fail-closed), so the lead fills it in from the iOS 27.2 run (T-R03G0609-014).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited pins fragment (`shader fragment-1:`, counterexample 1) each give exactly the
//     named failure. Before the manifest is generated the pins are well-formed stand-ins; while the shader pins are
//     "RECORD" the pinned-table part is skipped with a PROBE line and an in-memory pin proves it.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

@Suite(.serialized) @MainActor struct GradientLocksmithGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The number of fragment programs pinned: the twelve program classes 0 … 11.
    static let fragmentCount: Int = 12
    /// The pin name of the expanded part vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the expanded backdrop vertex stage.
    static let backdropVertexPinName: String = "backdrop-vertex"
    /// The program class of the edited source of the alteration test (counterexample 1: the pins program).
    static let editedProgram: Int = GradientLocksmithShaders.pinsProgram
    /// The task that records the shader pins and the manifest on the iOS 27.2 run.
    static let recordTask: String = "T-R03G0609-014"
    /// The level id of the extra key of the alteration test (not in the golden set).
    static let extraLevel: String = "gl-099"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded by the
    /// iOS 27.2 run of T-R03G0609-014 from its `PROBE shader-digest` lines (a "RECORD" pin prints the value).
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "backdrop-vertex": "34780b5451d9d51290de2176f21ddfb043909915697b1f978d723afab4dd8800",
        "fragment-0": "7606eb93f99ba2d3e141186cdcb8a35050110b6e0876aba766d5d8e1789d48a7",
        "fragment-1": "71cf8e1dcaf64140c7e6998952f7913a1ec5f07279b3b3553fa1baf0247181fb",
        "fragment-2": "d50cf7b8ca898e91c439607f46e5b7a46d8e9c2b4ba55268d1f1048daecdf056",
        "fragment-3": "3f7ee5135b6b272ff785e80db642e487e4e7264d29119aaabc7e799c6cc317f1",
        "fragment-4": "8070f3aab3ee4dfa55150770b2cb168522b94c185e589eafd9f690b04b232d6a",
        "fragment-5": "7c167ec028b5f90cbc9525b2f31eb939b37ac670c89d3e1d16dc144265b7be48",
        "fragment-6": "a691f3a8b7874ddd29cfad8081860fa7cc68c924031a48ae66211ee11976b993",
        "fragment-7": "515e052aa078c5ce0d88daecf3517be4066b92730259e9a87c1af80ef72bf9e2",
        "fragment-8": "eb88d672e25bd729591422517f76fe683ef1b7d09d80d0c9140e0d612bb43ceb",
        "fragment-9": "97831b5e9ec097f12cad1b3b30245075440db9596fe39cefac71701850d71727",
        "fragment-10": "77cbb4d804742cc7e0d80b6da80f6af17e9932e5f337b530704b0f0eba445b71",
        "fragment-11": "d2ef2a8d4fe50dce50933fd88e40aad0d792749b632aa9eb473b7d581fa80573",
    ]

    // MARK: - Helpers

    /// The pin name of fragment program class `program`: "fragment-<program>".
    static func fragmentPinName(_ program: Int) -> String {
        "fragment-\(program)"
    }

    /// The fragment programs pinned, by pin name and program class, in class order 0 … 11.
    static func fragmentPrograms() -> [(name: String, partClass: Int)] {
        var programs: [(name: String, partClass: Int)] = []
        for program in 0..<fragmentCount {
            programs.append((name: fragmentPinName(program), partClass: program))
        }
        return programs
    }

    /// The expanded fragment of program class `program`, as the drawing's program table expands it: the backdrop
    /// fragment for class 4, else `fragment(program:)`, each under its `fragmentName(program:)`.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedFragment(_ program: Int) throws -> String {
        if program == GradientLocksmithShaders.backdropProgram {
            return try GradientLocksmithShaders.expanded(GradientLocksmithShaders.backdropFragment,
                                                         named: GradientLocksmithShaders.backdropFragmentName)
        }
        return try GradientLocksmithShaders.expanded(GradientLocksmithShaders.fragment(program: program),
                                                     named: GradientLocksmithShaders.fragmentName(program: program))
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

    /// The lit drawing of `frame` without glow: its level at the stored target offsets, its tier's look (the drawing
    /// compiles the snapshot at the look's quality tier), the beat `frame.tick` (0), clues off, no highlight, no
    /// celebration call and the framing camera (nil), built by `GradientLocksmithLitStillTests.drawing`.
    static func drawing(_ frame: GoldenFrame, curriculum: LockCurriculum) throws -> GradientLocksmithLitDrawing {
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(frame.level, in: curriculum)
        let drawing: GradientLocksmithLitDrawing = try GradientLocksmithLitStillTests.drawing(
            entry, offsets: entry.target, tier: frame.tier)
        drawing.setBeat(frame.tick)
        drawing.setClues(false)
        return drawing
    }

    /// The drawing's own checks of one frame: no refused scene, every part coded, the beat and tier asked for, clues
    /// off, no highlight, the default celebration factor, the framing camera.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: GradientLocksmithLitDrawing) -> [String] {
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

    /// The 14 game shader sources by pin name, with the issue of each that does not expand: the part vertex stage,
    /// the backdrop vertex stage, then the twelve fragment programs in class order (`GoldenFrameSuite.shaderSources`,
    /// once per vertex stage).
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String]) {
        let noFragments: [(name: String, partClass: Int)] = []
        let parts: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: vertexPinName,
            vertex: { () throws -> String in
                try GradientLocksmithShaders.expanded(GradientLocksmithShaders.vertex,
                                                      named: GradientLocksmithShaders.vertexName)
            },
            fragments: noFragments, expand: { (program: Int) throws -> String in try Self.expandedFragment(program) })
        let backdrop: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: backdropVertexPinName,
            vertex: { () throws -> String in
                try GradientLocksmithShaders.expanded(GradientLocksmithShaders.backdropVertex,
                                                      named: GradientLocksmithShaders.backdropVertexName)
            },
            fragments: fragmentPrograms(),
            expand: { (program: Int) throws -> String in try Self.expandedFragment(program) })
        return (parts.sources + backdrop.sources, parts.issues + backdrop.issues)
    }

    // MARK: - T-R03G0609-012: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = LockGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(wanted: GoldenFrameSuite.wanted(frames),
                                                             manifest: { Self.loadManifest() })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0609-012: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let frames: [GoldenFrame] = LockGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let loaded: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: Bundle.module,
                                                                                            writing: writing)
        if let issue = loaded.issue { Issue.record(Comment(rawValue: issue)) }
        guard let pinned = loaded.pins else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> GradientLocksmithLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: GradientLocksmithLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: GradientLocksmithLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: GradientLocksmithLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: GradientLocksmithLitDrawing, digest: String) -> String in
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

    // MARK: - T-R03G0609-012: the 14 shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let listed: (sources: [(name: String, text: String)], issues: [String]) = Self.shaderSources()
        for issue in listed.issues {
            Issue.record(Comment(rawValue: issue))
        }
        let sources: [(name: String, text: String)] = listed.sources
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(GradientLocksmithShaders.programOrder.count == Self.fragmentCount,
                "every program class has a pinned fragment")
        for source in sources {
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
        }
        // The pinned texts are the ones the drawing compiles.
        var byName: [String: String] = [:]
        for source in sources { byName[source.name] = source.text }
        for program in 0..<Self.fragmentCount {
            let compiled: LitProgramSource = GradientLocksmithShaders.programSource(classIndex: program)
            let name: String = Self.fragmentPinName(program)
            #expect(byName[name] == compiled.fragment, "shader \(name): not the fragment the drawing compiles")
            let vertexPin: String = program == GradientLocksmithShaders.backdropProgram
                ? Self.backdropVertexPinName : Self.vertexPinName
            let vertexText: String? = byName[vertexPin]
            let expandedCompiled: String? = try? GradientLocksmithShaders.expanded(compiled.vertex,
                                                                                   named: compiled.vertexName)
            #expect(vertexText == expandedCompiled, "shader \(vertexPin): not the vertex stage of class \(program)")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0609-012: the manifest, frame and shader alteration kinds (counterexample 1)

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = LockGolden.frames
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
