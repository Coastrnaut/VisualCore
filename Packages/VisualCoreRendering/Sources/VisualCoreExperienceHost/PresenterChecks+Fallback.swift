// PresenterChecks+Fallback — feature R03-G06-10 T-R03G0610-004 (agent C) (FR-R03G0610-012; research R2, lift S6;
// contracts/api.md). The forced lit fallback presenter test that Harmonic Archipelago and Color Alchemy Spires
// repeated word for word (`aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe`): after the nudge a lit frame declares
// the game's probes; the lit drawing's build seam (the game's `force`, `failAfterBuildsForTesting` at its build count)
// and `shedCaches()` make the next frame's rebuild fail, so the drawing reports a typed reason, keeps no lit part,
// its unlit fallback draws a non-blank frame with no host error, the presenter declares no probe and the digest is
// kept; play under the fallback still equals a bare engine's; the close is clean. The game keeps its drawing type, its
// seam and its controls; the closure style is that of `FaultChecks.shaderFallbackAndRetry`. Issues go to the kit's
// `record` with the games' texts; no test framework is imported. No sleep, no clock, no random source.
import Foundation
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

extension PresenterChecks {
    /// `aForcedLitFallbackKeepsTheDigestAndDeclaresNoProbe`: opens a shell, sends `nudge(shell)` (label
    /// "fallback"), draws a non-blank lit frame declaring `probeCount` probes ("the lit frame declares probes") and
    /// reads the digest; requires the presenter's lit drawing (`drawing`, else throws "a lit drawing") with no
    /// fallback reason; then `force(drawing)` arms the build seam and `shedCaches()` releases the parts, so the next
    /// frame's rebuild fails: the drawing reports a typed reason, `gpuParts` is 0, the unlit fallback is non-blank, the
    /// host reports no error, `frameProbes` is empty and the digest is kept. Play goes on: `play(shell, nudge)` is
    /// sent (label "fallback play"), the frame is non-blank, still no probe, and the digest equals a bare engine's
    /// after the nudge and the play. Prints "PROBE presenter-fallback reason=<reason>" once, then closes the shell
    /// (label "fallback").
    ///
    /// Cost: one shell, three small frames and one bare engine with two actions. Deterministic.
    public static func forcedLitFallback<P, Drawing: LitFallbackReporting>(
        _ kit: ExperienceShellKit<P>, nudge: ExperienceShellKit<P>.Nudge, probeCount: Int,
        drawing: (P) -> Drawing?, gpuParts: (Drawing) -> Int, force: (Drawing) -> Void,
        play: @MainActor (ExperienceShell<P>, ExperienceShellKit<P>.Control) throws
            -> ExperienceShellKit<P>.Control) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let nudged: ExperienceShellKit<P>.Control = try nudge(shell)
        kit.send(shell, [nudged], label: "fallback")
        let lit: StillImage = try kit.still(host)
        kit.expect(kit.nonBlank(lit), "the lit frame is blank")
        kit.expect(shell.frameProbes.count == probeCount, "the lit frame declares probes")
        let digest: String = try kit.digest(shell)

        // The next part build fails: the memory warning releases the parts, the next frame rebuilds them.
        guard let made: Drawing = drawing(shell.presenter) else { throw ExperienceShellKitFailure("a lit drawing") }
        kit.expect(made.fallbackReason == nil, "lit before the seam: \(made.fallbackReason ?? "")")
        force(made)
        try shell.shedCaches()
        let fellBack: StillImage = try kit.still(host)
        kit.expect(made.fallbackReason != nil, "a refused build reports a typed reason")
        kit.expect(gpuParts(made) == 0, "no lit part survives the failure")
        kit.expect(kit.nonBlank(fellBack), "the unlit fallback draws the scene")
        kit.expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        kit.expect(shell.frameProbes.isEmpty, "the fallback declares no probe: \(shell.frameProbes.count)")
        kit.expect(try kit.digest(shell) == digest, "the fallback changed the digest")

        // Play goes on under the fallback and still equals the bare core.
        let played: ExperienceShellKit<P>.Control = try play(shell, nudged)
        kit.send(shell, [played], label: "fallback play")
        kit.expect(kit.nonBlank(try kit.still(host)), "the fallback frame after play")
        kit.expect(shell.frameProbes.isEmpty, "still no probe under the fallback")
        let bare: String = try await kit.bareDigest([nudged, played])
        kit.expect(try kit.digest(shell) == bare, "the fallback's play equals the bare core's")
        print("PROBE presenter-fallback reason=\(made.fallbackReason ?? "nil")")
        try kit.close(shell, host, label: "fallback")
    }
}
#endif
