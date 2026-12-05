// PuzzleStatusMirror+Fill — feature R03-G05-10 (T-R03G0510-005, research R2 P6, UI part). The status-mirror block
// that the describe step of Ripple Clockwork, Prism Symphony and Harmonic Archipelago held word for word (twelve
// assignments in one order), lifted over the shared `PuzzleExperienceCore` with identical words and values:
//
//   levelNumber  the open level's number (`LevelProgress<Rules>.number(of: levelID)`, 0 when the id names none);
//   levelText    "Level <n> of <levelCount>";
//   movesText    "Moves <moves spent of the shown state> of <budget>";
//   solved       whether the shown state has ended solved (`Game.end(of:) == .solved`);
//   statusText   `PuzzleCoreParts.statusText(sentence:solved:)`;
//   message      the caller's last message;
//   watchText    the core's "Step p of n" while watching, else nil;
//   hasKept      whether the open level has a kept solution;
//   tutorialOn   the tutorial setting;
//   hintLevel    the hint ladder's level;
//   clues        `PuzzleCoreParts.cluesIndex` of the clue setting.
//
// The budget is the game's own level field (the shared `PuzzleGame.Level` has none), so the caller passes it.
// Harmonic Helix is not a `PuzzleExperienceCore` and writes neither `solved` nor `hintLevel`; it keeps its own block.
import VisualCoreExperience
import VisualCoreSimulation

extension PuzzleStatusMirror {
    /// Writes the shared status rows of `core`, in the order the games wrote them (see the file header): the level
    /// number and "Level n of `levelCount`", "Moves m of `budget`", the solved flag, the status line of `sentence`,
    /// `message`, the watching text, the kept flag, the tutorial and clue settings and the hint level.
    ///
    /// - Parameters:
    ///   - core: the core whose shown state (the watched copy while watching) is described.
    ///   - levelCount: the game's level count (the presenter's `levelCount`).
    ///   - budget: the move budget of the shown level (`core.shown.level.budget`).
    ///   - sentence: the shown state's status sentence, nil or "" when it has nothing to report.
    ///   - message: the last refusal or announcement, nil after an accepted action.
    ///
    /// Cost: O(level id length + kept solutions). Deterministic.
    public func fill<Core: PuzzleExperienceCore>(core: Core, levelCount: Int, budget: Int, sentence: String?,
                                                 message: String?) {
        let shown = core.shown
        let number: Int = LevelProgress<Core.Game.Rules>.number(of: core.levelID) ?? 0
        let isSolved: Bool = Core.Game.end(of: shown.state) == .solved
        levelNumber = number
        levelText = "Level \(number) of \(levelCount)"
        movesText = "Moves \(Core.Game.movesSpent(shown.state)) of \(budget)"
        solved = isSolved
        statusText = PuzzleCoreParts.statusText(sentence: sentence, solved: isSolved)
        self.message = message
        watchText = core.watchText
        hasKept = core.keptSolution(level: core.levelID) != nil
        tutorialOn = core.settings.tutorial
        hintLevel = core.hintLevel
        clues = PuzzleCoreParts.cluesIndex(core.settings.clues)
    }
}
