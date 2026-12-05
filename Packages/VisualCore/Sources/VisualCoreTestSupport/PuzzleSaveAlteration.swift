// PuzzleSaveAlteration.swift — feature R03-G05-09 (agent H) (research D9 M3): the save alterations of the
// round-three level puzzles' Scene tests, lifted from Harmonic Archipelago's, Prism Symphony's and Ripple Clockwork's
// golden tests so Color Alchemy Spires does not write a fourth copy:
//   refusal(_:catalog:as:)       the strict decode's refusal of a payload, or nil (identical in every game);
//   flippedByteProblems(…)       one save decodes as built and refuses bit 0 flipped at the first byte, the first
//                                key's opening quote (and, as Prism does, the byte after it) and the last byte as
//                                `damaged`;
//   keptProblems(…)              one kept solution altered by the game's own recipe ("alter one action") is refused
//                                strictly as `badSolution(<level>)` and dropped alone by the reconciling decode, the
//                                level staying solved;
//   alteringLast(_:using:)       the recipe of Archipelago and Ripple: the last action the game's transform changes.
// Test-only (rule R5). No Testing import: a helper returns its problems and the caller records each one. Every check
// of the copies is kept; the texts name the save and the byte as the copies did. No clock, no random source, no file
// access.
import Foundation
import VisualCoreExperience
import VisualCoreSimulation

/// The save alterations shared by the round-three level puzzles' Scene tests (see the file header). Static
/// functions; deterministic for equal inputs.
public enum PuzzleSaveAlteration {
    /// The strict decode's refusal of `data` against `catalog`, or nil when it decodes; `as` names the game's save
    /// type (for example `HarmonicArchipelagoSave.self`). Cost: as `PuzzleSave.decode(_:catalog:)`.
    public static func refusal<Game: PuzzleGame>(_ data: Data, catalog: Game.Catalog,
                                                 as save: PuzzleSave<Game>.Type) -> PuzzleSaveRefusal<Game.Codes>? {
        do throws(PuzzleSaveRefusal<Game.Codes>) {
            _ = try PuzzleSave<Game>.decode(data, catalog: catalog)
            return nil
        } catch {
            return error
        }
    }

    /// The byte positions flipped in a save: 0, the first key's opening quote `quote`, with `insideFirstKey` also
    /// `quote + 1` (Prism Symphony's extra position), and the last byte. Cost: O(1).
    public static func flipPositions(quote: Int, count: Int, insideFirstKey: Bool) -> [Int] {
        insideFirstKey ? [0, quote, quote + 1, count - 1] : [0, quote, count - 1]
    }

    /// The problems of the flipped-byte alteration of one saved state, in the copies' order: "<name>: a save" (2
    /// bytes or fewer), "<name>: decodes as built" (the strict decode refuses `data`), "<name>: no key in the save"
    /// (no `"`, or with `insideFirstKey` no byte after it; nothing more is checked), then per flipped position p
    /// (`flipPositions`): "<name> byte <p>: unchanged", "<name> byte <p>: <refusal or nil>" when the refusal is not
    /// `damaged` and "<name> byte <p>: code" when its code is not "<prefix>.save.damaged". Empty when the save
    /// passes. Cost: one strict decode per position plus one.
    public static func flippedByteProblems<Game: PuzzleGame>(_ data: Data, name: String, catalog: Game.Catalog,
                                                             as save: PuzzleSave<Game>.Type,
                                                             insideFirstKey: Bool = false) -> [String] {
        var problems: [String] = []
        if data.count <= 2 { problems.append("\(name): a save") }
        if refusal(data, catalog: catalog, as: save) != nil { problems.append("\(name): decodes as built") }
        guard let quote = RegressionFixtures.firstQuote(data), !insideFirstKey || quote + 1 < data.count else {
            problems.append("\(name): no key in the save")
            return problems
        }
        let damagedCode: String = PuzzleSaveRefusal<Game.Codes>.damaged.code
        for position in flipPositions(quote: quote, count: data.count, insideFirstKey: insideFirstKey) {
            let damaged: Data = RegressionFixtures.flipped(data, at: position)
            if damaged == data { problems.append("\(name) byte \(position): unchanged") }
            let refused: PuzzleSaveRefusal<Game.Codes>? = refusal(damaged, catalog: catalog, as: save)
            if refused != .damaged { problems.append("\(name) byte \(position): \(String(describing: refused))") }
            if refused?.code != damagedCode { problems.append("\(name) byte \(position): code") }
        }
        return problems
    }

