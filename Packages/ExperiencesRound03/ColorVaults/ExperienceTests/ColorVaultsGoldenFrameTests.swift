// ColorVaultsGoldenFrameTests — feature R03-G16-09 T-R03G1609-018 (agent E) (US2; FR-R03G1609-005, 006,
// 011; SC-R03G1609-003; research D5, D12; data-model.md §4, §5; contracts/regression.md §3). The picture of Color
// Vaults does not drift (iOS simulator only). The scaffolding is the shared `GoldenFrameSuite`, `GoldenManifest` and
// `ShaderSourcePins` of VisualCoreTestSupport around `GoldenFrameRender.run` of VisualCoreRendering:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (schema 1) holds exactly the 22 keys of
//     `ColorVaultsGolden.frames`; a missing, additional or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame is drawn by `ColorVaultsLitDrawing` alone (no glow pass) with its level's
//     palette and variety, its tier's look, beat 0, marks and highlight off, celebration factor 1 and the framing
//     camera: the 21 solved frames at the stored target (256 px), `start` at cv-081's start setting (1,024 px). The
//     drawing's own problems are empty, and the drawn states are solved for every frame but `start`. The SHA-256 of
//     the RGBA bytes equals the pin (a failure names key and tier). One host for all frames; every replaced drawing and
//     the last one hold 0 `gpuParts` and no GPU object leaks. With `VC_WRITE_GOLDENS=1` the manifest is written to
//     the source fixture next to this file and the test fails on purpose; only when `VC_WRITE_STILLS` names a folder
//     is golden-<key>.png written there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the 15 expanded texts (data-model.md §5: two vertex stages, the
//     programs of class 0 … 12) equals its pin. A text that does not expand, still holds `#include` or `#error`, or is
//     not the text the drawing compiles is reported by its pin name and is never listed, so no digest is printed for
//     it. A pin "RECORD" prints `PROBE shader-digest <name> <sha256>` and fails; the lead fills it in (T-R03G1609-031).
//   - goldenAlterationsAreNamed: the shared alterations (missing, additional and malformed key, changed hero digest,
//     appended comment), then a renamed key and one changed digit of the targets program compared over all 15 texts:
//     each gives exactly the named problems.
// Nothing here calls an XCTest helper that asserts (research D5): a missing level throws. No clock, no random source,
// no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorVaultsCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

