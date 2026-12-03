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
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

@Suite(.serialized) @MainActor struct HarmonicHelixGoldenFrameTests {
    /// The manifest's schema.
    static let schema: Int = 1
    /// The manifest's resource name and folder in the test bundle.
    static let manifestName: String = "golden-frames"
    static let manifestFolder: String = "Fixtures"
    /// The switch that writes the manifest instead of comparing.
    static let writeGoldensKey: String = "VC_WRITE_GOLDENS"
    /// The folder switch of the PNG stills.
    static let writeStillsKey: String = "VC_WRITE_STILLS"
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
    static var writingGoldens: Bool { ProcessInfo.processInfo.environment[writeGoldensKey] == "1" }

    /// The PNG folder, or nil.
    static var stillsFolder: String? {
        guard let folder = ProcessInfo.processInfo.environment[writeStillsKey], !folder.isEmpty else { return nil }
        return folder
    }

    /// The source path of the manifest (next to this file), for the write switch.
    static func sourceManifestURL(_ file: String = #filePath) -> URL {
        URL(fileURLWithPath: file).deletingLastPathComponent()
            .appendingPathComponent(manifestFolder, isDirectory: true)
            .appendingPathComponent(manifestName + ".json")
    }

    /// Whether `text` is 64 lowercase hexadecimal digits.
    static func isDigest(_ text: String) -> Bool {
        guard text.utf8.count == 64 else { return false }
        for byte in text.utf8 {
            let digit: Bool = byte >= 0x30 && byte <= 0x39
            let letter: Bool = byte >= 0x61 && byte <= 0x66
            if !digit && !letter { return false }
        }
        return true
    }

    /// The manifest's frames as raw JSON values from the test bundle, or a named reason.
    static func loadManifest() -> Result<[String: Any], ManifestError> {
        guard let url = Bundle.module.url(forResource: manifestName, withExtension: "json",
                                          subdirectory: manifestFolder) else {
            return .failure(.unreadable("\(manifestFolder)/\(manifestName).json is not in the test bundle"))
        }
        let object: Any
        do {
            let data: Data = try Data(contentsOf: url)
            object = try JSONSerialization.jsonObject(with: data)
        } catch {
            return .failure(.unreadable("unreadable manifest: \(error)"))
        }
        guard let root = object as? [String: Any] else { return .failure(.unreadable("not a JSON object")) }
        guard let schema = root["schema"] as? Int, schema == Self.schema else {
            return .failure(.unreadable("schema \(String(describing: root["schema"])) is not \(Self.schema)"))
        }
        guard let frames = root["frames"] as? [String: Any] else {
            return .failure(.unreadable("no frames object"))
        }
        return .success(frames)
    }

    /// A manifest that cannot be read.
    enum ManifestError: Error, CustomStringConvertible {
        case unreadable(String)
        var description: String {
            switch self {
            case .unreadable(let reason): return reason
            }
        }
    }

    /// The pinned digests by key, or nil after recording why the manifest is unusable.
    static func pins() -> [String: String]? {
        switch loadManifest() {
        case .failure(let error):
            Issue.record("golden manifest: \(error)")
            return nil
        case .success(let frames):
            var pins: [String: String] = [:]
            for (key, value) in frames {
                if let text = value as? String { pins[key] = text }
            }
            return pins
        }
    }

    /// The manifest text: schema 1 and the digests by key, keys sorted, one LF at the end.
    static func manifestText(_ digests: [String: String]) -> String {
        var lines: [String] = []
        for key in digests.keys.sorted() {
            lines.append("    \"\(key)\": \"\(digests[key] ?? "")\"")
        }
        var text: String = "{\n  \"frames\": {\n"
        text += lines.joined(separator: ",\n")
        text += "\n  },\n  \"schema\": \(schema)\n}\n"
        return text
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

    /// Writes `image` as golden-<key>.png to `folder`.
    static func writeStill(_ image: StillImage, key: String, folder: String) throws {
        let png: Data = try StillImageEncoder.pngData(image)
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("golden-\(key).png"))
    }

