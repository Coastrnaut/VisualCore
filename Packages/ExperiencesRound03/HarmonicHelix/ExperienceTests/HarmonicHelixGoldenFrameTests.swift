// HarmonicHelixGoldenFrameTests — feature R03-G01-09 T-R03G0109-009 (agent C) (FR-R03G0109-004, 005, 006, 012;
// SC-R03G0109-003; US2 AC1–AC3; clarifications 1 and 2; research D3, D4; analysis amendments A3, A5;
// contracts/regression.md). The picture of Harmonic Helix does not drift (iOS simulator only):
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `HelixGolden.frames`; a missing, extra or malformed (not 64 lowercase hex) entry
//     fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `HelixGolden.frames` is drawn by `HarmonicHelixLitDrawing` at its
//     level's witness setting (`entry.target`), its spin tick (0) and its tier's look
//     (`HelixLookTable.standard.tiers[tier]`), with the R03-G01-05 camera (`HelixSceneFraming.camera`), off screen at
//     its size (256 × 256); the SHA-256 of the RGBA bytes equals the manifest's pin (a failure names the key and
//     tier, counterexample 1: `hero tier 0`). One host for all 21 frames; every replaced drawing and the last one
//     hold 0 `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the manifest is written (sorted
//     keys, schema 1) to the source fixture path derived from `#filePath` instead of compared, and the test then
//     fails on purpose ("regenerated; commit and rerun", research D4); with
//     `VC_WRITE_STILLS` naming a folder every frame is written there as golden-<key>.png.
//   - parityGridsMatchTheTwinAtEveryTier (A5): the 12 grids (spiral, ring, matte × tiers 0 … 3, 64 × 64 cells)
//     drawn with `HarmonicHelixLookParityTests`' fragment and scene agree with the CPU twin `HelixShading.shade`
//     within 2/255 per channel; each prints `PROBE golden-parity <class> t<tier> <maxError>`.
//   - shaderSourcesMatchTheirPins (A3): the SHA-256 of `HarmonicHelixShaders.vertex` and of
//     `expandedFragment(partClass:)` for spiral, ring and matte (includes resolved, so an edit of a shared include
//     is caught) equals its pin; a failure names the shader. A pin "RECORD" prints `PROBE shader-digest <name> <hex>`
//     and records an issue so the lead fills it in.
//   - goldenAlterationsAreNamed (T-R03G0109-023; FR-003, SC-002): the manifest check, the frame comparison and the
//     shader comparison are pure helpers; on in-memory copies a missing, extra and malformed entry, an altered hero
//     digest (`hero tier 0`) and an edited vertex source (`shader vertex`) each give exactly the named failure.
// R03-G02-09 T-R03G0209-007: the manifest, frame-pin, shader-pin and PNG helpers call the shared pieces
// (`GoldenManifest`, `ShaderSourcePins` of VisualCoreTestSupport, `StillImageEncoder.writePNG` of VisualCoreRendering);
// the tests, their issue texts and their PROBE lines are unchanged.
// R03-G03-09 T-R03G0309-008 (agent E): adopts the shared `RegressionFixtures` (write switches, manifest load and
// pins), `ParityGrid` (coverage and worst error per cell) of VisualCoreTestSupport and `GoldenFrameRender.run` (the
// one-host render loop) of VisualCoreRendering; Helix keeps its drawing (a missing look tier skips the frame), its
// probe line and `digestMismatches`. Fixtures, pins, PROBE lines and issue texts are unchanged; the render loop's
// issues are now recorded before the pin mismatches.
// R03-G04-09 T-R03G0409-010 (agent G): the manifest naming check, the compare-or-write tail, the shader pin loop and
// the alteration body are the shared `GoldenManifest.namingProblems`, `GoldenManifest.checkOrWrite`,
// `ShaderSourcePins.check` (default `shader-digest` probe) and `GoldenManifest.alterationProblems` (Helix keeps its
// `pins()` guard and passes no record task) of VisualCoreTestSupport; the local wrappers (`isDigest`, `loadManifest`,
// `manifestText`, `manifestProblems`, `digestMismatches`, `shaderMismatches`) are gone, and the parity grids use the
// shared `ParityScene`. Fixtures, pins, PROBE lines and issue texts are unchanged; the alteration body also checks
// the vertex edit against an in-memory pin, and every unpinned shader's PROBE line is printed before its issues.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

