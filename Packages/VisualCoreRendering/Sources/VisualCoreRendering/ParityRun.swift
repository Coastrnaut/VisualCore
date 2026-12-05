// ParityRun — feature R03-G05-05 T-R03G0505-035 (agent I) (CLAUDE.md rule 13: maximal logic in shared packages).
// The draw loop every round-three look parity test carried around the shared `ParityScene`
// (Packages/ExperiencesRound03/*/ExperienceTests/*LookParityTests.swift): one `RenderHost` whose view is
// `side` × `side` points, created for the first scene and given each later one with `replaceScene`; one frame per
// scene by `renderOneFrame(present: false)`, then `readPixels` and `pixelSize`; at the end (or when the caller's
// inspection throws) the host is destroyed and its leaked GPU objects counted. The same calls in the same order as the
// copies, so every drawn frame and every `PROBE look-parity` value is unchanged. No clock, no random source.
import Foundation
import UIKit

/// One parity grid drawn by ``ParityRun``: whether the frame was drawn, the scene's and the host's errors, and the
/// RGBA8 pixels (bottom row first) with the surface size in pixels.
///
/// Range: `pixels.count` is `width · height · 4` when the surface exists. Cost: holds one frame. Deterministic for a
/// deterministic scene.
public struct ParityFrame: Sendable {
    /// Whether `renderOneFrame(present: false)` drew the frame.
    public let drawn: Bool
    /// The scene's compile diagnostic (`ParityScene.errorMessage`), nil after a good build.
    public let sceneError: String?
    /// The host's last error after the frame (`RenderHost.lastError`), nil when none.
    public let hostError: RenderHostError?
    /// The RGBA8 pixels, bottom row first (`RenderHost.readPixels()`).
    public let pixels: [UInt8]
    /// The surface width in pixels.
    public let width: Int
    /// The surface height in pixels.
    public let height: Int

    /// A frame of the given parts (``ParityRun`` builds them; public for tests). Cost: O(1).
    public init(drawn: Bool, sceneError: String?, hostError: RenderHostError?, pixels: [UInt8], width: Int,
                height: Int) {
        self.drawn = drawn
        self.sceneError = sceneError
        self.hostError = hostError
        self.pixels = pixels
        self.width = width
        self.height = height
    }

    /// What went wrong with the frame, one entry each: "frame not drawn", the scene error, "host: <error>"; empty for
    /// a good frame. Cost: O(1). Deterministic.
    public var issues: [String] {
        var out: [String] = []
        if !drawn { out.append("frame not drawn") }
        if let sceneError { out.append(sceneError) }
        if let hostError { out.append("host: \(hostError)") }
        return out
    }
}

/// The multi-grid draw of the games' GPU-against-twin parity tests (R03-G05-05 T-R03G0505-035).
///
/// Cost: one host for every scene of a call, one frame and one read-back per scene. Deterministic for deterministic
/// scenes.
@MainActor
public enum ParityRun {
    /// Draws the parity scene of each item on one host and hands every frame to `inspect`, in order; then destroys
    /// the host and returns its leaked GPU objects.
    ///
    /// The host is created for the first item's scene with a `side` × `side` point view (laid out at once); every
    /// later scene replaces the previous one (`replaceScene`). When creating the host or `inspect` throws, the host is
    /// destroyed and the error rethrown.
    ///
    /// - Parameters:
    ///   - items: The grids to draw, for example the parity cases; none draws nothing and returns 0.
    ///   - side: The view's side in points (the games pass their grid, 64).
    ///   - scene: The scene of an item (a new `ParityScene` per item).
    ///   - inspect: Called with each item and its frame, right after the frame is read back.
    /// - Returns: `resources.stats.leaked` of the destroyed host (0 when there were no items). Cost: O(items) frames.
    /// - Throws: An error of `RenderHost.init` or of `inspect`.
    public static func draw<Item>(_ items: [Item], side: Int, scene: (Item) -> ParityScene,
                                  inspect: (Item, ParityFrame) throws -> Void) throws -> Int {
        var host: RenderHost?
        do {
            for item in items {
                let parityScene: ParityScene = scene(item)
                let live: RenderHost
                if let existing = host {
                    existing.replaceScene(parityScene)
                    live = existing
                } else {
                    let created: RenderHost = try RenderHost(scene: parityScene)
                    created.view.frame = CGRect(x: 0, y: 0, width: side, height: side)
                    created.view.layoutIfNeeded()
                    host = created
                    live = created
                }
                let drawn: Bool = live.renderOneFrame(present: false)
                let sceneError: String? = parityScene.errorMessage
                let hostError: RenderHostError? = live.lastError
                let pixels: [UInt8] = live.readPixels()
                let size: (width: Int, height: Int) = live.pixelSize
                try inspect(item, ParityFrame(drawn: drawn, sceneError: sceneError, hostError: hostError,
                                              pixels: pixels, width: size.width, height: size.height))
            }
        } catch {
            host?.destroy()
            throw error
        }
        guard let host else { return 0 }
        host.destroy()
        return host.resources.stats.leaked
    }
}
