// PuzzleCorePartsTests — feature R03-G04-08 T-R03G0408-003 (agent B) (research D1; contract
// specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The pieces the first three
// round-three puzzles shared as private copies, lifted into VisualCoreExperience with their behaviour unchanged, over
// a private action type (`CoreAction`), progress rules (`CoreRules`, "pc-001" … "pc-020") and code prefix
// (`CoreCodes`, "tt-g01") so nothing here is Prism's, Ripple's, Helix's or Archipelago's. Written before the code.
// - `PuzzleCoreParts.whole`: −2³¹, 0 and 2³¹ are whole; 2³¹ + 1, 1.5, NaN and ±∞ are not.
// - `refuse("x")` is `.rejected(.rule(code: "x"))`; `solvedCode`, `failedCode` and `wholeLimit` keep their values.
// - `tailControls(levelNumbers:hints:)`: the eleven shared ids in order with their ranges; without hints, ten.
// - `applyGuideSetting`: tutorial 0/1, clues 0/1/2 (system, on, off); any other control is false and changes nothing.
// - `PuzzleSaveParts.progressObject` → `progressValue` round-trips byte for byte; a non-object, an object that is not
//   valid JSON, an empty object and a progress failing its decode are `damaged`.
// - `PuzzleSaveParts.keptIsValid`: refuses an unsolved level, an unknown level, 0 and 65 actions and negative moves;
//   accepts 1 and 64 actions.
// - R03-G16-08 T-R03G1608-004: `guideControls(finishedStep:)` is `guide.card` without a value, then `guide.step`
//   [0 … finishedStep].
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The test prefix, declared here.
private enum CoreCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-g01" }
}

/// The rules of the test progression: "pc-001" … "pc-020", 2 bands of 10, 5 solved levels open the next band.
private enum CoreRules: LevelProgressRules {
    static var idPrefix: String { "pc-" }
    static var levelCount: Int { 20 }
    static var perBand: Int { 10 }
    static var bandOpening: Int { 5 }
    static var finishedStep: Int { 3 }
    static var cardIDs: [String] { ["pc-005", "pc-011"] }
    static var reasonCode: String { "test.core-progress" }
    static var completeHeader: String { "Every test level done" }
}