    /// `solution` with its last action that `transform` changes replaced by the changed one (Harmonic Archipelago's
    /// reversed tune, Ripple Clockwork's moved turn or set), or nil when `transform` changes none. Cost: O(actions).
    public static func alteringLast<Action: TraceableAction>(_ solution: KeptSolution<Action>,
                                                              using transform: (Action) -> Action?)
        -> KeptSolution<Action>? {
        var actions: [Action] = solution.actions
        var index: Int = actions.count - 1
        while index >= 0 {
            if let replacement = transform(actions[index]) {
                actions[index] = replacement
                return KeptSolution<Action>(level: solution.level, actions: actions, moves: solution.moves)
            }
            index -= 1
        }
        return nil
    }

    /// The problems of the kept-solution alteration, in the copies' order. `save` is the named state's save (it
    /// decodes as built: else "the <saveName> save decodes as built"); `level`'s kept solution is replaced by
    /// `alter`'s result (nil: "<level>'s kept solution could not be altered", nothing more is checked) and the other
    /// solutions are kept. The altered save must differ ("the kept solution changed"), be refused strictly as
    /// `badSolution(<level>)` ("<refusal or nil>") with the code "<prefix>.save.badSolution" ("code <code>"), and the
    /// reconciling decode (a refusal: "reconciling decode: <refusal>") must drop exactly one solution ("dropped <n>",
    /// "kept <n> of <m>"), keep the others in order ("only <level>'s solution is dropped: <levels>") and keep the
    /// progress with `level` solved ("the level stays solved"). Empty when every check passes.
    /// Cost: three decodes of the save and one call of `alter`.
    public static func keptProblems<Game: PuzzleGame>(
        _ save: PuzzleSave<Game>, saveName: String, level: String, catalog: Game.Catalog,
        alter: (KeptSolution<Game.Action>) -> KeptSolution<Game.Action>?
    ) -> [String] {
        var problems: [String] = []
        let original: Data = save.encoded()
        if refusal(original, catalog: catalog, as: PuzzleSave<Game>.self) != nil {
            problems.append("the \(saveName) save decodes as built")
        }
        var kept: [KeptSolution<Game.Action>] = []
        var changed: Bool = false
        var expected: [String] = []
        for solution in save.kept {
            guard solution.level == level else {
                kept.append(solution)
                expected.append(solution.level)
                continue
            }
            if let replacement = alter(solution) {
                kept.append(replacement)
                changed = true
            } else {
                kept.append(solution)
            }
        }
        guard changed else {
            problems.append("\(level)'s kept solution could not be altered")
            return problems
        }
        let altered: PuzzleSave<Game> = PuzzleSave<Game>(level: save.level, play: save.play, aided: save.aided,
                                                         progress: save.progress, kept: kept,
                                                         settings: save.settings)
        let data: Data = altered.encoded()
        if data == original { problems.append("the kept solution changed") }
        let refused: PuzzleSaveRefusal<Game.Codes>? = refusal(data, catalog: catalog, as: PuzzleSave<Game>.self)
        if refused != .badSolution(level) { problems.append(String(describing: refused)) }
        let badCode: String = PuzzleSaveRefusal<Game.Codes>.badSolution(level).code
        if refused?.code != badCode { problems.append("code \(refused?.code ?? "nil")") }
        let reconciled: (save: PuzzleSave<Game>, dropped: Int)
        do throws(PuzzleSaveRefusal<Game.Codes>) {
            reconciled = try PuzzleSave<Game>.decodeReconciling(data, catalog: catalog)
        } catch {
            problems.append("reconciling decode: \(error)")
            return problems
        }
        if reconciled.dropped != 1 { problems.append("dropped \(reconciled.dropped)") }
        if reconciled.save.kept.count != save.kept.count - 1 {
            problems.append("kept \(reconciled.save.kept.count) of \(save.kept.count)")
        }
        var survivors: [String] = []
        for solution in reconciled.save.kept { survivors.append(solution.level) }
        if survivors != expected { problems.append("only \(level)'s solution is dropped: \(survivors)") }
        if reconciled.save.progress.solved != save.progress.solved
            || !reconciled.save.progress.solved.contains(level) {
            problems.append("the level stays solved")
        }
        return problems
    }
}
