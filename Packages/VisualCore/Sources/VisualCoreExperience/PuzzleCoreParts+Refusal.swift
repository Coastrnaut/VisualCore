// PuzzleCoreParts+Refusal — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q5, Q6;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). The refusal pieces of a round-three
// puzzle presenter, lifted with identical words and values (game types replaced by the core's):
//
//   refused copy        Q5, `rejection(_:move:source:)` of Ripple Clockwork, Prism Symphony, Harmonic Archipelago and
//                       Color Alchemy Spires: only a rule refusal whose code starts "<Game.Codes prefix>." while a
//                       core is held and not watching is explained; the core's play is copied, the move applied to
//                       the copy, and a failure's typed refusal handed to the game's interaction (`answer`);
//   truncating index    Q6, the private `index(_:limit:)` of Harmonic Archipelago and Color Alchemy Spires: a value
//                       that is present, finite and of magnitude at most `limit` (1,000,000 by default) as
//                       `Int(value)` (truncated toward zero, so 2.7 gives 2 and −2.7 gives −2), else nil; it never
//                       traps;
//   presenter refusal   Q6, `refusalText(_:control:values:explainPlayRefusal:)` of the same two: nil for an accepted
//                       result; "not possible" for a refusal that is not a rule's; the shared non-play words of
//                       `refusalText(code:codes:notPossible:lockedText:)` (locked: the progress' words for the level
//                       number of the first value through the truncating index); "not possible" for a control outside
//                       the play prefixes; nil when the play refusal is not to be explained (an interaction's action);
//                       else the game's play words, nil without a core.
//
// Since R03-G07-10 (T-R03G0710-029) Ripple Clockwork and Prism Symphony use `presenterRefusal` too; their former
// `Int(value)` on any finite value differed only past the index limit of 1,000,000, where it could trap.
// Strings, integers and booleans only; no clock, no random source, no UIKit.
import VisualCoreSimulation

extension PuzzleCoreParts {
    /// The default magnitude limit of ``index(_:limit:)``: 1,000,000.
    ///
    /// Cost: O(1). Deterministic.
    public static let indexLimit: Double = 1_000_000

    /// The whole part of `value` (`Int(value)`, truncated toward zero) when it is present, finite and of magnitude at
    /// most `limit`; else nil. Never traps for a `limit` within `Int`'s range.
    ///
    /// Cost: O(1). Deterministic.
    public static func index(_ value: Double?, limit: Double = PuzzleCoreParts.indexLimit) -> Int? {
        guard let value, value.isFinite, abs(value) <= limit else { return nil }
        return Int(value)
    }

    /// The game's explanation of a refused play move, from a copy of the core's play.
    ///
    /// Nil unless `result` is a rule refusal whose code starts with `Core.Game.Codes.codePrefix` and a dot, `core` is
    /// present and not watching, and `apply` on a copy of `core.play` fails; then `answer` of the failure and the core.
    ///
    /// - Parameters:
    ///   - result: the port's answer to the move.
    ///   - core: the presenter's latest core, if any.
    ///   - apply: applies the move to the copied play (the game's `play.apply(move)`).
    ///   - answer: the interaction's words for the typed refusal (the game's `interaction?.rejected(…)`).
    /// - Returns: `answer`'s output, or nil.
    ///
    /// Cost: O(play copy) plus `apply` and `answer`. Deterministic.
    public static func refusedCopy<Core: PuzzleExperienceCore, Success, Refusal: Error, Output>(
        _ result: ActionResult, core: Core?, apply: (inout Core.Game.Play) -> Result<Success, Refusal>,
        answer: (Refusal, Core) -> Output?) -> Output? {
        guard case .rejected(.rule(let code)) = result, let core, core.watchState == nil,
              code.hasPrefix(Core.Game.Codes.codePrefix + ".") else { return nil }
        var copy: Core.Game.Play = core.play
        guard case .failure(let refused) = apply(&copy) else { return nil }
        return answer(refused, core)
    }

    /// The words of a refusal that the play's own feedback does not cover (Harmonic Archipelago's and Color Alchemy
    /// Spires' `refusalText`).
    ///
    /// In order: nil for an accepted `result`; `notPossible` for a refusal that is not a rule's; the shared non-play
    /// words of ``refusalText(code:codes:notPossible:lockedText:)`` under `Core.Game.Codes` (locked: the words of
    /// `core.progress.open` for level ``index(_:limit:)`` of the first value, else "That level is locked.");
    /// `notPossible` when `control` starts with none of `playPrefixes`; nil when not `explainPlayRefusal`; nil
    /// without a core; else `playText` of the code and the core.
    ///
    /// - Parameters:
    ///   - result: the port's answer.
    ///   - control: the control sent.
    ///   - values: the values sent.
    ///   - core: the presenter's latest core, if any.
    ///   - playPrefixes: the prefixes of the play controls, for example ["island.", "play."].
    ///   - explainPlayRefusal: whether a play rule's refusal is put in words here (false for an interaction's action,
    ///     which the interaction's feedback explains).
    ///   - notPossible: the game's "not possible" words.
    ///   - playText: the game's words of a play rule refusal code on a core.
    /// - Returns: the words, or nil.
    ///
    /// Cost: O(code length + prefixes) plus the progress check and `playText`. Deterministic.
    public static func presenterRefusal<Core: PuzzleExperienceCore>(
        _ result: ActionResult, control: String, values: [Double], core: Core?, playPrefixes: [String],
        explainPlayRefusal: Bool, notPossible: String, playText: (_ code: String, _ core: Core) -> String) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return notPossible }
        let shared: String? = refusalText(
            code: code, codes: Core.Game.Codes.self, notPossible: notPossible,
            lockedText: { () -> String? in
                guard let core, let number = index(values.first),
                      case .failure(let refusal) = core.progress.open(Core.levelID(of: number)) else { return nil }
                return refusal.text
            })
        if let shared { return shared }
        guard playPrefixes.contains(where: { (prefix: String) -> Bool in control.hasPrefix(prefix) }) else {
            return notPossible
        }
        guard explainPlayRefusal else { return nil }
        return core.map { (held: Core) -> String in playText(code, held) }
    }
}
