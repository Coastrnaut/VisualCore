// PresenterChecks+Move — feature R03-G07-10 T-R03G0710-031 (FR-R03G0710-012; converge round 1, the move-and-back
// lift). The control test that Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago wrote by hand
// (`aDialTurnChangesTheDigestAsTheBareCore` and the first half of the other three games' control tests): the opening
// equals a bare engine's; one move through the shell changes the digest to the bare engine's after the same move and
// grows the port's revision by one; the move back through the port is accepted and equals the bare engine's after
// both; optionally the move back changes the digest again (a move is spent); the frame after both is non-blank. The
// games keep their controls and their nouns ("turn", "tune"); the texts are the games' with the noun put in. Issues go
// to the kit's `record`; no test framework is imported. No sleep, no clock, no random source.
import Foundation
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

extension PresenterChecks {
    /// The move-and-back check on an open `shell` drawn by `host` (the games' control tests, which go on with the
    /// same shell afterwards): draws a frame and records "the opening equals the bare core's" unless the digest
    /// equals a bare engine's; sends `move` through the shell (label "handle"); records "an accepted <noun> changes
    /// the digest", "the <noun> equals the bare core's" and "one revision per accepted action" when the digest stays,
    /// differs from the bare engine's after `move` or the port's revision did not grow by exactly one; sends `back`
    /// through the port and records "the port's <noun>: <code>" unless it is accepted; when `spent` is true, records
    /// "the <noun> back changes the digest (a move is spent)" if the digest equals the one after `move`; records "the
    /// port's <noun> equals the bare core's" unless the digest equals a bare engine's after `move` and `back`; and
    /// records "the frame after the <noun>s is blank" unless the next frame is non-blank. Neither opens nor closes.
    ///
    /// Cost: two small frames, three bare engines (zero, one and two actions) and two actions. Deterministic.
    public static func moveAndBack<P>(_ kit: ExperienceShellKit<P>, shell: ExperienceShell<P>, host: RenderHost,
                                      move: ExperienceShellKit<P>.Control, back: ExperienceShellKit<P>.Control,
                                      spent: Bool, noun: String) async throws {
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let bareOpening: String = try await kit.bareDigest([])
        kit.expect(opening == bareOpening, "the opening equals the bare core's")

        let revision: Int = shell.port.revision
        kit.send(shell, [move], label: "handle")
        let moved: String = try kit.digest(shell)
        kit.expect(moved != opening, "an accepted \(noun) changes the digest")
        let bareMoved: String = try await kit.bareDigest([move])
        kit.expect(moved == bareMoved, "the \(noun) equals the bare core's")
        kit.expect(shell.port.revision == revision + 1, "one revision per accepted action")

        kit.step(shell)
        let viaPort: ActionResult = shell.port.send(back.control, back.values)
        kit.expect(viaPort == .accepted, "the port's \(noun): \(viaPort.code)")
        let returned: String = try kit.digest(shell)
        if spent {
            kit.expect(returned != moved, "the \(noun) back changes the digest (a move is spent)")
        }
        let bareReturned: String = try await kit.bareDigest([move, back])
        kit.expect(returned == bareReturned, "the port's \(noun) equals the bare core's")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the \(noun)s is blank")
    }

    /// The whole move-and-back test (Harmonic Helix's `aDialTurnChangesTheDigestAsTheBareCore`): opens a shell, reads
    /// the move and the move back from `moves(shell)` (a game whose move is fixed ignores the shell; one that tunes its
    /// first adjustable part reads the core; a throw ends the check before any host exists), opens an off-screen host,
    /// runs
    /// ``moveAndBack(_:shell:host:move:back:spent:noun:)`` and closes the shell with `label`.
    ///
    /// Cost: one shell, two small frames, three bare engines and two actions. Deterministic.
    public static func moveAndBack<P>(
        _ kit: ExperienceShellKit<P>, spent: Bool, noun: String, label: String,
        moves: @MainActor (ExperienceShell<P>) throws
            -> (move: ExperienceShellKit<P>.Control, back: ExperienceShellKit<P>.Control)) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let pair: (move: ExperienceShellKit<P>.Control, back: ExperienceShellKit<P>.Control) = try moves(shell)
        let host: RenderHost = try kit.offscreenHost(shell)
        try await moveAndBack(kit, shell: shell, host: host, move: pair.move, back: pair.back, spent: spent,
                              noun: noun)
        try kit.close(shell, host, label: label)
    }
}
#endif
