// GuideTutorialSteps — feature R03-G05-10 T-R03G0510-004 (agent C) (FR-R03G0510-012; research R2 P7; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The tutorial step rule the four round-three
// presenters (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago) wrote in `advanceTutorial`, the
// same four lines with only the move controls and the two level ids changed:
//
//   step 0 → 1   after an accepted move control (HH: dial.turn, dial.set; RC: dial.turn, dial.set, selector.shift;
//                PS: prism.turn, prism.set; HA: the four island.* controls, written as `hasPrefix("island.")`, which
//                names exactly the declared island controls, the only ones an accepted send can carry);
//   step 1 → 2   after an accepted `play.commit` that solved the first level ("hh-001", "rc-001", "ps-001", "ha-001");
//   step 2 → 3   after an accepted `play.commit` that solved the second level (… "-002").
//
// Step 3 → 4 is the acknowledgement (`GuideAcknowledgement`). Integers and strings only; no clock, no UIKit.

/// The tutorial step rule of a round-three presenter (see the file header).
///
/// Cost: O(1). Deterministic.
public enum GuideTutorialSteps {
    /// The step after an accepted `control` at `step`: 1 from 0 when `control` is in `moveControls`; then, for
    /// `play.commit` while `solved`, 2 from 1 on level `first` and 3 from 2 on level `second` (one step at most per
    /// call, as the presenters' sequence of `if`s gives for two different ids). Any other case keeps `step`.
    ///
    /// - Parameters:
    ///   - step: the tutorial step shown now (0 … 4).
    ///   - control: the accepted control.
    ///   - moveControls: the game's play move controls (not undo, redo, restart or commit).
    ///   - solved: whether the open play is solved after the action (read only for `play.commit`).
    ///   - levelID: the open level id after the action.
    ///   - first: the id of the tutorial's first level, for example "ha-001".
    ///   - second: the id of the tutorial's second level, for example "ha-002".
    /// - Returns: the new step.
    ///
    /// Cost: O(1) plus one set lookup. Deterministic.
    public static func advance(step: Int, control: String, moveControls: Set<String>, solved: Bool, levelID: String,
                               first: String, second: String) -> Int {
        var next: Int = step
        if moveControls.contains(control), next == 0 {
            next = 1
        }
        if control == "play.commit", solved {
            if levelID == first, next == 1 { next = 2 }
            if levelID == second, next == 2 { next = 3 }
        }
        return next
    }
}
