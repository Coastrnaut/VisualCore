// PolarWaveglassGoldenFrameTests — feature R03-G09-09 T-R03G0909-023 (agent D) (US2; FR-R03G0909-004 … 006;
// SC-R03G0909-003; research D2, D11 (lift R2); data-model.md "Golden frames", "Golden manifest", "Shader source
// pins"; contracts/regression.md). The picture of Polar Waveglass does not drift (iOS simulator only). The scaffolding
// is the shared `GoldenFrameSuite` (key tiers, wanted keys, the committed pins, the shader source list of several
// vertex stages, the program list and, since R03-G09-09, the R2 drawing checks `drawingProblems(label:frame:state:)`)
// of VisualCoreTestSupport; the bodies are the shared `GoldenManifest.namingProblems`, `checkOrWrite`,
// `alterationPins`, `alterationProblems` and `ShaderSourcePins.check` around `GoldenFrameRender.run`
// (VisualCoreRendering); nothing of an earlier game's wrappers is copied:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `PolarGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `PolarGolden.frames` is drawn by `PolarWaveglassLitDrawing` alone
//     (without the glow pass of its effect scene) at its level's stored target setting (`entry.target`), palette and
//     variety, beat 0 (`frame.tick`, `setBeat`), clues off (`setClues(false)`), no highlight, no celebration call (the
//     drawing's default factor 1), its tier's look (`WaveglassLookTable.standard`, whose quality tier the drawing
//     compiles at) and the R03-G09-05 framing (`camera` nil: `PolarWaveglassSceneCompiler.camera`), built by
//     `PolarWaveglassLitStillTests.drawing`, off screen at 256 × 256 through `GoldenFrameRender.run`. The drawing's
//     R2 problem list (`GoldenFrameSuite.drawingProblems`) is empty. The SHA-256 of the RGBA bytes equals the
//     manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21 frames; every replaced
//     drawing and the last one hold 0 `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the
//     manifest is written to the source fixture next to this file and the test fails on purpose ("regenerated;
//     commit and rerun"); only when `VC_WRITE_STILLS` names a folder is golden-<key>.png written there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the 19 expanded game shader sources (data-model.md): the part
//     vertex stage (`vertex`), the backdrop vertex stage (`backdrop-vertex`) and the seventeen fragment programs by
//     their file names (`PolarWaveglassShaders.fragmentName(program:)` for program classes 0 … 16: 0 frame, 1 shards,
//     2 disk, 3 lenses, 4 gates, 5 rim, 6 backdrop, 7 … 10 the highlight variants, 11 … 16 the clue variants), listed
//     by one call of `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` over
//     `GoldenFrameSuite.programs(count:name:)`, each exactly the text the drawing compiles
//     (`programSource(classIndex:)`), the shared `vc/…` includes resolved, equals its pin; a pin "RECORD" prints
//     `PROBE shader-digest <name> <sha256>` and records an issue (fail-closed), so the lead fills it in from the
//     iOS 27.2 run (T-R03G0909-025).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited rim fragment (`shader polar-waveglass-rim.frag:`, counterexample 1) each give
//     exactly the named failure. Before the manifest is generated the pins are well-formed stand-ins; while the
//     shader pins are "RECORD" the pinned-table part is skipped with a PROBE line and an in-memory pin proves it.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

