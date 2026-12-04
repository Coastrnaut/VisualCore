// RippleClockworkGoldenFrameTests — feature R03-G02-09 T-R03G0209-014 (agent H) (FR-R03G0209-005; SC-R03G0209-003;
// US2; analysis amendments A1, A2; contracts/regression.md). The picture of Ripple Clockwork does not drift (iOS
// simulator only); the manifest, digest and shader checks are the shared `GoldenManifest` and `ShaderSourcePins`
// of VisualCoreTestSupport (lifted from Harmonic Helix, R03-G01-09):
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `ClockGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `ClockGolden.frames` is drawn by `RippleClockworkLitDrawing` at its
//     level's witness setting (`entry.target`), tick 0, its tier's look (`ClockLookTable.standard`), the ripple
//     sheet of that setting and tick, and the R03-G02-05 framing (`camera` nil: `ClockSceneFraming.camera`), built
//     exactly as `RippleClockworkLitStillTests` builds it, off screen at 256 × 256. The SHA-256 of the RGBA bytes
//     equals the manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21 frames; every
//     replaced drawing and the last one hold 0 `gpuParts` and the host leaks no GPU object. With
//     `VC_WRITE_GOLDENS=1` the manifest is written to the source fixture next to this file and the test fails on
//     purpose ("regenerated; commit and rerun"); `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - parityGridsMatchTheTwinAtEveryTier (A1, A2): 24 grids (path, particle, node, ring, matte and the sheet at
//     s = 0, × tiers 0 … 3; 64 × 64 cells) drawn with `RippleClockworkLookParityTests`' fragment, scene and render
//     agree with the CPU twin `ClockShading.shade` within 2/255 per channel; each prints
//     `PROBE golden-parity <class> t<tier> <maxError>`.
//   - shaderSourcesMatchTheirPins: the SHA-256 of `RippleClockworkShaders.vertex` and of
//     `expandedFragment(partClass:)` for the six classes (includes resolved) equals its pin; a pin "RECORD" prints
//     `PROBE shader-digest <name> <hex>` and records an issue so the lead fills it in.
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited vertex source (`shader vertex:`) each give exactly the named failure.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
// R03-G03-09 T-R03G0309-007 (agent D): adopts the shared `RegressionFixtures` (write switches, stills folder, manifest
// load and pins), `GoldenFrameRender.run` (VisualCoreRendering: the one-host render loop, the sheet check through
// `checks` and the PROBE line with sheet= through `probe`) and `ParityGrid` (coverage and worst error per cell).
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import RippleClockworkExperience

@Suite(.serialized) @MainActor struct RippleClockworkGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The parity tolerance per channel, bytes (2/255, A1): the parity suite's own bound.
    static var parityTolerance: Int { RippleClockworkLookParityTests.toleranceBytes }
    /// The parity classes: printed name, part class and role colour. The sheet's role is replaced by the spectrum
    /// colour in both shaders (the parity suite passes the gear role to prove it); the sheet is drawn at s = 0 (A2).
    static let parityClasses: [(name: String, partClass: ClockPartClass, role: SIMD3<Double>)] = [
        ("path", .path, ClockColorRole.path.linear),
        ("particle", .particle, ClockColorRole.particle.linear),
        ("node", .node, ClockColorRole.node.linear),
        ("ring", .ring, ClockColorRole.gear.linear),
        ("matte", .matte, ClockColorRole.volume.linear),
        ("sheet", .sheet, ClockColorRole.gear.linear),
    ]
    /// The sheet height of every parity grid (A2).
    static let paritySheet: Double = 0
    /// The fragment sources pinned, by name, in `RippleClockworkShaders.classOrder`.
    static let fragmentClasses: [(name: String, partClass: ClockPartClass)] = [
        ("fragment-matte", .matte), ("fragment-sheet", .sheet), ("fragment-path", .path),
        ("fragment-node", .node), ("fragment-ring", .ring), ("fragment-particle", .particle),
    ]
    /// The pinned SHA-256 of each game shader source (UTF-8 bytes, includes resolved), pinned 2026-12-03 from the
    /// iOS 27.2 run (T-R03G0209-015).
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "080ab5b44eab97d2e8e771d8f6d9a31e740c3300b71814fc5864151a25baf327",
        "fragment-matte": "b29e216f79e836d0dcc9900f9d858d5f47bca069601eb1027740550ae0aa2bb3",
        "fragment-sheet": "97dcb2d901df8ed4dec817a3b3c6cb3460e97212f489af2992214541cd97db19",
        "fragment-path": "a7660e3ea02b469b6a375b927e52a006ade6418eab44b44df8b33141c0cfec21",
        "fragment-node": "ac4b75bd54444519348c7d58477ec3e3f71748babe61160257e0566d0e9005da",
        "fragment-ring": "9b71a2132c1a708543a79241c58821ef249ea29a7196adb819c9606337e2eb91",
        "fragment-particle": "9ddb34b11f4a0395071e968fb8b68b6a0381e2a0eeca8fcaa75bd2dfe6a064d0",
    ]

    // MARK: - Helpers

    /// The pinned digests by key, or nil after recording why the manifest is unusable.
    static func pins() -> [String: String]? {
        switch RegressionFixtures.manifestPins(bundle: Bundle.module) {
        case .failure(let error):
            Issue.record(Comment(rawValue: RegressionFixtures.manifestIssue(error)))
            return nil
        case .success(let pins):
            return pins
        }
    }

    /// The keys of the golden set.
    static func wantedKeys() -> Set<String> {
        var wanted: Set<String> = []
        for frame in ClockGolden.frames { wanted.insert(frame.key) }
        return wanted
    }

    /// The golden set as (key, tier) pairs, in frame order, for `GoldenManifest.mismatches`.
    static func keyTiers() -> [(key: String, tier: Int)] {
        var pairs: [(key: String, tier: Int)] = []
        for frame in ClockGolden.frames { pairs.append((frame.key, frame.tier)) }
        return pairs
    }

    /// The lit drawing of `frame`: its level at the witness setting, its tick and tier, its tier's look, the ripple
    /// sheet and the framing camera (nil), built as `RippleClockworkLitStillTests.measure` builds it.
    static func drawing(_ frame: GoldenFrame, curriculum: ClockCurriculum) throws -> RippleClockworkLitDrawing {
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(frame.level, in: curriculum)
        let snapshot: ClockSceneSnapshot = try RippleClockworkLitStillTests.scene(entry, tick: frame.tick,
                                                                                  tier: frame.tier)
        let look: ClockLook = try ClockLookTable.standard.tier(frame.tier)
        let ripple: ClockRippleSheet = try RippleClockworkLitStillTests.sheet(entry, snapshot: snapshot, look: look)
        return RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple, look: look, reduceFlashing: false)
    }

    /// The seven game shader sources by pin name: the vertex stage, then each fragment with its includes resolved.
    static func shaderSources() -> [(name: String, text: String)] {
        var sources: [(name: String, text: String)] = [("vertex", RippleClockworkShaders.vertex)]
        for item in fragmentClasses {
            do {
                let text: String = try RippleClockworkShaders.expandedFragment(partClass: item.partClass)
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

    // MARK: - T-R03G0209-014: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = ClockGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        if RegressionFixtures.writingGoldens {
            print("PROBE golden-manifest check skipped (\(RegressionFixtures.writeGoldensKey)=1 writes it)")
            return
        }
        let raw: [String: Any]
        switch RegressionFixtures.manifest(bundle: Bundle.module) {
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

    // MARK: - T-R03G0209-014: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let frames: [GoldenFrame] = ClockGolden.frames
        let writing: Bool = RegressionFixtures.writingGoldens
        let folder: String? = RegressionFixtures.stillsFolder
        let pinned: [String: String]? = writing ? [:] : Self.pins()
        guard let pinned else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { GoldenFrameShot(key: $0.key, tier: $0.tier, size: $0.size) }, stills: folder,
            scene: { (frame: GoldenFrame) throws -> RippleClockworkLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { $0.gpuParts }, fallbackReason: { $0.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: RippleClockworkLitDrawing) -> [String] in
                guard let reason = drawing.sheetReason else { return [] }
                return ["\(frame.key) tier \(frame.tier): sheet \(reason)"]
            },
            probe: { (frame: GoldenFrame, drawing: RippleClockworkLitDrawing, digest: String) -> String in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) "
                    + "sheet=\(drawing.gpuSheet) sha256=\(digest)"
            })
        let digests: [String: String] = result.digests
        for problem in result.problems {
            Issue.record(Comment(rawValue: problem))
        }
        if !writing {
            for mismatch in GoldenManifest.mismatches(frames: Self.keyTiers(), digests: digests, pins: pinned) {
                Issue.record(Comment(rawValue: mismatch))
            }
        }

        if writing {
            let url: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.goldenManifestName)
            let text: String = GoldenManifest.text(digests)
            try Data(text.utf8).write(to: url, options: .atomic)
            print("PROBE golden-manifest written frames=\(digests.count) path=\(url.path)")
            let note: String = "golden manifest regenerated (\(RegressionFixtures.writeGoldensKey)=1); commit it "
                + "and rerun without the switch"
            Issue.record(Comment(rawValue: note))
        }
    }

    // MARK: - T-R03G0209-014: the 24 parity grids (A1, A2)

    @Test func parityGridsMatchTheTwinAtEveryTier() throws {
        let tiers: Int = ClockLookTable.standard.tiers.count
        #expect(tiers == 4, "the standard look table has \(tiers) tiers, not 4")
        let grid: Int = RippleClockworkLookParityTests.grid
        var grids: Int = 0
        for tier in 0..<tiers {
            let look: ClockLook = try ClockLookTable.standard.tier(tier)
            for parityClass in Self.parityClasses {
                let name: String = "\(parityClass.name) t\(tier)"
                let parityCase: RippleClockworkLookParityTests.ParityCase = RippleClockworkLookParityTests.ParityCase(
                    name: name, partClass: parityClass.partClass, role: parityClass.role, sheet: Self.paritySheet,
                    tier: tier)
                let scene: RippleClockworkLookParityScene = RippleClockworkLookParityScene(
                    fragment: RippleClockworkLookParityTests.fragment(parityCase),
                    name: "rc-golden-parity-\(parityClass.name)-t\(tier).frag", look: look,
                    partClass: parityClass.partClass)
                let (pixels, w, h) = try RippleClockworkLookParityTests.render(scene, name: name)
                let covered: Bool = ParityGrid.covers(pixels: pixels, width: w, height: h, grid: grid)
                #expect(covered, "\(name): \(w) × \(h) pixels, \(pixels.count) bytes")
                guard covered else { continue }
                let table: [SIMD3<Int>] = RippleClockworkLookParityTests.expectedTable(parityCase, look: look)
                let compared: (worst: Int, cells: Int) = ParityGrid.worstError(pixels: pixels, width: w, height: h,
                                                                               grid: grid, expected: table)
                let worst: Int = compared.worst
                grids += 1
                print("PROBE golden-parity \(parityClass.name) t\(tier) \(worst)")
                #expect(compared.cells == grid * grid, "\(name): every cell is compared")
                #expect(worst <= Self.parityTolerance, "\(name): max error \(worst)/255")
            }
        }
        #expect(grids == 24, "\(grids) parity grids compared, not 24")
    }

    // MARK: - T-R03G0209-014: the seven shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let sources: [(name: String, text: String)] = Self.shaderSources()
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(Self.fragmentClasses.count == RippleClockworkShaders.classOrder.count,
                "every part class has a pinned fragment")
        for item in ShaderSourcePins.unrecorded(sources, pins: Self.pinnedShaderDigests) {
            print("PROBE shader-digest \(item.name) \(item.digest)")
            Issue.record("shader \(item.name) not pinned yet; record this value: \(item.digest)")
        }
        for mismatch in ShaderSourcePins.mismatches(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: mismatch))
        }
    }

    // MARK: - T-R03G0209-014: the manifest, frame and shader alteration kinds

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = ClockGolden.frames
        let wanted: Set<String> = Self.wantedKeys()
        // The in-memory copy: the committed pins when they name every frame, otherwise (before the lead generates
        // the manifest, or under the write switch) a well-formed stand-in digest per key.
        var pins: [String: String] = [:]
        let committed: [String: String] = RegressionFixtures.writingGoldens ? [:] : (Self.pins() ?? [:])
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

        let firstKey: String = frames.first?.key ?? GoldenFrameSet.key(level: "rc-001", tier: 0)
        var missing: [String: Any] = raw
        missing[firstKey] = nil
        #expect(GoldenManifest.problems(missing, wanted: wanted) == ["missing key \(firstKey)"])
        let extraKey: String = GoldenFrameSet.key(level: "rc-099", tier: 0)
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

        // A shader edit names the shader. The pinned table is used once it is recorded; while every pin is still
        // "RECORD" (before T-R03G0209-015) that part is skipped and an in-memory pin of the current vertex source
        // proves the naming instead.
        let vertex: String = RippleClockworkShaders.vertex
        let editedSource: [(name: String, text: String)] = [("vertex", vertex + "\n// edited\n")]
        if Self.shaderPinsUnrecorded {
            print("PROBE golden-alterations shader pinned part skipped: the shader pins are RECORD (T-R03G0209-015)")
        } else {
            #expect(ShaderSourcePins.mismatches([("vertex", vertex)], pins: Self.pinnedShaderDigests).isEmpty)
            let edited: [String] = ShaderSourcePins.mismatches(editedSource, pins: Self.pinnedShaderDigests)
            #expect(edited.count == 1 && (edited.first ?? "").hasPrefix("shader vertex:"), "\(edited)")
        }
        let memoryPins: [String: String] = ["vertex": ShaderSourcePins.digest(vertex)]
        #expect(ShaderSourcePins.mismatches([("vertex", vertex)], pins: memoryPins).isEmpty)
        let editedInMemory: [String] = ShaderSourcePins.mismatches(editedSource, pins: memoryPins)
        #expect(editedInMemory.count == 1 && (editedInMemory.first ?? "").hasPrefix("shader vertex:"),
                "\(editedInMemory)")
        print("PROBE golden-alterations missing extra malformed frame shader: named")
    }
}
#endif
