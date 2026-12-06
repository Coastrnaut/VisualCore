// PuzzleCorePartsRefusalTests — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q5, Q6;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). Written before the code it proves,
// on `LiftCore` of PuzzleExperienceCoreTests (the adder game, ids "ad-001" … "ad-003", code prefix "tt-g08"):
// - `index(_:limit:)` is Harmonic Archipelago's and Color Alchemy Spires' private `index`: nil for nil, NaN, the
//   infinities and magnitudes past the limit (1,000,000 by default); else `Int(value)`, truncated toward zero;
// - `refusedCopy` explains only a rule refusal under "tt-g08." of a held core that is not watching and whose copied
//   play refuses the move, leaving the core's play unchanged; the same answers as a verbatim copy of the four
//   presenters' `rejection` over a grid of results, moves and cores;
// - `presenterRefusal` gives Harmonic Archipelago's and Color Alchemy Spires' `refusalText` words (copied below
//   verbatim apart from the core's types and a stub of each game's play words) over a grid of results, controls,
//   values, cores and both explain switches, and the fixed words of the locked, unknown and not-whole cases.
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreSimulation

/// The typed refusal of a copied adder play: the play's reason.
private struct AdderRefusal: Error, Equatable {
    let reason: String
}

/// The adder play's `apply` in the round-three shape: the new state, or the typed refusal.
private func applying(_ action: AdderAction, to play: inout AdderPlay) -> Result<AdderState, AdderRefusal> {
    switch AdderGame.perform(action, on: &play) {
    case .rejected(let reason): .failure(AdderRefusal(reason: reason))
    case .moved, .committed: .success(play.state)
    }
}

@Suite struct PuzzleCorePartsRefusalTests {
    /// The "not possible" words of the tests.
    static let notPossible: String = "That move is not possible"

    // MARK: Cores