@Suite(.serialized) @MainActor struct PolarWaveglassGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The number of fragment programs pinned: the seventeen program classes 0 … 16.
    static let fragmentCount: Int = 17
    /// The pin name of the expanded part vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the expanded backdrop vertex stage.
    static let backdropVertexPinName: String = "backdrop-vertex"
    /// The program class of the edited source of the alteration test (counterexample 1: the rim program).
    static let editedProgram: Int = PolarWaveglassShaders.rimProgram
    /// The pin name of the edited source of the alteration test.
    static let editedPinName: String = "polar-waveglass-rim.frag"
    /// The task that records the shader pins and the manifest on the iOS 27.2 run.
    static let recordTask: String = "T-R03G0909-025"
    /// The level id of the extra key of the alteration test (not in the golden set).
    static let extraLevel: String = "pw-099"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded by the
    /// iOS 27.2 run of T-R03G0909-025 from its `PROBE shader-digest` lines (a "RECORD" pin prints the value).
    static let pins: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "backdrop-vertex": "34780b5451d9d51290de2176f21ddfb043909915697b1f978d723afab4dd8800",
        "polar-waveglass-frame.frag": "1fbc48d1c13de985a389b637804f61584298c0f0df52e73a3794a9ca05b0db9e",
        "polar-waveglass-shards.frag": "bea50064e3b6a916f0fb18626c9aedd927d7af2d2022f6a6a6305e74fad07f42",
        "polar-waveglass-disk.frag": "c312df35c1c49a208d712e8ca436ac5652817b71272497ed2b568a86401540d8",
        "polar-waveglass-lenses.frag": "42ee54b1750ccc807e1c7fdfd0a86f2ada851179491278a73d48f6208ff17318",
        "polar-waveglass-gates.frag": "0700dfba3d0bb0fd59254eedf260aefd83ee3a207f8925cb6fb5b198d9eca168",
        "polar-waveglass-rim.frag": "734a138b85983b13776af6f2096bc301d665cd104e726af76f2034e0fb35f3ea",
        "polar-waveglass-backdrop.frag": "620931aaa39f4df9a6fbf4268cd7c17585be6518e4cb601d8e7801ed4dff19b7",
        "polar-waveglass-lenses-highlight.frag": "5dcf872ee56e20bde38e6d189dd65086ee1e9178ac7cf3e634277b385f1838e8",
        "polar-waveglass-gates-highlight.frag": "20de14e8d4ec6011dfad9b5d0a58c72071dd80911047f14702b8a17cb2f44392",
        "polar-waveglass-shards-highlight.frag": "5e4b3319d3ed888b14fd71c092d17d75fe464d5c935891e5f307e049409da495",
        "polar-waveglass-rim-highlight.frag": "84a5b8aa00bbc5ef82234d9268ccf60d76f6acbaab39b437298cd70272cb34b6",
        "polar-waveglass-shards-clue.frag": "6532b842fbd54519118c42ac0ce3e7def5adb3a43352d6e23c4bf72218bf22da",
        "polar-waveglass-gates-clue.frag": "90b2cbe283b7293cfd4f2fa7706d09f7efac75a27de5c88b36704b85adda2657",
        "polar-waveglass-rim-clue.frag": "d6d033cb41c62af4eaa24e02a3105f2c43d280d514bd9c2602dd7ba4fd3d3928",
        "polar-waveglass-shards-clue-highlight.frag": "5296204e805036ea48ad41ff22234bb89695a8595807ed7b68dab4cad2acfd39",
        "polar-waveglass-gates-clue-highlight.frag": "5130339311bb529c60c7703155705a57c60744e1961f1317c9be6b582e902cd6",
        "polar-waveglass-rim-clue-highlight.frag": "f3919ec8fcb81d7d6165e1003954b4d44d9e17906ec544422b332f0f48f54d12",
    ]

    // MARK: - Helpers

    /// The pin name of fragment program class `program`: its file name, `fragmentName(program:)`.
    static func fragmentPinName(_ program: Int) -> String {
        PolarWaveglassShaders.fragmentName(program: program)
    }

    /// The expanded fragment of program class `program`, as the drawing's program table expands it: the backdrop
    /// fragment for class 6, else `fragment(program:)`, each under its `fragmentName(program:)`.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedFragment(_ program: Int) throws -> String {
        if program == PolarWaveglassShaders.backdropProgram {
            return try PolarWaveglassShaders.expanded(PolarWaveglassShaders.backdropFragment,
                                                      named: PolarWaveglassShaders.backdropFragmentName)
        }
        return try PolarWaveglassShaders.expanded(PolarWaveglassShaders.fragment(program: program),
                                                  named: PolarWaveglassShaders.fragmentName(program: program))
    }

    /// The expanded part vertex stage. - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedVertex() throws -> String {
        try PolarWaveglassShaders.expanded(PolarWaveglassShaders.vertex, named: PolarWaveglassShaders.vertexName)
    }

    /// The expanded backdrop vertex stage. - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedBackdropVertex() throws -> String {
        try PolarWaveglassShaders.expanded(PolarWaveglassShaders.backdropVertex,
                                           named: PolarWaveglassShaders.backdropVertexName)
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the stored target setting, its palette and variety, its
    /// tier's look (the drawing compiles the snapshot at the look's quality tier), the beat `frame.tick` (0), clues
    /// off, no highlight, no celebration call and the framing camera (nil), built by
    /// `PolarWaveglassLitStillTests.drawing`.
    static func drawing(_ frame: GoldenFrame, curriculum: PolarCurriculum) throws -> PolarWaveglassLitDrawing {
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(frame.level, in: curriculum)
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry, setting: entry.target,
                                                                                        tier: frame.tier)
        drawing.setBeat(frame.tick)
        drawing.setClues(false)
        return drawing
    }

    /// The drawing's own checks of one frame through the shared R2 `GoldenFrameSuite.drawingProblems`: no refused
    /// scene, every part coded, the beat and tier asked for, clues off, no highlight, the default celebration factor,
    /// the framing camera.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: PolarWaveglassLitDrawing) -> [String] {
        let state: GoldenDrawingState = GoldenDrawingState(sceneReason: drawing.sceneReason,
                                                           codeReason: drawing.codeReason, beat: drawing.beat,
                                                           tier: drawing.look.tier, cluesOn: drawing.cluesOn,
                                                           highlighted: drawing.highlighted != nil,
                                                           celebrationFactor: drawing.celebrationFactor,
                                                           hasCamera: drawing.camera != nil)
        return GoldenFrameSuite.drawingProblems(label: shot(frame).label, frame: frame, state: state)
    }

    /// The 19 game shader sources by pin name, with the issue of each that does not expand: the part vertex stage,
    /// the backdrop vertex stage, then the seventeen fragment programs in class order (one call of
    /// `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` over `GoldenFrameSuite.programs(count:name:)`).
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String]) {
        let vertices: [(name: String, text: () throws -> String)] = [
            (name: vertexPinName, text: { () throws -> String in try Self.expandedVertex() }),
            (name: backdropVertexPinName, text: { () throws -> String in try Self.expandedBackdropVertex() }),
        ]
        let fragments: [(name: String, partClass: Int)] = GoldenFrameSuite.programs(
            count: fragmentCount, name: { (program: Int) -> String in Self.fragmentPinName(program) })
        return GoldenFrameSuite.shaderSources(vertices: vertices, fragments: fragments,
                                              expand: { (program: Int) throws -> String in
                                                  try Self.expandedFragment(program)
                                              })
    }

    // MARK: - T-R03G0909-023: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = PolarGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(
            wanted: GoldenFrameSuite.wanted(frames),
            manifest: { () -> Result<[String: Any], GoldenManifestError> in
                RegressionFixtures.manifest(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                            folder: RegressionFixtures.fixturesFolder)
            })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0909-023: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let frames: [GoldenFrame] = PolarGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let loaded: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: Bundle.module,
                                                                                            writing: writing)
        if let issue = loaded.issue { Issue.record(Comment(rawValue: issue)) }
        guard let pinned = loaded.pins else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> PolarWaveglassLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: PolarWaveglassLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: PolarWaveglassLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: PolarWaveglassLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: PolarWaveglassLitDrawing, digest: String) -> String in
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

    // MARK: - T-R03G0909-023: the 19 shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let listed: (sources: [(name: String, text: String)], issues: [String]) = Self.shaderSources()
        for issue in listed.issues {
            Issue.record(Comment(rawValue: issue))
        }
        let sources: [(name: String, text: String)] = listed.sources
        #expect(sources.count == Self.pins.count, "\(sources.count) shader sources")
        #expect(PolarWaveglassShaders.programOrder.count == Self.fragmentCount,
                "every program class has a pinned fragment")
        var names: Set<String> = []
        for source in sources {
            names.insert(source.name)
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
            #expect(Self.pins[source.name] != nil, "shader \(source.name): no pin entry")
        }
        #expect(names.count == sources.count, "the shader pin names are not unique")
        // The pinned texts are the ones the drawing compiles.
        var byName: [String: String] = [:]
        for source in sources { byName[source.name] = source.text }
        for program in 0..<Self.fragmentCount {
            let compiled: LitProgramSource = PolarWaveglassShaders.programSource(classIndex: program)
            let name: String = Self.fragmentPinName(program)
            #expect(byName[name] == compiled.fragment, "shader \(name): not the fragment the drawing compiles")
            let vertexPin: String = program == PolarWaveglassShaders.backdropProgram
                ? Self.backdropVertexPinName : Self.vertexPinName
            let vertexText: String? = byName[vertexPin]
            let expandedCompiled: String? = try? PolarWaveglassShaders.expanded(compiled.vertex,
                                                                                named: compiled.vertexName)
            #expect(vertexText == expandedCompiled, "shader \(vertexPin): not the vertex stage of class \(program)")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pins) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0909-023: the manifest, frame and shader alteration kinds (counterexample 1)

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = PolarGolden.frames
        let editedName: String = Self.fragmentPinName(Self.editedProgram)
        #expect(editedName == Self.editedPinName, "the rim program is named \(editedName)")
        #expect(Self.pins[editedName] != nil, "shader \(editedName): no pin entry")
        let committed: [String: String] = GoldenFrameSuite.committedPins(bundle: Bundle.module)
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed,
                                                                   wanted: GoldenFrameSuite.wanted(frames))
        let edited: String = try Self.expandedFragment(Self.editedProgram)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: GoldenFrameSuite.keyTiers(frames), pins: pins,
            extraKey: GoldenFrameSet.key(level: Self.extraLevel, tier: 0), heroKey: PolarGolden.heroKey,
            shader: (name: editedName, text: edited),
            shaderPins: Self.pins, recordTask: Self.recordTask)
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }
    }
}
#endif
