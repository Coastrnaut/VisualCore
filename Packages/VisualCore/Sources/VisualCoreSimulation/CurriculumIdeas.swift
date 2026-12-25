// CurriculumIdeas — feature R03-G11-03 T-R03G1103-005 (US5; contracts/curriculum-ideas.md). Two game-free checks the
// curriculum compilers shared. The idea gate (every idea a level uses is introduced in its band or earlier) was copied
// in Color Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase Prism, Polar Waveglass and Standing Wave Garden;
// the twin search (the first setting other than the target with the same observable key) is lifted from Standing Wave
// Garden's compiler. The caller's closures hold every game type, so the checks know nothing of levels, ideas or
// settings. Neither draws a random value, so a game that forwards to them keeps its compiled curriculum byte for byte.

/// The game-free idea gate and twin search the curriculum compilers shared. A namespace; no state.
public enum CurriculumIdeas {
    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    ///
    /// Iterates `ideas` and returns false at the first idea with `introduction(idea) > band`; true otherwise, the
    /// empty set included. The answer does not depend on the set's iteration order (only how many `introduction`
    /// calls are made does).
    ///
    /// Range: any set; `band` any `Int` (a band below every introduction refuses every non-empty set).
    /// Deterministic: draws no random value; the result depends only on the arguments and the closure's answers.
    /// Cost: at most `ideas.count` calls of `introduction`, O(|ideas|).
    /// - Parameters:
    ///   - ideas: The ideas a level uses.
    ///   - band: The band the level is compiled into.
    ///   - introduction: The band in which the game introduces an idea.
    /// - Returns: True when no idea is introduced after `band`.
    public static func isTaught<Idea: Hashable>(_ ideas: Set<Idea>, band: Int,
                                                introduction: (Idea) -> Int) -> Bool {
        for idea in ideas where introduction(idea) > band { return false }
        return true
    }

    /// The first setting of `settings` other than `target` whose key equals the target's, or nil.
    ///
    /// Computes `key(target)` once, then walks `settings` in sequence order: a setting equal to `target` is skipped
    /// without calling `key`; the first other setting whose key equals the target's is returned; nil when the
    /// sequence ends.
    ///
    /// Range: any finite sequence, empty included (nil); `target` need not occur in it, and may occur several times.
    /// Deterministic: draws no random value; the result depends only on the arguments, the sequence order and the
    /// closure's answers. Cost: one `key` call for the target plus at most one per setting not equal to it, and one
    /// equality test per setting, O(n); the walk stops at the first twin.
    /// - Parameters:
    ///   - settings: The candidate settings in the game's order (for example odometer order).
    ///   - target: The setting whose twin is sought.
    ///   - key: What the player observes of a setting; two settings with equal keys cannot be told apart.
    /// - Returns: The first twin of `target`, or nil when it has none.
    public static func firstTwin<Setting: Equatable, Key: Equatable>(_ settings: some Sequence<Setting>,
                                                                    target: Setting,
                                                                    key: (Setting) -> Key) -> Setting? {
        let wanted: Key = key(target)
        for setting in settings where setting != target && key(setting) == wanted { return setting }
        return nil
    }
}