@Suite(.serialized) @MainActor struct ColorVaultsGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, the hero and `start`.
    static let frameCount: Int = 22
    /// The number of fragment programs pinned: the program classes 0 … 12.
    static let fragmentCount: Int = 13
    /// The pin name of the expanded part vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the expanded backdrop vertex stage.
    static let backdropVertexPinName: String = "backdrop-vertex"
    /// The pin name of the edited text of the alteration test.
    static let editedPinName: String = "color-vaults-targets.frag"
    /// The task that records the pins; while every pin is "RECORD" the shared body skips the pinned part.
    static let recordTask: String = "T-R03G1609-031"
    /// The level of the additional key of the alteration test (not in the golden set).
    static let extraLevel: String = "cv-099"
    /// The pinned SHA-256 of each expanded shader text by program name ("RECORD" until the write run; a "RECORD" pin
    /// prints its value as `PROBE shader-digest <name> <sha256>`).
    static let pins: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "backdrop-vertex": "34780b5451d9d51290de2176f21ddfb043909915697b1f978d723afab4dd8800",
        "color-vaults-vault.frag": "3230eeb79ffd3f3222876fc22f2f290311755a2c356c61181250b66316dcf584",
        "color-vaults-gate.frag": "f621381642b23c86f48ed94a997bc16b688c316843102024d06aa64bf30617bd",
        "color-vaults-lights.frag": "354beda48e8278a1f24cdd7f4cbf93f31787799d742f1b7293f663abdfeddb2b",
        "color-vaults-targets.frag": "1732d0df9b742552f57ec8676a71846073c09d08307ad2769355a8b75afe8386",
        "color-vaults-clashes.frag": "e0f25b5cbfe8c8aa9c2513429bbfcb6dc246f3683efe04eb71cf9fec33fa8619",
        "color-vaults-backdrop.frag": "bc7a20154fad76ae8958bff494de38a3b65aa924e9b83a6176ecc2dae04e9666",
        "color-vaults-vault-highlight.frag": "957feeb2e04016539573cb8c4b1c6083d3d7a6b3ebfc7223fd1ec12fd655bbaa",
        "color-vaults-gate-highlight.frag": "178a8575c7677f50721d3382e7c51c7be43d0373cf57e775325284ba8326c1f3",
        "color-vaults-targets-highlight.frag": "911a2f9ad890b30c99386d818e6ea06ad8cc074c87538c87ccf7a6b9fc1526f1",
        "color-vaults-vault-clue.frag": "259a0d5454f7cde28d16c4ef715032118a5210f528a83eab3596b92f5c59a07c",
        "color-vaults-targets-clue.frag": "59b783237f807878801b3dbee898dca13849b3aef5f59b7ee846d32ba2c17021",
        "color-vaults-vault-clue-highlight.frag": "17621ac17bce531a955abf2e6fbbae73c7a9e3f293aaec84f5cf29ffdadeac74",
        "color-vaults-targets-clue-highlight.frag": "5084a40f98ad6b4455ff0edd1e2cd759037f803d7a7db80a8d627f814e0adfbc",
    ]

    // MARK: - Helpers

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The setting `frame` is drawn at: the level's start for `start`, else the stored target.
    static func setting(_ frame: GoldenFrame, entry: VaultCurriculumEntry) -> VaultSetting {
        frame.key == ColorVaultsGolden.startKey ? entry.level.startSetting : entry.target
    }

    /// The lit drawing of `frame` without glow: its level's palette and variety, its tier's look, the frame's beat (0),
    /// marks and highlight off and the framing camera (nil).
    /// - Throws: for a level the curriculum lacks, a tier without a look or a refused scene.
    static func drawing(_ frame: GoldenFrame, curriculum: ColorVaultsCurriculum) throws -> ColorVaultsLitDrawing {
        let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry(frame.level, in: curriculum)
        let look: VaultLook = try ColorVaultsLitStillTests.look(frame.tier)
        let drawing: ColorVaultsLitDrawing = try ColorVaultsLitStillTests.drawing(
            entry, setting: setting(frame, entry: entry), look: look)
        drawing.setBeat(frame.tick)
        drawing.setClues(false)
        drawing.setHighlight(nil, gain: 0)
        drawing.camera = nil
        return drawing
    }

    /// The drawing's own problems: the shared `GoldenFrameSuite.drawingProblems` (no refused scene, every part coded,
    /// the beat and tier asked for, marks, highlight and celebration off, the framing camera), then "<label>: the
    /// drawn states are solved" for `start` or "… are not solved" for another frame.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: ColorVaultsLitDrawing) -> [String] {
        let state: GoldenDrawingState = GoldenDrawingState(sceneReason: drawing.sceneReason,
                                                           codeReason: drawing.codeReason, beat: drawing.beat,
                                                           tier: drawing.look.tier, cluesOn: drawing.cluesOn,
                                                           highlighted: drawing.highlighted != nil,
                                                           celebrationFactor: drawing.celebrationFactor,
                                                           hasCamera: drawing.camera != nil)
        let label: String = shot(frame).label
        var problems: [String] = GoldenFrameSuite.drawingProblems(label: label, frame: frame, state: state)
        let solved: Bool = drawing.states.solved
        if solved != (frame.key != ColorVaultsGolden.startKey) {
            problems.append("\(label): the drawn states are \(solved ? "" : "not ")solved")
        }
        return problems
    }

    /// The vertex text the drawing compiles for program class `classIndex`: a program source keeps its vertex stage
    /// unexpanded and the context resolves the includes when it compiles, so the same expansion is made here; nil when
    /// it fails.
    static func compiledVertex(classIndex: Int) -> String? {
        let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: classIndex)
        do {
            return try ColorVaultsShaders.expanded(source.vertex, named: source.vertexName)
        } catch {
            return nil
        }
    }

    /// Why the expanded `text` of pin `name` may not be pinned, or nil: it still holds `#include` or `#error`, or it is
    /// not one of the texts in `compiled` (each class that uses the stage; every one must equal it).
    static func textIssue(name: String, text: String, compiled: [String?]) -> String? {
        if text.contains("#include") { return "shader \(name): an include is left unresolved" }
        if text.contains("#error") { return "shader \(name): the text holds #error" }
        for other in compiled where other != text { return "shader \(name): not the text the drawing compiles" }
        return compiled.isEmpty ? "shader \(name): the drawing compiles no such text" : nil
    }

    /// The 15 expanded texts by pin name in the order of data-model.md §5, with the issue of each that does not expand,
    /// still holds `#include` or `#error`, or differs from the text the drawing compiles; such a text is left out of
    /// `sources`, so no digest is ever printed or compared for it.
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String]) {
        let vertices: [(name: String, text: () throws -> String)] = [
            (name: vertexPinName, text: { () throws -> String in
                try ColorVaultsShaders.expanded(ColorVaultsShaders.vertex, named: ColorVaultsShaders.vertexName)
            }),
            (name: backdropVertexPinName, text: { () throws -> String in
                try ColorVaultsShaders.expanded(ColorVaultsShaders.backdropVertex,
                                                named: ColorVaultsShaders.backdropVertexName)
            }),
        ]
        let fragments: [(name: String, partClass: Int)] = GoldenFrameSuite.programs(
            count: fragmentCount,
            name: { (program: Int) -> String in ColorVaultsShaders.fragmentName(classIndex: program) })
        let listed: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertices: vertices, fragments: fragments,
            expand: { (program: Int) throws -> String in
                try ColorVaultsShaders.expanded(ColorVaultsShaders.programSource(classIndex: program).fragment,
                                                named: ColorVaultsShaders.fragmentName(classIndex: program))
            })

        // What the drawing compiles, by pin name.
        var compiled: [String: [String?]] = [:]
        for program in fragments {
            let source: LitProgramSource = ColorVaultsShaders.programSource(classIndex: program.partClass)
            compiled[program.name, default: []].append(source.fragment)
            let isBackdrop: Bool = program.partClass == VaultProgram.backdrop.rawValue
            let vertexPin: String = isBackdrop ? backdropVertexPinName : vertexPinName
            compiled[vertexPin, default: []].append(compiledVertex(classIndex: program.partClass))
        }
        var sources: [(name: String, text: String)] = []
        var issues: [String] = listed.issues
        for source in listed.sources {
            if let issue = textIssue(name: source.name, text: source.text, compiled: compiled[source.name] ?? []) {
                issues.append(issue)
            } else {
                sources.append(source)
            }
        }
        return (sources, issues)
    }

    /// `text` with its last decimal digit d replaced by (d + 1) mod 10; nil for a text without a digit.
    static func withOneDigitChanged(_ text: String) -> String? {
        var bytes: [UInt8] = [UInt8](text.utf8)
        let zero: UInt8 = 48
        guard let index = bytes.lastIndex(where: { (byte: UInt8) -> Bool in byte >= zero && byte < zero + 10 }) else {
            return nil
        }
        bytes[index] = zero + (bytes[index] - zero + 1) % 10
        return String(decoding: bytes, as: UTF8.self)
    }

    // MARK: - T-R03G1609-018: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = ColorVaultsGolden.frames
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

    // MARK: - T-R03G1609-018: the 22 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let frames: [GoldenFrame] = ColorVaultsGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let loaded: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: Bundle.module,
                                                                                            writing: writing)
        if let issue = loaded.issue { Issue.record(Comment(rawValue: issue)) }
        guard let pinned = loaded.pins else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> ColorVaultsLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: ColorVaultsLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: ColorVaultsLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: ColorVaultsLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: ColorVaultsLitDrawing, digest: String) -> String in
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

    // MARK: - T-R03G1609-018: the 15 shader texts

    @Test func shaderSourcesMatchTheirPins() {
        let listed: (sources: [(name: String, text: String)], issues: [String]) = Self.shaderSources()
        for issue in listed.issues {
            Issue.record(Comment(rawValue: issue))
        }
        let sources: [(name: String, text: String)] = listed.sources
        #expect(sources.count == Self.fragmentCount + 2, "\(sources.count) shader texts can be pinned")
        #expect(ColorVaultsShaders.table.count == Self.fragmentCount, "every program class has a pinned fragment")
        var names: Set<String> = []
        for source in sources {
            names.insert(source.name)
            #expect(Self.pins[source.name] != nil, "shader \(source.name): no pin entry")
        }
        #expect(names.count == sources.count, "the shader pin names are not unique")
        for name in Self.pins.keys.sorted() where !names.contains(name) {
            Issue.record("shader \(name): a pin without a text")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pins) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G1609-018: the alterations

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = ColorVaultsGolden.frames
        let wanted: Set<String> = GoldenFrameSuite.wanted(frames)
        let heroKey: String = ColorVaultsGolden.heroKey
        let extraKey: String = GoldenFrameSet.key(level: Self.extraLevel, tier: 0)
        let sources: [(name: String, text: String)] = Self.shaderSources().sources
        var found: String?
        for source in sources where source.name == Self.editedPinName { found = source.text }
        let text: String = try #require(found, "shader \(Self.editedPinName): no text to edit")

        // 1. The shared alterations: missing, additional, malformed, changed hero digest, appended comment.
        let committed: [String: String] = GoldenFrameSuite.committedPins(bundle: Bundle.module)
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed, wanted: wanted)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: GoldenFrameSuite.keyTiers(frames), pins: pins, extraKey: extraKey, heroKey: heroKey,
            shader: (name: Self.editedPinName, text: text), shaderPins: Self.pins, recordTask: Self.recordTask)
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }

        // 2. A renamed key: the hero's value under another key gives its missing and its additional key, no more.
        var renamed: [String: Any] = [:]
        for (key, value) in pins where key != heroKey { renamed[key] = value }
        let heroPin: String = try #require(pins[heroKey], "no pin of the hero to rename")
        renamed[extraKey] = heroPin
        let renamedProblems: [String] = GoldenManifest.problems(renamed, wanted: wanted)
        #expect(renamedProblems == ["missing key \(heroKey)", "extra key \(extraKey)"],
                "renamed \(heroKey): \(renamedProblems)")

        // 3. One digit of one program, compared over all 15 texts with in-memory pins: only this program is named.
        #expect(sources.count == Self.fragmentCount + 2, "\(sources.count) shader texts to compare")
        var memoryPins: [String: String] = [:]
        for source in sources { memoryPins[source.name] = ShaderSourcePins.digest(source.text) }
        let unedited: [String] = ShaderSourcePins.mismatches(sources, pins: memoryPins)
        #expect(unedited.isEmpty, "unedited texts: \(unedited)")
        let changed: String = try #require(Self.withOneDigitChanged(text),
                                           "shader \(Self.editedPinName): no digit to change")
        #expect(changed != text && changed.utf8.count == text.utf8.count, "one digit was changed in place")
        var edited: [(name: String, text: String)] = []
        for source in sources {
            edited.append((name: source.name, text: source.name == Self.editedPinName ? changed : source.text))
        }
        let named: [String] = ShaderSourcePins.mismatches(edited, pins: memoryPins)
        #expect(named.count == 1 && (named.first ?? "").hasPrefix("shader \(Self.editedPinName):"),
                "one digit of \(Self.editedPinName): \(named)")
    }
}
#endif