@Suite(.serialized) @MainActor struct HarmonicHelixGoldenFrameTests {
    /// The manifest's schema.
    static let schema: Int = GoldenManifest.schema
    /// The manifest's resource name and folder in the test bundle (the shared names).
    static let manifestName: String = RegressionFixtures.goldenManifestName
    static let manifestFolder: String = RegressionFixtures.fixturesFolder
    /// The switch that writes the manifest instead of comparing.
    static let writeGoldensKey: String = RegressionFixtures.writeGoldensKey
    /// The parity tolerance per channel, bytes (2/255).
    static let parityTolerance: Int = 2
    /// The parity classes: printed name, part class and role colour.
    static let parityClasses: [(name: String, partClass: HelixPartClass, role: SIMD3<Double>)] = [
        ("spiral", .spiral, HelixColorRole.spiral(0).linear),
        ("ring", .ring, HelixColorRole.ring.linear),
        ("matte", .matte, HelixColorRole.volume.linear),
    ]
    /// The pinned SHA-256 of each game shader source (UTF-8 bytes), pinned 2026-12-03 from the iOS 27.2 run (T-010).
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "f64c5c38c965e6450204d4bd35ec870d0d5299d559633196c1a7e2e02c40d74b",
        "fragment-spiral": "9622075af02d7e0eaae35fbf9310710860c683848c572f6ce0735b6a0b99560a",
        "fragment-ring": "63bbb2adc20164b9847ddb2ea26cc83f5e751c128919d5aada28091ac42ea747",
        "fragment-matte": "0e54d27523d2e12c81229138bde5d6a481c11160b09eea59df71789fcc927485",
    ]

    // MARK: - Helpers

    /// Whether the manifest is written instead of compared.
    static var writingGoldens: Bool { RegressionFixtures.writingGoldens }

    /// The PNG folder, or nil.
    static var stillsFolder: String? { RegressionFixtures.stillsFolder }

    /// The source path of the manifest (next to this file), for the write switch.
    static func sourceManifestURL(_ file: String = #filePath) -> URL {
        RegressionFixtures.sourceURL(testFile: file, name: manifestName, folder: manifestFolder)
    }

    /// The pinned digests by key, or nil after recording why the manifest is unusable.
    static func pins() -> [String: String]? {
        switch RegressionFixtures.manifestPins(bundle: Bundle.module, name: manifestName, folder: manifestFolder) {
        case .failure(let error):
            Issue.record(Comment(rawValue: RegressionFixtures.manifestIssue(error)))
            return nil
        case .success(let pins):
            return pins
        }
    }

    /// The key and tier of each frame of `frames`, in order (the shared manifest bodies' frame shape).
    static func keyed(_ frames: [HelixGoldenFrame]) -> [(key: String, tier: Int)] {
        var result: [(key: String, tier: Int)] = []
        result.reserveCapacity(frames.count)
        for frame in frames { result.append((key: frame.key, tier: frame.tier)) }
        return result
    }

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: HelixCurriculum) throws -> HelixCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw HarmonicHelixSceneError.steps("missing level \(id)")
    }

    /// The look of `tier` from the standard table's tiers, or nil after recording the missing tier.
    static func look(tier: Int) -> HelixLook? {
        let tiers: [HelixLook] = HelixLookTable.standard.tiers
        guard tier >= 0, tier < tiers.count else {
            Issue.record("the standard look table has no tier \(tier) (\(tiers.count) tiers)")
            return nil
        }
        return tiers[tier]
    }

    /// The lit drawing of `frame`: its level at the witness setting, its spin tick and tier, its tier's look and
    /// the R03-G01-05 camera.
    static func drawing(_ frame: HelixGoldenFrame, curriculum: HelixCurriculum) throws -> HarmonicHelixLitDrawing? {
        let entry: HelixCurriculumEntry = try entry(frame.level, in: curriculum)
        guard let look = look(tier: frame.tier) else { return nil }
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                                spinTick: frame.spin,
                                                                                tier: frame.tier)
        let camera: OrbitCamera = HelixSceneFraming.camera(snapshot)
        return HarmonicHelixLitDrawing(snapshot: snapshot, look: look, camera: camera)
    }

    // MARK: - T-R03G0109-009: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [HelixGoldenFrame] = HelixGolden.frames
        #expect(frames.count == 21, "the golden set has \(frames.count) frames, not 21")
        var wanted: Set<String> = []
        for frame in frames { wanted.insert(frame.key) }
        let issues: [String] = GoldenManifest.namingProblems(
            wanted: wanted, writing: Self.writingGoldens,
            manifest: { () -> Result<[String: Any], GoldenManifestError> in
                RegressionFixtures.manifest(bundle: Bundle.module, name: Self.manifestName,
                                            folder: Self.manifestFolder)
            })
        for issue in issues { Issue.record(Comment(rawValue: issue)) }
    }

    // MARK: - T-R03G0109-009: the 21 frames (counterexample 1)

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let frames: [HelixGoldenFrame] = HelixGolden.frames
        let writing: Bool = Self.writingGoldens
        let folder: String? = Self.stillsFolder
        let pinned: [String: String]? = writing ? [:] : Self.pins()
        guard let pinned else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { GoldenFrameShot(key: $0.key, tier: $0.tier, size: $0.size) }, stills: folder,
            scene: { (frame: HelixGoldenFrame) throws -> HarmonicHelixLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { $0.gpuParts }, fallbackReason: { $0.fallbackReason },
            probe: { frame, _, digest in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) sha256=\(digest)"
            })
        let digests: [String: String] = result.digests
        for problem in result.problems { Issue.record(Comment(rawValue: problem)) }
        let tail: [String] = try GoldenManifest.checkOrWrite(digests: digests, frames: Self.keyed(frames),
                                                             pins: pinned, fixture: Self.sourceManifestURL(),
                                                             writing: writing)
        for issue in tail { Issue.record(Comment(rawValue: issue)) }
    }

    // MARK: - T-R03G0109-009: the 12 parity grids (A5)

    @Test func parityGridsMatchTheTwinAtEveryTier() throws {
        let tiers: Int = HelixLookTable.standard.tiers.count
        #expect(tiers == 4, "the standard look table has \(tiers) tiers, not 4")
        let grid: Int = HarmonicHelixLookParityTests.grid
        for tier in 0..<tiers {
            guard let look = Self.look(tier: tier) else { continue }
            for parityClass in Self.parityClasses {
                let name: String = "\(parityClass.name) t\(tier)"
                let parityCase: HarmonicHelixLookParityTests.ParityCase = HarmonicHelixLookParityTests.ParityCase(
                    name: name, partClass: parityClass.partClass, role: parityClass.role, tier: tier)
                let scene: ParityScene = HarmonicHelixLookParityTests.scene(
                    fragment: HarmonicHelixLookParityTests.fragment(parityCase),
                    name: "hh-golden-parity-\(parityClass.name)-t\(tier).frag", look: look)
                let (pixels, w, h) = try HarmonicHelixLookParityTests.render(scene, name: name)
                let covered: Bool = ParityGrid.covers(pixels: pixels, width: w, height: h, grid: grid)
                #expect(covered, "\(name): \(w) × \(h) pixels, \(pixels.count) bytes")
                guard covered else { continue }
                let table: [SIMD3<Int>] = HarmonicHelixLookParityTests.expectedTable(parityCase, look: look)
                let (worst, cells): (worst: Int, cells: Int) = ParityGrid.worstError(
                    pixels: pixels, width: w, height: h, grid: grid, expected: table)
                print("PROBE golden-parity \(parityClass.name) t\(tier) \(worst)")
                #expect(cells == grid * grid, "\(name): every cell is compared")
                #expect(worst <= Self.parityTolerance, "\(name): max error \(worst)/255")
            }
        }
    }

    // MARK: - T-R03G0109-009: the four shader sources (A3)

    @Test func shaderSourcesMatchTheirPins() throws {
        var sources: [(name: String, text: String)] = [("vertex", HarmonicHelixShaders.vertex)]
        let classes: [(name: String, partClass: HelixPartClass)] = [
            ("fragment-spiral", .spiral), ("fragment-ring", .ring), ("fragment-matte", .matte),
        ]
        for item in classes {
            do {
                let text: String = try HarmonicHelixShaders.expandedFragment(partClass: item.partClass)
                sources.append((item.name, text))
            } catch {
                Issue.record("\(item.name): the fragment does not expand: \(error)")
            }
        }
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        for issue in ShaderSourcePins.check(sources, pins: Self.pinnedShaderDigests,
                                            probe: ShaderSourcePins.digestProbe) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0109-023: the golden-frame, shader and manifest alteration kinds (FR-003, SC-002)

    @Test func goldenAlterationsAreNamed() throws {
        guard let pins = Self.pins() else {
            Issue.record("golden manifest unreadable")
            return
        }
        // The missing key is the first frame's (hh-001-t0); counterexample 1: an altered hero digest names
        // `hero tier 0` and nothing else; a vertex edit names the shader before any frame is compared.
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: Self.keyed(HelixGolden.frames), pins: pins, extraKey: "hh-099-t0", heroKey: HelixGolden.heroKey,
            shader: (name: "vertex", text: HarmonicHelixShaders.vertex), shaderPins: Self.pinnedShaderDigests,
            recordTask: nil)
        for failure in failures { Issue.record(Comment(rawValue: failure)) }
    }
}
#endif
