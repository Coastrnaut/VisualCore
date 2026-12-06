// SceneAnnouncements+LevelEnded — feature R03-G06-06 T-R03G0606-006 (agent B; research D8 lift L4; plan §Analysis
// amendments A1; contract specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The level-ended
// text lifted from the five equal copies `levelEndedText(_:)` in the input maps of Prism Symphony, Ripple Clockwork,
// Harmonic Archipelago, Harmonic Helix and Color Alchemy Spires (each: the shared out-of-moves text for a failed
// status, else the shared solved text), so the next game does not copy it. `SceneAnnouncements` itself lives in
// SteppedControls.swift; this extension has its own file so that file keeps one writer. Pure; no clock, no
// randomness, no UIKit.

extension SceneAnnouncements {
    /// The text announced when an action meets an ended level: ``outOfMoves`` when the level failed, else ``solved``.
    ///
    /// Range: one of the two fixed texts. Cost: O(1). Deterministic.
    public static func levelEnded(failed: Bool) -> String {
        failed ? outOfMoves : solved
    }
}