/// A test-only action: a move on a cell, undo, redo, restart and commit.
private enum CoreAction: TraceableAction {
    case move(cell: Int, tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case restart(tick: Int)
    case commit(tick: Int)

    var traceKind: TraceKind {
        switch self {
        case .move: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    func renumbered(tick: Int) -> CoreAction {
        switch self {
        case .move(let cell, _): .move(cell: cell, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

@Suite struct PuzzleCorePartsTests {
    fileprivate typealias Progress = LevelProgress<CoreRules>
    fileprivate typealias Refusal = PuzzleSaveRefusal<CoreCodes>
    fileprivate typealias Solution = KeptSolution<CoreAction>

    // MARK: Helpers

    /// The progress `value` decodes to, or the refusal.
    fileprivate static func progressResult(_ value: Any?) -> Result<Progress, Refusal> {
        do {
            let progress: Progress = try PuzzleSaveParts.progressValue(value, codes: CoreCodes.self)
            return .success(progress)
        } catch {
            return .failure(error)
        }
    }

    /// The refusal of `progressValue(value)`, or nil when it decodes.
    fileprivate static func progressRefusal(_ value: Any?) -> Refusal? {
        switch progressResult(value) {
        case .success: return nil
        case .failure(let refusal): return refusal
        }
    }

    /// A progress built only through the public API: three solves (one aided), a card seen, tutorial step 2 and
    /// level "pc-004" opened last.
    fileprivate static func playedProgress() -> Progress {
        var progress: Progress = Progress.fresh
        progress = progress.recordSolve("pc-001", unaided: true)
        progress = progress.recordSolve("pc-002", unaided: false)
        progress = progress.recordSolve("pc-003", unaided: true)
        progress = progress.markCardSeen("pc-005")
        progress = progress.setTutorialStep(2)
        switch progress.open("pc-004") {
        case .success(let opened): progress = opened
        case .failure: Issue.record("pc-004 should open after pc-003 is solved")
        }
        return progress
    }

    /// A solution of `level` with `moveCount` moves then one commit (moveCount + 1 actions), stating `moves`.
    fileprivate static func solution(_ level: String, moveCount: Int, moves: Int) -> Solution {
        var actions: [CoreAction] = []
        for cell in 0..<moveCount {
            actions.append(.move(cell: cell, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return Solution(level: level, actions: actions, moves: moves)
    }

    /// The catalog check of the kept tests: "pc-001" … "pc-020" are known, "pc-003" is treated as removed.
    static func known(_ id: String) -> Bool {
        guard id != "pc-003" else { return false }
        return LevelProgress<CoreRules>.number(of: id) != nil
    }

    /// `keptIsValid` against `playedProgress()` and `known`.
    fileprivate static func valid(_ solution: Solution) -> Bool {
        let progress: Progress = playedProgress()
        return PuzzleSaveParts.keptIsValid(solution, progress: progress, known: known)
    }

    // MARK: whole

    @Test func wholeAcceptsTheLimitsAndZero() {
        let values: [Double] = [-2_147_483_648, 0, 2_147_483_648]
        let expected: [Int] = [-2_147_483_648, 0, 2_147_483_648]
        for index in 0..<values.count {
            #expect(PuzzleCoreParts.whole(values[index]) == expected[index])
        }
    }

    @Test func wholeRefusesBeyondTheLimitFractionsAndNonFinite() {
        let values: [Double] = [2_147_483_649, -2_147_483_649, 1.5, -0.5, .nan, .infinity, -.infinity]
        for value in values {
            #expect(PuzzleCoreParts.whole(value) == nil)
        }
    }

    // MARK: refuse, codes, limit

    @Test func refuseIsARuleRejection() {
        let result: ActionResult = PuzzleCoreParts.refuse("x")
        #expect(result == ActionResult.rejected(.rule(code: "x")))
        #expect(result != ActionResult.accepted)
        #expect(PuzzleCoreParts.refuse("y") != result)
    }

    @Test func outcomeCodesAndWholeLimitKeepTheirValues() {
        #expect(PuzzleCoreParts.solvedCode == "level-solved")
        #expect(PuzzleCoreParts.failedCode == "level-failed")
        #expect(PuzzleCoreParts.wholeLimit == 2_147_483_648)
    }

    // MARK: tailControls

    /// The expected tail: ids in order and each id's ranges.
    static func expectedTail(hints: Bool) -> [(id: String, ranges: [ClosedRange<Double>])] {
        let levels: [ClosedRange<Double>] = [1.0...100.0]
        var tail: [(id: String, ranges: [ClosedRange<Double>])] = []
        tail.append((id: "play.undo", ranges: []))
        tail.append((id: "play.redo", ranges: []))
        tail.append((id: "play.restart", ranges: []))
        tail.append((id: "play.commit", ranges: []))
        tail.append((id: "level.open", ranges: levels))
        if hints { tail.append((id: "hint.next", ranges: [])) }
        tail.append((id: "watch.start", ranges: levels))
        tail.append((id: "watch.step", ranges: []))
        tail.append((id: "watch.stop", ranges: []))
        tail.append((id: "settings.tutorial", ranges: [0.0...1.0]))
        tail.append((id: "settings.clues", ranges: [0.0...2.0]))
        return tail
    }

    @Test func tailControlsWithHintsListsElevenIdsInOrder() {
        let controls: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        let expected: [(id: String, ranges: [ClosedRange<Double>])] = Self.expectedTail(hints: true)
        var ids: [String] = []
        for control in controls { ids.append(control.id) }
        #expect(ids == ["play.undo", "play.redo", "play.restart", "play.commit", "level.open", "hint.next",
                        "watch.start", "watch.step", "watch.stop", "settings.tutorial", "settings.clues"])
        #expect(controls.count == expected.count)
        for index in 0..<min(controls.count, expected.count) {
            #expect(controls[index].id == expected[index].id)
            #expect(controls[index].ranges == expected[index].ranges, "ranges of \(expected[index].id)")
            #expect(controls[index] == ExperienceControl(id: expected[index].id, ranges: expected[index].ranges))
        }
    }

    @Test func tailControlsWithoutHintsDropsOnlyHintNext() {
        let withHints: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        let without: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: false)
        let expected: [(id: String, ranges: [ClosedRange<Double>])] = Self.expectedTail(hints: false)
        #expect(without.count == 10)
        #expect(without.count == expected.count)
        for index in 0..<min(without.count, expected.count) {
            #expect(without[index].id == expected[index].id)
            #expect(without[index].ranges == expected[index].ranges, "ranges of \(expected[index].id)")
        }
        var filtered: [ExperienceControl] = []
        for control in withHints where control.id != "hint.next" { filtered.append(control) }
        #expect(filtered == without)
    }

    @Test func tailControlsLevelRangesFollowTheLevelNumbers() {
        let controls: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...40, hints: false)
        var checked: Int = 0
        for control in controls where control.id == "level.open" || control.id == "watch.start" {
            #expect(control.ranges == [1.0...40.0])
            checked += 1
        }
        #expect(checked == 2)
    }

    // MARK: applyGuideSetting

    @Test func applyGuideSettingMapsTheTutorial() {
        var settings: GuideSettings = GuideSettings(tutorial: true, clues: .system)
        #expect(PuzzleCoreParts.applyGuideSetting(control: "settings.tutorial", value: 0, to: &settings))
        #expect(settings.tutorial == false)
        #expect(settings.clues == .system)
        #expect(PuzzleCoreParts.applyGuideSetting(control: "settings.tutorial", value: 1, to: &settings))
        #expect(settings.tutorial == true)
        #expect(settings.clues == .system)
    }

    @Test func applyGuideSettingMapsTheClues() {
        var settings: GuideSettings = GuideSettings(tutorial: false, clues: .system)
        #expect(PuzzleCoreParts.applyGuideSetting(control: "settings.clues", value: 1, to: &settings))
        #expect(settings.clues == .on)
        #expect(PuzzleCoreParts.applyGuideSetting(control: "settings.clues", value: 2, to: &settings))
        #expect(settings.clues == .off)
        #expect(PuzzleCoreParts.applyGuideSetting(control: "settings.clues", value: 0, to: &settings))
        #expect(settings.clues == .system)
        #expect(settings.tutorial == false)
    }

    @Test func applyGuideSettingIgnoresAnotherControl() {
        var settings: GuideSettings = GuideSettings(tutorial: false, clues: .on)
        let before: GuideSettings = settings
        let controls: [String] = ["dial.turn", "level.open", "hint.next", "settings"]
        for control in controls {
            #expect(PuzzleCoreParts.applyGuideSetting(control: control, value: 1, to: &settings) == false)
            #expect(settings == before, "\(control) changed the settings")
        }
    }

    // MARK: progressObject / progressValue

    @Test func progressRoundTripsByteForByte() {
        let progresses: [Progress] = [Progress.fresh, Self.playedProgress()]
        for progress in progresses {
            let object: [String: Any] = PuzzleSaveParts.progressObject(progress)
            #expect(!object.isEmpty)
            switch Self.progressResult(object) {
            case .success(let back):
                #expect(back == progress)
                #expect(back.encoded() == progress.encoded())
            case .failure(let refusal):
                Issue.record("progress did not round-trip: \(refusal.code)")
            }
        }
    }

    @Test func progressObjectIsTheCanonicalBytesParsed() {
        let progress: Progress = Self.playedProgress()
        let object: [String: Any] = PuzzleSaveParts.progressObject(progress)
        #expect(StrictJSON.canonical(object) == progress.encoded())
        #expect(object["last"] as? String == "pc-004")
    }

    @Test func progressValueRefusesNonObjects() {
        let values: [Any?] = [nil, "progress", 7, [Any]()]
        for value in values {
            #expect(Self.progressRefusal(value) == Refusal.damaged)
        }
    }

    @Test func progressValueRefusesAnEmptyObject() {
        let empty: [String: Any] = [:]
        #expect(Self.progressRefusal(empty) == Refusal.damaged)
    }

    @Test func progressValueRefusesAnObjectThatIsNotJSON() {
        var object: [String: Any] = PuzzleSaveParts.progressObject(Progress.fresh)
        object["tutorialStep"] = Double.nan
        #expect(Self.progressRefusal(object) == Refusal.damaged)
    }

    @Test func progressValueRefusesAProgressFailingItsDecode() {
        let base: [String: Any] = PuzzleSaveParts.progressObject(Progress.fresh)
        var badSchema: [String: Any] = base
        badSchema["schema"] = 9
        var unknownLevel: [String: Any] = base
        unknownLevel["solved"] = ["pc-099"]
        var badStep: [String: Any] = base
        badStep["tutorialStep"] = 4
        var extraKey: [String: Any] = base
        extraKey["extra"] = true
        let objects: [[String: Any]] = [badSchema, unknownLevel, badStep, extraKey]
        for object in objects {
            #expect(Self.progressRefusal(object) == Refusal.damaged)
        }
    }

    // MARK: keptIsValid

    @Test func keptIsValidAcceptsOneAndSixtyFourActions() {
        #expect(Self.valid(Self.solution("pc-001", moveCount: 0, moves: 0)))
        #expect(Self.valid(Self.solution("pc-002", moveCount: KeptSolutions.maxActions - 1, moves: 63)))
        #expect(Self.solution("pc-002", moveCount: 63, moves: 63).actions.count == 64)
    }

    @Test func keptIsValidRefusesAnUnsolvedLevel() {
        #expect(Self.valid(Self.solution("pc-004", moveCount: 2, moves: 2)) == false)
        #expect(Self.valid(Self.solution("pc-020", moveCount: 2, moves: 2)) == false)
    }

    @Test func keptIsValidRefusesAnUnknownLevel() {
        // "pc-003" is solved in the progress but no longer known to the catalog.
        #expect(Self.playedProgress().solved.contains("pc-003"))
        #expect(Self.valid(Self.solution("pc-003", moveCount: 2, moves: 2)) == false)
    }

    @Test func keptIsValidRefusesZeroAndSixtyFiveActions() {
        let empty: Solution = Solution(level: "pc-001", actions: [], moves: 0)
        #expect(Self.valid(empty) == false)
        let tooLong: Solution = Self.solution("pc-001", moveCount: 64, moves: 64)
        #expect(tooLong.actions.count == 65)
        #expect(Self.valid(tooLong) == false)
    }

    @Test func keptIsValidRefusesNegativeMoves() {
        #expect(Self.valid(Self.solution("pc-001", moveCount: 2, moves: -1)) == false)
        #expect(Self.valid(Self.solution("pc-001", moveCount: 2, moves: 0)))
    }

    // MARK: guideControls (T-R03G1608-004)

    @Test func guideControlsAreTheCardThenTheStep() {
        for finished in [0, 1, 4] {
            let controls: [ExperienceControl] = PuzzleCoreParts.guideControls(finishedStep: finished)
            let steps: ClosedRange<Double> = 0.0...Double(finished)
            var expected: [ExperienceControl] = [ExperienceControl(id: "guide.card")]
            expected.append(ExperienceControl(id: "guide.step", ranges: [steps]))
            #expect(controls == expected, "finished step \(finished)")
            #expect(controls.first?.ranges.isEmpty == true, "the card has no value")
        }
        // Neither id is one of the shared tail.
        for control in PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true) {
            #expect(control.id != "guide.card" && control.id != "guide.step")
        }
    }
}
