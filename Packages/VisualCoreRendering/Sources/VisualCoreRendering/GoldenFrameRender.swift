// GoldenFrameRender — feature R03-G03-09 T-R03G0309-005 (agent C) (FR-R03G0309-004, 012; research D9;
// contracts/regression.md). The one-host render loop of a game's golden-frame suite, lifted from the loops that
// Harmonic Helix (R03-G01-09) and Ripple Clockwork (R03-G02-09) each carried in `goldenFramesMatchTheirPins`
// (Packages/ExperiencesRound03/*/ExperienceTests/*GoldenFrameTests.swift): the first frame's scene creates the
// `RenderHost`, every later scene replaces the previous one (which must then hold 0 GPU parts), each frame is drawn
// off screen at its size at time 0, the SHA-256 of its RGBA bytes is kept by key, a PNG is written per frame when a
// stills folder is named, and the host is destroyed and checked for leaks. Like `RenderMemoryCycle` it returns the
// failed checks as named messages (the games' issue texts) and imports no test framework; the manifest comparison
// and the manifest writing stay with the caller (`GoldenManifest` of VisualCoreTestSupport).
// Generic over the frame and the scene type: VisualCoreRendering does not depend on VisualCoreExperience (where
// `GoldenFrame` lives), and Helix keeps its own `HelixGoldenFrame`; a frame is described by a `GoldenFrameShot`.
// No clock, no random source, no sleep.
import Foundation
import VisualCoreMath

/// The render-relevant identity of one golden frame: its manifest key, its quality tier and its square size.
///
/// Range: `size` > 0 (pixels, square). Cost: O(1). Deterministic.
public struct GoldenFrameShot: Sendable, Equatable {
    /// The manifest key of the frame, for example "rc-041-t2" or "hero".
    public let key: String
    /// The quality tier the frame is drawn at, 0 … 3.
    public let tier: Int
    /// The width and height of the offscreen frame in pixels.
    public let size: Int

    /// A shot of the given values; values are not checked. Cost: O(1).
    public init(key: String, tier: Int, size: Int) {
        self.key = key
        self.tier = tier
        self.size = size
    }

    /// The label every message of the frame starts with: "<key> tier <tier>" (for example "hero tier 0").
    public var label: String { "\(key) tier \(tier)" }
}

/// What one golden-frame loop produced: the digest of every drawn frame by key and the failed checks in order.
///
/// Cost: O(frames). Deterministic for deterministic scenes.
public struct GoldenFrameRenderResult: Sendable, Equatable {
    /// The lower-case hex SHA-256 (`StableHash.sha256Hex`) of each drawn frame's RGBA bytes, by manifest key.
    public let digests: [String: String]
    /// The failed checks as messages, in check order (empty when every check held); callers record each as an issue.
    public let problems: [String]

    /// A result of the given values. Cost: O(1).
    public init(digests: [String: String], problems: [String]) {
        self.digests = digests
        self.problems = problems
    }
}

/// The one-host golden-frame render loop shared by the round-three games' regression suites (R03-G03-09).
@MainActor
public enum GoldenFrameRender {
    /// Draws every frame of `frames` with one host and returns the digests and the failed checks.
    ///
    /// Per frame, in order: `scene(frame)` (a nil scene skips the frame: no host change, no digest); the first scene
    /// creates `RenderHost(scene:)`, a later one is passed to `replaceScene`, after which the previous scene must hold
    /// 0 `gpuParts` ("<label>: the replaced drawing holds K parts"); `renderOffscreen` at `size` × `size`, time 0;
    /// then the checks "<label>: <fallbackReason>" (when `fallbackReason` gives one), each message of `checks`,
    /// "<label>: no lit part was built" (`gpuParts` ≤ 0), "<label>: Optional(<error>)" (the host's `lastError`,
    /// printed as `String(describing:)`) and "<label>: W × H" (the image is not `size` × `size`); the digest is
    /// stored by key; `probe`, when given, returns a line that is printed; with `stills` set the image is written to
    /// `<stills>/golden-<key>.png`. After the last frame: `destroy()`, "golden frames: leaked GPU objects", "golden
    /// frames: K parts after teardown" (the last scene) and "N of M frames drawn" (digests against `frames`). The
    /// message texts are byte-equal to Helix's and Ripple's `#expect` comments; `<label>` is `GoldenFrameShot.label`.
    ///
    /// Throws what `scene`, `RenderHost(scene:)`, `renderOffscreen` or `StillImageEncoder.writePNG` throws; the host
    /// is destroyed before the error is rethrown (the games' loops left it alive). Cost: one host, one offscreen frame
    /// per drawn frame, one PNG encode and write per frame with `stills`, main thread. Deterministic for
    /// deterministic scenes (frame time is always 0).
    public static func run<Frame, Scene: RenderScene>(
        frames: [Frame], shot: (Frame) -> GoldenFrameShot, stills: String?,
        scene: (Frame) throws -> Scene?, gpuParts: (Scene) -> Int, fallbackReason: (Scene) -> String?,
        checks: ((Frame, Scene) -> [String])? = nil, probe: ((Frame, Scene, String) -> String)? = nil
    ) throws -> GoldenFrameRenderResult {
        var problems: [String] = []
        var digests: [String: String] = [:]
        var host: RenderHost?
        var current: Scene?
        do {
            for frame in frames {
                let info: GoldenFrameShot = shot(frame)
                let label: String = info.label
                guard let drawing = try scene(frame) else { continue }
                if let live = host {
                    live.replaceScene(drawing)
                    if let previous = current {
                        let held: Int = gpuParts(previous)
                        if held != 0 { problems.append("\(label): the replaced drawing holds \(held) parts") }
                    }
                } else {
                    host = try RenderHost(scene: drawing)
                }
                current = drawing
                guard let live = host else { continue }
                let image: StillImage = try live.renderOffscreen(width: info.size, height: info.size, time: 0)
                if let reason = fallbackReason(drawing) { problems.append("\(label): \(reason)") }
                if let checks { problems.append(contentsOf: checks(frame, drawing)) }
                if gpuParts(drawing) <= 0 { problems.append("\(label): no lit part was built") }
                if live.lastError != nil { problems.append("\(label): \(String(describing: live.lastError))") }
                if image.width != info.size || image.height != info.size {
                    problems.append("\(label): \(image.width) × \(image.height)")
                }
                let digest: String = StableHash.sha256Hex(image.rgba)
                digests[info.key] = digest
                if let probe { print(probe(frame, drawing, digest)) }
                if let stills { try StillImageEncoder.writePNG(image, name: "golden-\(info.key).png", folder: stills) }
            }
        } catch {
            host?.destroy()
            throw error
        }
        if let host {
            host.destroy()
            if host.resources.stats.leaked != 0 { problems.append("golden frames: leaked GPU objects") }
        }
        if let current {
            let held: Int = gpuParts(current)
            if held != 0 { problems.append("golden frames: \(held) parts after teardown") }
        }
        if digests.count != frames.count { problems.append("\(digests.count) of \(frames.count) frames drawn") }
        return GoldenFrameRenderResult(digests: digests, problems: problems)
    }
}
