// PuzzleCorePresenterDefaultsTests — feature R03-G05-10 T-R03G0510-004 (agent C) (research R2 P6; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). Written before the code it proves, on
// `LiftCore` of PuzzleExperienceCoreTests (the adder game, ids "ad-001" … "ad-003"):
// - `levelNumber(of:)` / `levelID(of:)` are `LevelProgress` of the game's rules; `levelNumber` is 0 for no level;
// - `isSolved` and `isShownSolved` follow `Game.end(of:)`; `probeValues` is the shared pair;
// - `hintKey` is nil at ladder level 0 and while watching, else the fingerprint and the ladder level (as the
//   presenters' `currentHintKey`);
// - `drawTier(lookCount:)` clamps the tier to the look table as the presenters' `min(max(tier, 0), count − 1)`.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreSimulation

extension LiftCore: QualityTierReading {}

/// A tier holder with any tier (the clamp's edges).
private struct FixedTier: QualityTierReading {
    let qualityTier: Int
}

@Suite struct PuzzleCorePresenterDefaultsTests {
    /// The adder game's opening as a core.
    private static func opening() throws -> LiftCore {
        LiftCore(session: try #require(PuzzleSession<AdderGame>.opening(catalog: AdderCatalog.standard)))
    }

    /// Applies `control` with `values` and expects it accepted.
    private static func accept(_ core: inout LiftCore, _ control: String, _ values: [Double] = [], step: Int) {
        let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: step))
        #expect(result == ActionResult.accepted, "\(control) \(values) should be accepted")
    }

    @Test func levelNumbersAndIDsAreTheRulesOnes() throws {
        #expect(LiftCore.levelNumber(of: "ad-003") == 3)
        #expect(LiftCore.levelNumber(of: "ad-004") == nil)
        #expect(LiftCore.levelNumber(of: "ad-01") == nil)
        #expect(LiftCore.levelNumber(of: "xx-001") == nil)
        #expect(LiftCore.levelNumber(of: "ad-002") == LevelProgress<AdderRules>.number(of: "ad-002"))
        #expect(LiftCore.levelID(of: 2) == "ad-002")
        #expect(LiftCore.levelID(of: 2) == LevelProgress<AdderRules>.id(of: 2))
        let core: LiftCore = try Self.opening()
        #expect(core.levelNumber == 1)
    }

    @Test func solvedFollowsTheGamesEndAndProbesAreTheSharedPair() throws {
        var core: LiftCore = try Self.opening()
        #expect(!core.isSolved)
        #expect(!core.isShownSolved)
        #expect(core.probeValues == ["level": "ad-001", "solved": "false"])
        Self.accept(&core, "adder.add", [1], step: 1)
        Self.accept(&core, "adder.add", [2], step: 2)
        Self.accept(&core, "play.commit", step: 3)
        #expect(core.isSolved)
        #expect(core.isSolved == (AdderGame.end(of: core.playState) == .solved))
        #expect(core.isShownSolved)
        #expect(LiftCore.isSolved(core.playState))
        var playing: AdderState = core.playState
        playing.status = .playing
        #expect(!LiftCore.isSolved(playing))
        #expect(core.probeValues == PuzzleCoreParts.probeValues(levelID: "ad-001", solved: true))
    }

    @Test func theHintKeyIsNilAtLevelZeroAndWhileWatching() throws {
        var core: LiftCore = try Self.opening()
        #expect(core.hintKey == nil)
        Self.accept(&core, "hint.next", step: 1)
        #expect(core.hintKey == PuzzleHintKey(fingerprint: AdderGame.fingerprint(core.playState), level: 1))
        Self.accept(&core, "hint.next", step: 2)
        #expect(core.hintKey?.level == 2)
        var watching: LiftCore = try Self.opening()
        Self.accept(&watching, "adder.add", [1], step: 1)
        Self.accept(&watching, "adder.add", [2], step: 2)
        Self.accept(&watching, "play.commit", step: 3)
        Self.accept(&watching, "watch.start", [1], step: 4)
        #expect(watching.watchState != nil)
        #expect(watching.hintKey == nil)
    }

    @Test func theDrawTierClampsToTheLookTable() throws {
        var core: LiftCore = try Self.opening()
        #expect(core.drawTier(lookCount: 4) == 0)
        core.setQualityTier(2)
        #expect(core.drawTier(lookCount: 4) == 2)
        #expect(core.drawTier(lookCount: 2) == 1)
        for tier in -3...6 {
            for count in 1...5 {
                #expect(FixedTier(qualityTier: tier).drawTier(lookCount: count) == min(max(tier, 0), count - 1))
            }
        }
        #expect(FixedTier(qualityTier: 3).drawTier(lookCount: 0) == 0)
    }
}
