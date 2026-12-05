// PuzzleSaveAlterationTests — feature R03-G05-09 (agent H) (research D9 M3): the shared save alterations on the
// test-only tally puzzle (`TallyPuzzle.swift`).
// - `refusal`: nil for a save as built; `damaged` for a non-object.
// - `flipPositions`: three positions, four with the byte inside the first key (Prism's extra position).
// - `flippedByteProblems`: empty for a real save with and without the extra position; a two-byte object reports
//   "a save", "decodes as built" and "no key in the save" and nothing more.
// - `alteringLast`: changes the last action the transform changes; nil when it changes none.
// - `keptProblems`: empty when tl-001's last add is raised by one (refused `badSolution("tl-001")`, dropped alone,
//   level still solved); an alteration that changes nothing reports "the kept solution changed" and the refusal;
//   a recipe that alters nothing reports "could not be altered" alone.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreSimulation
import VisualCoreTestSupport

@Suite struct PuzzleSaveAlterationTests {
    typealias Save = PuzzleSave<TallyGame>

    /// `action` with its amount raised by one; nil for any other action.
    static func raised(_ action: TallyAction) -> TallyAction? {
        if case .add(let amount, let tick) = action { return .add(amount: amount + 1, tick: tick) }
        return nil
    }

    @Test func refusalIsNilForASaveAsBuiltAndDamagedForANonObject() async throws {
        let driver: CoreDriver<TallyCore> = try await TallyFixture.solved(second: false)
        let data: Data = driver.core.save.encoded()
        #expect(PuzzleSaveAlteration.refusal(data, catalog: TallyCatalog.standard, as: Save.self) == nil)
        let refused: PuzzleSaveRefusal<TallyCodes>? =
            PuzzleSaveAlteration.refusal(Data("[]".utf8), catalog: TallyCatalog.standard, as: Save.self)
        #expect(refused == .damaged)
        #expect(refused?.code == "tt-h09.save.damaged")
    }

    @Test func flipPositionsHoldPrismsExtraPositionOnlyWhenAsked() {
        #expect(PuzzleSaveAlteration.flipPositions(quote: 1, count: 40, insideFirstKey: false) == [0, 1, 39])
        #expect(PuzzleSaveAlteration.flipPositions(quote: 1, count: 40, insideFirstKey: true) == [0, 1, 2, 39])
    }

    @Test func flippedBytesOfARealSaveAreRefusedAsDamaged() async throws {
        let driver: CoreDriver<TallyCore> = try await TallyFixture.solved(second: true)
        let data: Data = driver.core.save.encoded()
        let flags: [Bool] = [false, true]
        for flag in flags {
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(
                data, name: "two-solved", catalog: TallyCatalog.standard, as: Save.self, insideFirstKey: flag)
            #expect(problems.isEmpty, "inside first key \(flag): \(problems)")
        }
    }

    @Test func aTwoByteObjectReportsTheCopiesTextsAndStops() {
        let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(
            Data("{}".utf8), name: "empty", catalog: TallyCatalog.standard, as: Save.self)
        #expect(problems == ["empty: a save", "empty: decodes as built", "empty: no key in the save"])
    }

    @Test func alteringLastChangesTheLastMatchingAction() {
        let solution: KeptSolution<TallyAction> = KeptSolution<TallyAction>(
            level: "tl-001", actions: [.add(amount: 1, tick: 1), .add(amount: 2, tick: 2), .commit(tick: 3)], moves: 2)
        let altered: KeptSolution<TallyAction>? = PuzzleSaveAlteration.alteringLast(solution, using: Self.raised)
        #expect(altered?.actions == [.add(amount: 1, tick: 1), .add(amount: 3, tick: 2), .commit(tick: 3)])
        #expect(altered?.level == "tl-001" && altered?.moves == 2)
        let none: KeptSolution<TallyAction>? = PuzzleSaveAlteration.alteringLast(
            solution, using: { (_: TallyAction) -> TallyAction? in nil })
        #expect(none == nil)
    }

    @Test func keptSolutionRaisedByOneIsRefusedAndDroppedAlone() async throws {
        let driver: CoreDriver<TallyCore> = try await TallyFixture.solved(second: true)
        let save: Save = driver.core.save
        #expect(save.kept.count == 2)
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: "two-solved", level: "tl-001", catalog: TallyCatalog.standard,
            alter: { (solution: KeptSolution<TallyAction>) -> KeptSolution<TallyAction>? in
                PuzzleSaveAlteration.alteringLast(solution, using: Self.raised)
            })
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test func anAlterationThatChangesNothingIsReported() async throws {
        let driver: CoreDriver<TallyCore> = try await TallyFixture.solved(second: true)
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            driver.core.save, saveName: "two-solved", level: "tl-001", catalog: TallyCatalog.standard,
            alter: { (solution: KeptSolution<TallyAction>) -> KeptSolution<TallyAction>? in solution })
        #expect(problems.first == "the kept solution changed", "\(problems)")
        #expect(problems.contains("nil"), "the strict decode accepts the unchanged save: \(problems)")
        #expect(problems.contains("dropped 0"), "\(problems)")
    }

    @Test func aRecipeThatAltersNothingStopsWithOneProblem() async throws {
        let driver: CoreDriver<TallyCore> = try await TallyFixture.solved(second: true)
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            driver.core.save, saveName: "two-solved", level: "tl-001", catalog: TallyCatalog.standard,
            alter: { (_: KeptSolution<TallyAction>) -> KeptSolution<TallyAction>? in nil })
        #expect(problems == ["tl-001's kept solution could not be altered"])
    }
}
