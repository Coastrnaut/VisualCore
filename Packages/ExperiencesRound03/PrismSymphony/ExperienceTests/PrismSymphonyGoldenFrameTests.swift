// PrismSymphonyGoldenFrameTests — feature R03-G03-09 T-R03G0309-015 (agent H) (FR-R03G0309-004, 005, 006;
// SC-R03G0309-003; US2; spec clarifications 1, 2; contracts/regression.md). The picture of Prism Symphony does not
// drift (iOS simulator only); the manifest, fixture, render-loop and shader checks are the shared `GoldenManifest`,
// `RegressionFixtures`, `ShaderSourcePins` (VisualCoreTestSupport) and `GoldenFrameRender` (VisualCoreRendering):
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `PrismGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `PrismGolden.frames` is drawn by `PrismSymphonyLitDrawing` alone
//     (without the glow pass of `PrismSymphonyPresentation`) at its level's target setting (`entry.target`), beat 0
//     (`frame.tick`, `setBeat`), its tier's look (`PrismLookTable.standard`) and the R03-G03-05 framing (`camera` nil:
//     `PrismSymphonySceneCompiler.camera`), built as `PrismSymphonyLitStillTests.measure` builds its frame without
//     glow, off screen at 256 × 256 through `GoldenFrameRender.run`. The SHA-256 of the RGBA bytes equals the
//     manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21 frames; every replaced drawing
//     and the last one hold 0 `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the manifest is
//     written to the source fixture next to this file (`GoldenManifest.text`) and the test fails on purpose
//     ("regenerated; commit and rerun"); `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the expanded vertex stage
//     (`PrismSymphonyShaders.expanded(vertex, named: vertexName)`) and of `expandedFragment(partClass:)` for the four
//     classes (`vertex`, `fragment-voice`, `fragment-prism`, `fragment-ring`, `fragment-link`; includes resolved)
//     equals its pin; a pin "RECORD" prints `PROBE shader-pin <name> <sha256>` and records an issue
//     (fail-closed), so the lead fills it in from the iOS 27.2 run (T-R03G0309-017).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited prism fragment (`shader fragment-prism:`, counterexample 1) each give exactly the
//     named failure.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PrismSymphonyExperience

