// PuzzleStatusMirror.swift — feature R03-G04-10 (T-R03G0410-005, research R2 L9/L10). The status a round-three
// puzzle's control panel shows: level, moves, status line, watching position, message, tutorial and clue settings,
// hint level and the spoken summary. Lifted from the mirrors of Harmonic Helix, Ripple Clockwork and Prism Symphony,
// which each declared these fields word for word (owner ruling of 2026-12-03: maximal reuse). A game keeps its own
// object rows (dials, selectors, prisms …) in its own mirror and holds one of these by composition.
import Observation
import SwiftUI

/// What a puzzle panel's shared rows show: the latest state the presenter described.
///
/// The presenter writes it after every change; ``PuzzlePanelScaffold`` reads it. A game's own mirror holds one as
/// `status` next to its object rows. Cost: O(1) per field.
@MainActor
@Observable
public final class PuzzleStatusMirror {
    /// The open level's number, 1 … level count.
    public var levelNumber: Int = 1
    /// "Level n of N".
    public var levelText: String = ""
    /// "Moves m of b".
    public var movesText: String = ""
    /// The status line of the shown play ("Playing" while it has nothing to report).
    public var statusText: String = ""
    /// Whether the shown play is solved (false for a game that does not report it).
    public var solved: Bool = false
    /// The last refusal or announcement in words, nil after an accepted action.
    public var message: String?
    /// "Step p of n" while watching, else nil.
    public var watchText: String?
    /// Whether the open level has a kept solution to watch.
    public var hasKept: Bool = false
    /// Whether the tutorial is on.
    public var tutorialOn: Bool = true
    /// The clue setting: 0 system, 1 on, 2 off.
    public var clues: Int = 0
    /// The hint ladder's level, 0 … 3 (0 for a game without hints).
    public var hintLevel: Int = 0
    /// The spoken summary.
    public var summary: String = ""

    /// A mirror with the defaults: level 1, empty texts, no message or watching, tutorial on, clues system.
    public init() {}
}