    // MARK: - T-R03G0109-009: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [HelixGoldenFrame] = HelixGolden.frames
        #expect(frames.count == 21, "the golden set has \(frames.count) frames, not 21")
        if Self.writingGoldens {
            print("PROBE golden-manifest check skipped (\(Self.writeGoldensKey)=1 writes it)")
            return
        }
        let raw: [String: Any]
        switch Self.loadManifest() {
        case .failure(let error):
            Issue.record("golden manifest: \(error)")
            return
        case .success(let value):
            raw = value
        }
        var wanted: Set<String> = []
        for frame in frames { wanted.insert(frame.key) }
        for problem in Self.manifestProblems(raw, wanted: wanted) {
            Issue.record(Comment(rawValue: "golden manifest: " + problem))
        }
        print("PROBE golden-manifest keys=\(raw.count) wanted=\(wanted.count)")
    }

    // MARK: - T-R03G0109-009: the 21 frames (counterexample 1)

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let frames: [HelixGoldenFrame] = HelixGolden.frames
        let writing: Bool = Self.writingGoldens
        let folder: String? = Self.stillsFolder
        let pinned: [String: String]? = writing ? [:] : Self.pins()
        guard let pinned else { return }

        var digests: [String: String] = [:]
        var host: RenderHost?
        var current: HarmonicHelixLitDrawing?
        for frame in frames {
            let label: String = "\(frame.key) tier \(frame.tier)"
            guard let drawing = try Self.drawing(frame, curriculum: curriculum) else { continue }
            if let host {
                host.replaceScene(drawing)
                if let previous = current {
                    #expect(previous.gpuParts == 0, "\(label): the replaced drawing holds \(previous.gpuParts) parts")
                }
            } else {
                host = try RenderHost(scene: drawing)
            }
            current = drawing
            guard let live = host else { continue }
            let image: StillImage = try live.renderOffscreen(width: frame.size, height: frame.size, time: 0)
            #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
            #expect(drawing.gpuParts > 0, "\(label): no lit part was built")
            #expect(live.lastError == nil, "\(label): \(String(describing: live.lastError))")
            #expect(image.width == frame.size && image.height == frame.size,
                    "\(label): \(image.width) × \(image.height)")
            let digest: String = StableHash.sha256Hex(image.rgba)
            digests[frame.key] = digest
            print("PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) sha256=\(digest)")
            if let folder { try Self.writeStill(image, key: frame.key, folder: folder) }
        }
        if !writing {
            for mismatch in Self.digestMismatches(frames: frames, digests: digests, pins: pinned) {
                Issue.record(Comment(rawValue: mismatch))
            }
        }
        if let host {
            host.destroy()
            #expect(host.resources.stats.leaked == 0, "golden frames: leaked GPU objects")
        }
        if let current {
            #expect(current.gpuParts == 0, "golden frames: \(current.gpuParts) parts after teardown")
        }
        #expect(digests.count == frames.count, "\(digests.count) of \(frames.count) frames drawn")

        if writing {
            let url: URL = Self.sourceManifestURL()
            let text: String = Self.manifestText(digests)
            try Data(text.utf8).write(to: url, options: .atomic)
            print("PROBE golden-manifest written frames=\(digests.count) path=\(url.path)")
            let note: String = "golden manifest regenerated (\(Self.writeGoldensKey)=1); commit it and rerun "
                + "without the switch"
            Issue.record(Comment(rawValue: note))
        }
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
                let scene: HarmonicHelixLookParityScene = HarmonicHelixLookParityScene(
                    fragment: HarmonicHelixLookParityTests.fragment(parityCase),
                    name: "hh-golden-parity-\(parityClass.name)-t\(tier).frag", look: look)
                let (pixels, w, h) = try HarmonicHelixLookParityTests.render(scene, name: name)
                let covered: Bool = w * h >= grid * grid && pixels.count == w * h * 4
                #expect(covered, "\(name): \(w) × \(h) pixels, \(pixels.count) bytes")
                guard covered else { continue }
                let table: [SIMD3<Int>] = HarmonicHelixLookParityTests.expectedTable(parityCase, look: look)
                var worst: Int = 0
                var cellsSeen: Set<Int> = []
                for y in 0..<h {
                    let cy: Int = Int(((Double(y) + 0.5) * Double(grid) / Double(h)).rounded(.down))
                    for x in 0..<w {
                        let cx: Int = Int(((Double(x) + 0.5) * Double(grid) / Double(w)).rounded(.down))
                        let cell: Int = cy * grid + cx
                        cellsSeen.insert(cell)
                        let want: SIMD3<Int> = table[cell]
                        let i: Int = (y * w + x) * 4
                        for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want[c])) }
                    }
                }
                print("PROBE golden-parity \(parityClass.name) t\(tier) \(worst)")
                #expect(cellsSeen.count == grid * grid, "\(name): every cell is compared")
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
        for source in sources where (Self.pinnedShaderDigests[source.name] ?? "RECORD") == "RECORD" {
            let digest: String = StableHash.sha256Hex([UInt8](source.text.utf8))
            print("PROBE shader-digest \(source.name) \(digest)")
            Issue.record("shader \(source.name) not pinned yet; record this value: \(digest)")
        }
        for mismatch in Self.shaderMismatches(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: mismatch))
        }
    }

    // MARK: - T-R03G0109-023: the golden-frame, shader and manifest alteration kinds (FR-003, SC-002)

    /// The problems of a manifest's frames object against the wanted keys, sorted: "missing key <k>", "extra key <k>",
    /// "malformed key <k> (…)" (a value that is not 64 lowercase hex characters).
    static func manifestProblems(_ raw: [String: Any], wanted: Set<String>) -> [String] {
        var problems: [String] = []
        for key in wanted.sorted() where raw[key] == nil {
            problems.append("missing key \(key)")
        }
        for key in raw.keys.sorted() where !wanted.contains(key) {
            problems.append("extra key \(key)")
        }
        for key in raw.keys.sorted() where wanted.contains(key) {
            let text: String? = raw[key] as? String
            if text == nil || !isDigest(text ?? "") {
                problems.append("malformed key \(key) (\(String(describing: raw[key])))")
            }
        }
        return problems
    }

    /// Each frame whose drawn digest differs from its pin, or has no pin, named "<key> tier <t>: …", in frame order.
    static func digestMismatches(frames: [HelixGoldenFrame], digests: [String: String],
                                 pins: [String: String]) -> [String] {
        var mismatches: [String] = []
        for frame in frames {
            let label: String = "\(frame.key) tier \(frame.tier)"
            guard let digest = digests[frame.key] else { continue }
            if let pin = pins[frame.key] {
                if digest != pin { mismatches.append("\(label): sha256 \(digest), pinned \(pin)") }
            } else {
                mismatches.append("\(label): no pin in the golden manifest")
            }
        }
        return mismatches
    }

    /// Each pinned shader source whose SHA-256 differs from its pin, named "shader <name>: …" ("RECORD" pins skipped).
    static func shaderMismatches(_ sources: [(name: String, text: String)], pins: [String: String]) -> [String] {
        var mismatches: [String] = []
        for source in sources {
            let digest: String = StableHash.sha256Hex([UInt8](source.text.utf8))
            let pin: String = pins[source.name] ?? "RECORD"
            if pin != "RECORD" && digest != pin {
                mismatches.append("shader \(source.name): sha256 \(digest), pinned \(pin)")
            }
        }
        return mismatches
    }

    @Test func goldenAlterationsAreNamed() throws {
        guard let pins = Self.pins() else {
            Issue.record("golden manifest unreadable")
            return
        }
        let frames: [HelixGoldenFrame] = HelixGolden.frames
        var wanted: Set<String> = []
        for frame in frames { wanted.insert(frame.key) }
        var raw: [String: Any] = [:]
        for (key, value) in pins { raw[key] = value }
        #expect(Self.manifestProblems(raw, wanted: wanted).isEmpty)
        #expect(Self.digestMismatches(frames: frames, digests: pins, pins: pins).isEmpty)

        var missing: [String: Any] = raw
        missing["hh-001-t0"] = nil
        #expect(Self.manifestProblems(missing, wanted: wanted) == ["missing key hh-001-t0"])
        var extra: [String: Any] = raw
        extra["hh-099-t0"] = pins["hero"] ?? ""
        #expect(Self.manifestProblems(extra, wanted: wanted) == ["extra key hh-099-t0"])
        var malformed: [String: Any] = raw
        malformed["hero"] = "not-a-digest"
        let malformedProblems: [String] = Self.manifestProblems(malformed, wanted: wanted)
        #expect(malformedProblems.count == 1 && (malformedProblems.first ?? "").hasPrefix("malformed key hero"))

        // Counterexample 1: an altered hero digest names `hero tier 0` and nothing else.
        var drawn: [String: String] = pins
        let hero: String = pins[HelixGolden.heroKey] ?? ""
        drawn[HelixGolden.heroKey] = String(hero.reversed())
        let mismatches: [String] = Self.digestMismatches(frames: frames, digests: drawn, pins: pins)
        #expect(mismatches.count == 1 && (mismatches.first ?? "").hasPrefix("hero tier 0:"), "\(mismatches)")

        // A shader edit names the shader before any frame is compared.
        let vertex: String = HarmonicHelixShaders.vertex
        #expect(Self.shaderMismatches([("vertex", vertex)], pins: Self.pinnedShaderDigests).isEmpty)
        let edited: [String] = Self.shaderMismatches([("vertex", vertex + "\n// edited\n")],
                                                     pins: Self.pinnedShaderDigests)
        #expect(edited.count == 1 && (edited.first ?? "").hasPrefix("shader vertex:"), "\(edited)")
        print("PROBE golden-alterations missing extra malformed frame shader: named")
    }
}
#endif