@Suite(.serialized) @MainActor struct PrismSymphonyGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The fragment sources pinned, by name, in `PrismPartClass` order (voice 0, prism 1, ring 2, link 3).
    static let fragmentClasses: [(name: String, partClass: PrismPartClass)] = [
        ("fragment-voice", .voice), ("fragment-prism", .prism), ("fragment-ring", .ring), ("fragment-link", .link),
    ]
    /// The pin name of the expanded vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the edited source of the alteration test (counterexample 1).
    static let editedPinName: String = "fragment-prism"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded from the
    /// iOS 27.2 run of 2026-12-04 (T-R03G0309-017).
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "fragment-voice": "73ebbcd23faaac6e82170bc229308bbdccfc06df440e6029700a52a3d3f156b8",
        "fragment-prism": "3c4763cf4799820d7c404fda0e6198eb733ff7fd906c55f1ea8323cc7926ced3",
        "fragment-ring": "461e3818eb44b555eeb62745ba909157682c74aa9142f3a602ccfcf49ed5a1d0",
        "fragment-link": "7ab421d6471e8463713823a081fd63551e10aa9c94269f821134bb0b4fe832d0",
    ]

    // MARK: - Helpers

    /// The manifest's frames as raw JSON values from the test bundle, or a named reason.
    static func loadManifest() -> Result<[String: Any], GoldenManifestError> {
        RegressionFixtures.manifest(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                    folder: RegressionFixtures.fixturesFolder)
    }

    /// The pinned digests by key, or nil after recording why the manifest is unusable.
    static func pins() -> [String: String]? {
        switch loadManifest() {
        case .failure(let error):
            Issue.record(Comment(rawValue: RegressionFixtures.manifestIssue(error)))
            return nil
        case .success(let frames):
            return GoldenManifest.pins(frames)
        }
    }

    /// The keys of the golden set.
    static func wantedKeys() -> Set<String> {
        var wanted: Set<String> = []
        for frame in PrismGolden.frames { wanted.insert(frame.key) }
        return wanted
    }

    /// The golden set as (key, tier) pairs, in frame order, for `GoldenManifest.mismatches`.
    static func keyTiers() -> [(key: String, tier: Int)] {
        var pairs: [(key: String, tier: Int)] = []
        for frame in PrismGolden.frames { pairs.append((frame.key, frame.tier)) }
        return pairs
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the target setting, compiled at its tier, its tier's
    /// look, the beat `frame.tick` (0) and the framing camera (nil), built as `PrismSymphonyLitStillTests.measure`
    /// builds its first draw.
    static func drawing(_ frame: GoldenFrame, curriculum: PrismCurriculum) throws -> PrismSymphonyLitDrawing {
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(frame.level, in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry, tier: frame.tier)
        let look: PrismLook = try PrismLookTable.standard.tier(frame.tier)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        drawing.setBeat(frame.tick)
        return drawing
    }

    /// The five game shader sources by pin name: the expanded vertex stage, then each fragment with its includes
    /// resolved.
    static func shaderSources() -> [(name: String, text: String)] {
        var sources: [(name: String, text: String)] = []
        do {
            let vertex: String = try PrismSymphonyShaders.expanded(PrismSymphonyShaders.vertex,
                                                                   named: PrismSymphonyShaders.vertexName)
            sources.append((vertexPinName, vertex))
        } catch {
            Issue.record("\(vertexPinName): the vertex stage does not expand: \(error)")
        }
        for item in fragmentClasses {
            do {
                let text: String = try PrismSymphonyShaders.expandedFragment(partClass: item.partClass)
                sources.append((item.name, text))
            } catch {
                Issue.record("\(item.name): the fragment does not expand: \(error)")
            }
        }
        return sources
    }

    /// Whether every shader pin is still "RECORD".
    static var shaderPinsUnrecorded: Bool {
        for value in pinnedShaderDigests.values where value != ShaderSourcePins.record { return false }
        return true
    }

    // MARK: - T-R03G0309-015: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        if RegressionFixtures.writingGoldens {
            print("PROBE golden-manifest check skipped (\(RegressionFixtures.writeGoldensKey)=1 writes it)")
            return
        }
        let raw: [String: Any]
        switch Self.loadManifest() {
        case .failure(let error):
            Issue.record(Comment(rawValue: RegressionFixtures.manifestIssue(error)))
            return
        case .success(let value):
            raw = value
        }
        let wanted: Set<String> = Self.wantedKeys()
        for problem in GoldenManifest.problems(raw, wanted: wanted) {
            Issue.record(Comment(rawValue: "golden manifest: " + problem))
        }
        print("PROBE golden-manifest keys=\(raw.count) wanted=\(wanted.count)")
    }

    // MARK: - T-R03G0309-015: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let pinned: [String: String]? = writing ? [:] : Self.pins()
        guard let pinned else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> PrismSymphonyLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: PrismSymphonyLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: PrismSymphonyLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: PrismSymphonyLitDrawing) -> [String] in
                var problems: [String] = []
                let label: String = Self.shot(frame).label
                if let reason = drawing.coloringReason { problems.append("\(label): colouring \(reason)") }
                if drawing.beat != 0 { problems.append("\(label): beat \(drawing.beat), not 0") }
                if drawing.camera != nil { problems.append("\(label): a camera overrides the framing") }
                return problems
            },
            probe: { (frame: GoldenFrame, drawing: PrismSymphonyLitDrawing, digest: String) -> String in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) beat=\(drawing.beat) "
                    + "sha256=\(digest)"
            })
        for problem in result.problems {
            Issue.record(Comment(rawValue: problem))
        }
        if !writing {
            for mismatch in GoldenManifest.mismatches(frames: Self.keyTiers(), digests: result.digests,
                                                      pins: pinned) {
                Issue.record(Comment(rawValue: mismatch))
            }
        }

        if writing {
            let url: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.goldenManifestName)
            let text: String = GoldenManifest.text(result.digests)
            try Data(text.utf8).write(to: url, options: .atomic)
            print("PROBE golden-manifest written frames=\(result.digests.count) path=\(url.path)")
            let note: String = "golden manifest regenerated (\(RegressionFixtures.writeGoldensKey)=1); commit it "
                + "and rerun without the switch"
            Issue.record(Comment(rawValue: note))
        }
    }

    // MARK: - T-R03G0309-015: the five shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let sources: [(name: String, text: String)] = Self.shaderSources()
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(Self.fragmentClasses.count == PrismPartClass.allCases.count, "every part class has a pinned fragment")
        for source in sources {
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
        }
        for item in ShaderSourcePins.unrecorded(sources, pins: Self.pinnedShaderDigests) {
            print("PROBE shader-pin \(item.name) \(item.digest)")
            Issue.record("shader \(item.name) not pinned yet; record this value: \(item.digest)")
        }
        for mismatch in ShaderSourcePins.mismatches(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: mismatch))
        }
    }

    // MARK: - T-R03G0309-015: the manifest, frame and shader alteration kinds

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = PrismGolden.frames
        let wanted: Set<String> = Self.wantedKeys()
        // The in-memory copy: the committed pins when they name every frame, otherwise (before the lead generates
        // the manifest, or under the write switch) a well-formed stand-in digest per key.
        var pins: [String: String] = [:]
        let committed: [String: String]
        if RegressionFixtures.writingGoldens {
            committed = [:]
        } else {
            switch Self.loadManifest() {
            case .failure:
                committed = [:]
            case .success(let raw):
                committed = GoldenManifest.pins(raw)
            }
        }
        var complete: Bool = true
        for key in wanted where !GoldenManifest.isDigest(committed[key] ?? "") { complete = false }
        if complete {
            pins = committed
        } else {
            print("PROBE golden-alterations stand-in digests (the manifest does not name every frame yet)")
            for key in wanted { pins[key] = ShaderSourcePins.digest("golden-stand-in-" + key) }
        }
        var raw: [String: Any] = [:]
        for (key, value) in pins { raw[key] = value }
        #expect(GoldenManifest.problems(raw, wanted: wanted).isEmpty)
        #expect(GoldenManifest.mismatches(frames: Self.keyTiers(), digests: pins, pins: pins).isEmpty)

        let firstKey: String = frames.first?.key ?? GoldenFrameSet.key(level: "ps-001", tier: 0)
        var missing: [String: Any] = raw
        missing[firstKey] = nil
        #expect(GoldenManifest.problems(missing, wanted: wanted) == ["missing key \(firstKey)"])
        let extraKey: String = GoldenFrameSet.key(level: "ps-099", tier: 0)
        var extra: [String: Any] = raw
        extra[extraKey] = pins[GoldenFrameSet.heroKey] ?? ""
        #expect(GoldenManifest.problems(extra, wanted: wanted) == ["extra key \(extraKey)"])
        var malformed: [String: Any] = raw
        malformed[GoldenFrameSet.heroKey] = "not-a-digest"
        let malformedProblems: [String] = GoldenManifest.problems(malformed, wanted: wanted)
        #expect(malformedProblems.count == 1
                    && (malformedProblems.first ?? "").hasPrefix("malformed key \(GoldenFrameSet.heroKey)"),
                "\(malformedProblems)")

        // An altered hero digest names `hero tier 0` and nothing else.
        var drawn: [String: String] = pins
        let hero: String = pins[GoldenFrameSet.heroKey] ?? ""
        drawn[GoldenFrameSet.heroKey] = String(hero.reversed())
        let mismatches: [String] = GoldenManifest.mismatches(frames: Self.keyTiers(), digests: drawn, pins: pins)
        #expect(mismatches.count == 1 && (mismatches.first ?? "").hasPrefix("hero tier 0:"), "\(mismatches)")

        // An edit of the prism fragment names `shader fragment-prism` (counterexample 1). The pinned table is used
        // once it is recorded; while every pin is still "RECORD" (before T-R03G0309-017) that part is skipped and an
        // in-memory pin of the current expanded prism fragment proves the naming instead.
        let prism: String = try PrismSymphonyShaders.expandedFragment(partClass: .prism)
        let name: String = Self.editedPinName
        let editedSource: [(name: String, text: String)] = [(name, prism + "\n// edited\n")]
        if Self.shaderPinsUnrecorded {
            print("PROBE golden-alterations shader pinned part skipped: the shader pins are RECORD (T-R03G0309-017)")
        } else {
            #expect(ShaderSourcePins.mismatches([(name, prism)], pins: Self.pinnedShaderDigests).isEmpty)
            let edited: [String] = ShaderSourcePins.mismatches(editedSource, pins: Self.pinnedShaderDigests)
            #expect(edited.count == 1 && (edited.first ?? "").hasPrefix("shader \(name):"), "\(edited)")
        }
        let memoryPins: [String: String] = [name: ShaderSourcePins.digest(prism)]
        #expect(ShaderSourcePins.mismatches([(name, prism)], pins: memoryPins).isEmpty)
        let editedInMemory: [String] = ShaderSourcePins.mismatches(editedSource, pins: memoryPins)
        #expect(editedInMemory.count == 1 && (editedInMemory.first ?? "").hasPrefix("shader \(name):"),
                "\(editedInMemory)")
        print("PROBE golden-alterations missing extra malformed frame shader: named")
    }
}
#endif