    /// The adder game's opening as a core (level 1 open, levels 2 and 3 locked).
    private static func opening() throws -> LiftCore {
        LiftCore(session: try #require(PuzzleSession<AdderGame>.opening(catalog: AdderCatalog.standard)))
    }

    /// Applies `control` with `values` at `step` and expects it accepted.
    private static func accept(_ core: inout LiftCore, _ control: String, _ values: [Double] = [], step: Int) {
        let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: step))
        #expect(result == ActionResult.accepted, "\(control) \(values) should be accepted")
    }

    /// Level 1 solved (level 2 open), then watching its kept solution.
    private static func watching() throws -> LiftCore {
        var core: LiftCore = try opening()
        accept(&core, "adder.add", [1], step: 1)
        accept(&core, "adder.add", [2], step: 2)
        accept(&core, "play.commit", step: 3)
        accept(&core, "watch.start", [1], step: 4)
        #expect(core.watchState != nil)
        return core
    }

    /// No core, the opening and a watching core.
    private static func cores() throws -> [LiftCore?] {
        [nil, try opening(), try watching()]
    }

    // MARK: References (verbatim apart from the types)

    /// Harmonic Archipelago's and Color Alchemy Spires' `index` (2026-12-06).
    private static func referenceIndex(_ value: Double?, limit: Double = 1_000_000) -> Int? {
        guard let value, value.isFinite, abs(value) <= limit else { return nil }
        return Int(value)
    }

    /// The four presenters' `rejection`, the interaction's answer replaced by the refusal's reason.
    private static func referenceRejection(_ result: ActionResult, move: AdderAction,
                                           latestCore: LiftCore?) -> String? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(AdderCodes.codePrefix + ".") else { return nil }
        var copy: AdderPlay = core.play
        guard case .failure(let refused) = applying(move, to: &copy) else { return nil }
        return "explained " + refused.reason
    }

    /// Harmonic Archipelago's `refusalText`, the game's play words replaced by a stub naming the island.
    private static func archipelagoRefusal(_ result: ActionResult, control: String, values: [Double],
                                           explainPlayRefusal: Bool, latestCore: LiftCore?) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return notPossible }
        let shared: String? = PuzzleCoreParts.refusalText(
            code: code, codes: AdderCodes.self, notPossible: notPossible,
            lockedText: { () -> String? in
                guard let core = latestCore, let number = referenceIndex(values.first),
                      case .failure(let refusal) = core.progress.open(LiftCore.levelID(of: number)) else {
                    return nil
                }
                return refusal.text
            })
        if let shared { return shared }
        guard control.hasPrefix("island.") || control.hasPrefix("play.") else { return notPossible }
        guard explainPlayRefusal else { return nil }
        let island: Int? = control.hasPrefix("island.") ? referenceIndex(values.first) : nil
        return latestCore.map { (core: LiftCore) -> String in
            archipelagoPlayText(code, island: island, core: core)
        }
    }

    /// Color Alchemy Spires' `refusalText`, the game's play words replaced by a stub naming the cell and kind.
    private static func spiresRefusal(_ result: ActionResult, control: String, values: [Double],
                                      explainPlayRefusal: Bool, latestCore: LiftCore?) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return notPossible }
        let shared: String? = PuzzleCoreParts.refusalText(
            code: code, codes: AdderCodes.self, notPossible: notPossible,
            lockedText: { () -> String? in
                guard let core = latestCore, let number = referenceIndex(values.first),
                      case .failure(let refusal) = core.progress.open(LiftCore.levelID(of: number)) else {
                    return nil
                }
                return refusal.text
            })
        if let shared { return shared }
        guard control.hasPrefix("spire.") || control.hasPrefix("play.") else { return notPossible }
        guard explainPlayRefusal else { return nil }
        let cell: Int? = control.hasPrefix("spire.") ? referenceIndex(values.first) : nil
        let kind: Int? = control == "spire.place" && values.count > 1 ? referenceIndex(values[1]) : nil
        return latestCore.map { (core: LiftCore) -> String in
            spiresPlayText(code, cell: cell, kind: kind, core: core)
        }
    }

    /// The stub of Harmonic Archipelago's play words.
    private static func archipelagoPlayText(_ code: String, island: Int?, core: LiftCore) -> String {
        "play \(code) island \(island.map { (value: Int) -> String in String(value) } ?? "none") on \(core.levelID)"
    }

    /// The stub of Color Alchemy Spires' play words.
    private static func spiresPlayText(_ code: String, cell: Int?, kind: Int?, core: LiftCore) -> String {
        let cellText: String = cell.map { (value: Int) -> String in String(value) } ?? "none"
        let kindText: String = kind.map { (value: Int) -> String in String(value) } ?? "none"
        return "play \(code) cell \(cellText) kind \(kindText) \(core.levelID)"
    }

    // MARK: Grids

    /// Every answer the grids send: accepted, two non-rule refusals, the five non-play rule codes, a play rule code,
    /// a code whose prefix lacks the dot and a foreign code.
    static let results: [ActionResult] = [
        .accepted,
        .rejected(.nonFinite(index: 0)),
        .rejected(.unknownControl("x.y")),
        PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.locked),
        PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.noSolution),
        PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.watchEnd),
        PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.watching),
        PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.notWhole),
        PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.play("noHistory")),
        PuzzleCoreParts.refuse("tt-g08x.noHistory"),
        PuzzleCoreParts.refuse("zz-g99.other"),
    ]

    /// Every value list the grids send, the edges of the truncating index included.
    static let valueLists: [[Double]] = [
        [], [1], [2], [2.7], [3], [4], [0], [-1], [-2.7], [1_000_000], [1_000_000.5], [-1_000_001], [1e300],
        [Double.nan], [Double.infinity], [-Double.infinity], [2, 1.9], [3, -0.5], [1, 1e7],
    ]

    // MARK: Index

    @Test func indexTruncatesWithinTheLimitAndNeverTraps() {
        #expect(PuzzleCoreParts.indexLimit == 1_000_000)
        #expect(PuzzleCoreParts.index(nil) == nil)
        #expect(PuzzleCoreParts.index(Double.nan) == nil)
        #expect(PuzzleCoreParts.index(Double.infinity) == nil)
        #expect(PuzzleCoreParts.index(-Double.infinity) == nil)
        #expect(PuzzleCoreParts.index(2.7) == 2)
        #expect(PuzzleCoreParts.index(-2.7) == -2)
        #expect(PuzzleCoreParts.index(-0.0) == 0)
        #expect(PuzzleCoreParts.index(1_000_000) == 1_000_000)
        #expect(PuzzleCoreParts.index(-1_000_000) == -1_000_000)
        #expect(PuzzleCoreParts.index(1_000_000.5) == nil)
        #expect(PuzzleCoreParts.index(1e300) == nil)
        #expect(PuzzleCoreParts.index(10, limit: 10) == 10)
        #expect(PuzzleCoreParts.index(10.5, limit: 10) == nil)
        for values in Self.valueLists {
            for value in values {
                #expect(PuzzleCoreParts.index(value) == Self.referenceIndex(value), "\(value)")
                #expect(PuzzleCoreParts.index(value, limit: 2) == Self.referenceIndex(value, limit: 2), "\(value)")
            }
        }
    }

    // MARK: Refused copy

    @Test func refusedCopyMatchesThePresentersRejection() throws {
        let moves: [AdderAction] = [
            .add(amount: 1, tick: 1), .add(amount: 1, tick: 5), .undo(tick: 1), .add(amount: 12, tick: 1),
            .commit(tick: 1),
        ]
        for core in try Self.cores() {
            for result in Self.results {
                for move in moves {
                    let shared: String? = PuzzleCoreParts.refusedCopy(
                        result, core: core,
                        apply: { (play: inout AdderPlay) -> Result<AdderState, AdderRefusal> in
                            applying(move, to: &play)
                        },
                        answer: { (refused: AdderRefusal, _: LiftCore) -> String? in "explained " + refused.reason })
                    let expected: String? = Self.referenceRejection(result, move: move, latestCore: core)
                    #expect(shared == expected, "\(result) \(move) \(core?.levelID ?? "no core")")
                }
            }
        }
    }

    @Test func refusedCopyLeavesTheCoreAndHandsItOver() throws {
        let core: LiftCore = try Self.opening()
        let before: AdderPlay = core.play
        let refusal: ActionResult = PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.play("noHistory"))
        var seen: [String] = []
        let answer: String? = PuzzleCoreParts.refusedCopy(
            refusal, core: core,
            apply: { (play: inout AdderPlay) -> Result<AdderState, AdderRefusal> in
                applying(.undo(tick: 1), to: &play)
            },
            answer: { (refused: AdderRefusal, held: LiftCore) -> String? in
                seen.append(held.levelID)
                return refused.reason
            })
        #expect(answer == "noHistory")
        #expect(seen == ["ad-001"])
        #expect(core.play == before)
        let moved: String? = PuzzleCoreParts.refusedCopy(
            refusal, core: core,
            apply: { (play: inout AdderPlay) -> Result<AdderState, AdderRefusal> in
                applying(.add(amount: 1, tick: 1), to: &play)
            },
            answer: { (_: AdderRefusal, _: LiftCore) -> String? in "never" })
        #expect(moved == nil, "a copy that accepts the move explains nothing")
        let watching: String? = PuzzleCoreParts.refusedCopy(
            refusal, core: try Self.watching(),
            apply: { (play: inout AdderPlay) -> Result<AdderState, AdderRefusal> in
                applying(.undo(tick: 1), to: &play)
            },
            answer: { (_: AdderRefusal, _: LiftCore) -> String? in "never" })
        #expect(watching == nil, "nothing is explained while watching")
    }

    // MARK: Presenter refusal

    @Test func presenterRefusalReproducesHarmonicArchipelagosWords() throws {
        let controls: [String] = ["level.open", "watch.start", "island.tuneMode", "island.setPhase", "play.undo",
                                  "play.commit", "settings.clues", "hint.next", "islander.x"]
        for core in try Self.cores() {
            for result in Self.results {
                for control in controls {
                    for values in Self.valueLists {
                        for explain in [true, false] {
                            let shared: String? = PuzzleCoreParts.presenterRefusal(
                                result, control: control, values: values, core: core,
                                playPrefixes: ["island.", "play."], explainPlayRefusal: explain,
                                notPossible: Self.notPossible,
                                playText: { (code: String, held: LiftCore) -> String in
                                    let island: Int? = control.hasPrefix("island.")
                                        ? PuzzleCoreParts.index(values.first) : nil
                                    return Self.archipelagoPlayText(code, island: island, core: held)
                                })
                            let expected: String? = Self.archipelagoRefusal(
                                result, control: control, values: values, explainPlayRefusal: explain,
                                latestCore: core)
                            #expect(shared == expected, "\(result) \(control) \(values) \(explain)")
                        }
                    }
                }
            }
        }
    }

    @Test func presenterRefusalReproducesColorAlchemySpiresWords() throws {
        let controls: [String] = ["level.open", "watch.start", "spire.place", "spire.lift", "play.redo",
                                  "play.restart", "settings.tutorial", "spires.x"]
        for core in try Self.cores() {
            for result in Self.results {
                for control in controls {
                    for values in Self.valueLists {
                        for explain in [true, false] {
                            let shared: String? = PuzzleCoreParts.presenterRefusal(
                                result, control: control, values: values, core: core,
                                playPrefixes: ["spire.", "play."], explainPlayRefusal: explain,
                                notPossible: Self.notPossible,
                                playText: { (code: String, held: LiftCore) -> String in
                                    let cell: Int? = control.hasPrefix("spire.")
                                        ? PuzzleCoreParts.index(values.first) : nil
                                    let kind: Int? = control == "spire.place" && values.count > 1
                                        ? PuzzleCoreParts.index(values[1]) : nil
                                    return Self.spiresPlayText(code, cell: cell, kind: kind, core: held)
                                })
                            let expected: String? = Self.spiresRefusal(
                                result, control: control, values: values, explainPlayRefusal: explain,
                                latestCore: core)
                            #expect(shared == expected, "\(result) \(control) \(values) \(explain)")
                        }
                    }
                }
            }
        }
    }

    @Test func presenterRefusalFixedWords() throws {
        let core: LiftCore = try Self.opening()
        let locked: ActionResult = PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.locked)
        /// The words of `result` for `control` with `values` on the opening, play refusals explained.
        func words(_ result: ActionResult, _ control: String, _ values: [Double]) -> String? {
            PuzzleCoreParts.presenterRefusal(
                result, control: control, values: values, core: core, playPrefixes: ["island.", "play."],
                explainPlayRefusal: true, notPossible: Self.notPossible,
                playText: { (code: String, _: LiftCore) -> String in "play " + code })
        }
        #expect(words(.accepted, "level.open", [2]) == nil)
        #expect(words(.rejected(.nonFinite(index: 0)), "level.open", [Double.nan]) == Self.notPossible)
        #expect(words(locked, "level.open", [2]) == "Locked: solve level 1 first.")
        #expect(words(locked, "level.open", [2.7]) == "Locked: solve level 1 first.", "2.7 truncates to level 2")
        #expect(words(locked, "level.open", [4]) == "No such level.")
        #expect(words(locked, "level.open", [1]) == "That level is locked.", "level 1 opens, so no progress words")
        #expect(words(locked, "level.open", [1e7]) == "That level is locked.", "past the limit there is no index")
        #expect(words(locked, "level.open", []) == "That level is locked.")
        #expect(words(PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.notWhole), "level.open", [2.5])
            == Self.notPossible)
        #expect(words(PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.watching), "hint.next", [])
            == "Stop watching first.")
        let play: ActionResult = PuzzleCoreParts.refuse(PuzzleRuleCode<AdderCodes>.play("noHistory"))
        #expect(words(play, "play.undo", []) == "play tt-g08.noHistory")
        #expect(words(play, "settings.clues", [1]) == Self.notPossible)
        let unexplained: String? = PuzzleCoreParts.presenterRefusal(
            play, control: "island.tuneMode", values: [0, 1], core: core, playPrefixes: ["island.", "play."],
            explainPlayRefusal: false, notPossible: Self.notPossible,
            playText: { (_: String, _: LiftCore) -> String in "never" })
        #expect(unexplained == nil)
        let coreless: String? = PuzzleCoreParts.presenterRefusal(
            play, control: "play.undo", values: [], core: Optional<LiftCore>.none, playPrefixes: ["play."],
            explainPlayRefusal: true, notPossible: Self.notPossible,
            playText: { (_: String, _: LiftCore) -> String in "never" })
        #expect(coreless == nil)
    }
}
