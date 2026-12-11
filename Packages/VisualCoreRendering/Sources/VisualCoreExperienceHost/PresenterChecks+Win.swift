// PresenterChecks+Win — feature R03-G08-10 T-R03G0810-006 (agent B) (FR-R03G0810-012; research R2, lift C3; analysis
// A2; contracts/api.md C3). The level-one witness win that Gradient Locksmith (PresenterTests 203–216) and Bessel
// Fountain (PresenterTests 218–233) wrote by hand (`levelOneIsWonByItsCertifiedWitness`): the certified witness of
// level 1 ends with the commit and holds at least one move before it; the game's `win` plays level 1 through the shell;
// the presenter's probe values then read the opening level and solved "true"; the frame after the win is non-blank;
// the close is clean. The witness is read before any shell or host opens, so a throwing witness ends the check with
// nothing to close. Probe values come through a closure (the games pass `<Game>Presenter.probeValues`), so no core
// constraint is needed. The texts are the games' with the game's move phrase put in. Issues go to the kit's `record`;
// no test framework is imported. No sleep, no clock, no random source.
import Foundation
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

extension PresenterChecks {
    /// `levelOneIsWonByItsCertifiedWitness`: reads `witness(1)` first (a throw is rethrown before any shell or host
    /// exists) and records "the witness ends with the commit" unless its last control is `play.commit` and "the
    /// witness <moves>: <count>" unless it has two or more controls (`moves` is the game's phrase, e.g. "turns at
    /// least one wheel"); opens a shell and an off-screen host; plays `win(shell, 1)`; records "level: <v>" unless
    /// `probeValues(core)["level"]` is `openingID` and "solved: <v>" unless `probeValues(core)["solved"]` is "true"
    /// ("none" for a missing value); records "the frame after the win" unless the next still is non-blank; closes
    /// with label "win". Returns the witness, so a game can check more of it (Bessel Fountain's first step).
    ///
    /// Cost: one witness, one shell, the win's actions and two small frames. Deterministic for a given witness and
    /// win.
    @discardableResult
    public static func witnessWin<P>(_ kit: ExperienceShellKit<P>, openingID: String, moves: String,
                                     witness: (Int) throws -> [ExperienceShellKit<P>.Control],
                                     win: ExperienceShellKit<P>.Win,
                                     probeValues: (P.Core) -> [String: String])
        async throws -> [ExperienceShellKit<P>.Control] {
        let controls: [ExperienceShellKit<P>.Control] = try witness(1)
        kit.expect(controls.last?.control == "play.commit", "the witness ends with the commit")
        kit.expect(controls.count >= 2, "the witness \(moves): \(controls.count)")

        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        try win(shell, 1)
        let values: [String: String] = probeValues(try kit.core(shell))
        kit.expect(values["level"] == openingID, "level: \(values["level"] ?? "none")")
        kit.expect(values["solved"] == "true", "solved: \(values["solved"] ?? "none")")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the win")
        try kit.close(shell, host, label: "win")
        return controls
    }
}
#endif
