// RenderMemoryCycle — feature R03-G02-09 T-R03G0209-005 (shared regression lift; contracts/regression.md). The
// open-draw-warn-close cycle of a game's memory regression, lifted from Harmonic Helix's `cycle` and `draw`
// (Packages/ExperiencesRound03/HarmonicHelix/ExperienceTests/HarmonicHelixMemoryTests.swift, R03-G01-09) so every
// game runs the same steps and reports the same messages: a host of its own for the scene, `framesBeforeWarning`
// offscreen frames at time 0, `UIApplication.didReceiveMemoryWarningNotification`, one frame (the rebuild), close.
// Also the PNG writer of the golden-frame suites (Helix's `writeStill`). No clock, no random source, no sleep.
import Foundation
import UIKit

/// One open-draw-warn-close cycle of a scene, checked as Harmonic Helix's memory suite checks it (R03-G02-09).
@MainActor
public enum RenderMemoryCycle {
    /// Runs one cycle of `scene` and returns the failed checks as messages, in check order (empty when all hold).
    ///
    /// Steps: `RenderHost(scene:)`; `framesBeforeWarning` frames of `renderOffscreen` at `size` × `size`, time 0;
    /// `gpuParts() > 0`; the memory warning posted on `NotificationCenter.default`; `gpuParts() == 0`; one frame;
    /// `gpuParts() > 0`; `lastError == nil`; `destroy()`; `gpuParts() == 0`; `resources.stats.leaked == 0`.
    /// The messages are byte-equal to Helix's: "<label>: no GPU part after N frames", "<label>: K GPU parts after
    /// the memory warning", "<label>: the frame after the warning did not rebuild", "<label>: Optional(<error>)"
    /// (Helix prints `String(describing: host.lastError)`), "<label>: K GPU parts after close" and
    /// "<label>: leaked GPU objects". `gpuParts` reads the scene's live GPU parts and is called once per check.
    /// The scene must release its parts on the memory warning and in `teardown`, as Helix's drawings do.
    ///
    /// Throws what `RenderHost(scene:)` or `renderOffscreen` throws; the host is destroyed before a frame error is
    /// rethrown. Cost: `framesBeforeWarning + 1` offscreen frames plus one host's creation and teardown, main
    /// thread. Deterministic for a deterministic scene (frame time is always 0).
    public static func run(scene: RenderScene, gpuParts: () -> Int, framesBeforeWarning: Int, size: Int,
                           label: String) throws -> [String] {
        var failures: [String] = []
        let host: RenderHost = try RenderHost(scene: scene)
        do {
            try draw(host, frames: framesBeforeWarning, size: size)
        } catch {
            host.destroy()
            throw error
        }
        if gpuParts() <= 0 {
            failures.append("\(label): no GPU part after \(framesBeforeWarning) frames")
        }
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        let afterWarning: Int = gpuParts()
        if afterWarning != 0 {
            failures.append("\(label): \(afterWarning) GPU parts after the memory warning")
        }
        do {
            try draw(host, frames: 1, size: size)
        } catch {
            host.destroy()
            throw error
        }
        if gpuParts() <= 0 {
            failures.append("\(label): the frame after the warning did not rebuild")
        }
        if host.lastError != nil {
            failures.append("\(label): \(String(describing: host.lastError))")
        }
        host.destroy()
        let afterClose: Int = gpuParts()
        if afterClose != 0 {
            failures.append("\(label): \(afterClose) GPU parts after close")
        }
        if host.resources.stats.leaked != 0 {
            failures.append("\(label): leaked GPU objects")
        }
        return failures
    }

    /// Renders `count` offscreen frames of `host`'s scene at `size` × `size`, frame time 0 (Helix's `draw`).
    static func draw(_ host: RenderHost, frames count: Int, size: Int) throws {
        for _ in 0..<count {
            _ = try host.renderOffscreen(width: size, height: size, time: 0)
        }
    }
}

extension StillImageEncoder {
    /// Writes `pngData(image)` to `<folder>/<name>`, creating the folder and its parents (Helix's `writeStill`;
    /// R03-G02-09). `name` is the whole file name, extension included. An existing file is replaced. Throws the
    /// encoder's `OffscreenRenderError` or the file system's error. Cost: one PNG encode and one file write.
    /// Deterministic: equal images give equal bytes.
    public static func writePNG(_ image: StillImage, name: String, folder: String) throws {
        let png: Data = try pngData(image)
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent(name))
    }
}
