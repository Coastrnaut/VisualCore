// PuzzleExperienceCoreTests — feature R03-G05-08 T-R03G0508-004 (agent B) (research D1 L1, L3; contract
// specs/r03-g05-08-persistence-privacy-and-offline-pai/contracts/persistence.md §PuzzleExperienceCore). The default
// experience core of a round-three level puzzle over a `PuzzleSession`, lifted from Prism Symphony, Ripple Clockwork
// and Harmonic Archipelago, over the test-only `AdderGame` of `PuzzleSaveTests` (levels "ad-001" … "ad-003", code
// prefix "tt-g08") through `LiftCore`, and over `LiftBrokenGame` (the adder game whose catalog fails to load) through
// `LiftBrokenCore`. Written before the code it proves.
// - `controls` is `gameControls` then the eleven tail ids of `PuzzleCoreParts.tailControls(levelNumbers: 1...100,
//   hints: true)`.
// - `prepare` on a failing catalog throws an `ExperienceFailure` "<displayName> catalog: <error>" with the error's
//   reason code.
// - `apply` of a value of 2.5 is refused "tt-g08.not-whole" and changes nothing.
// - `reset` equals a fresh prepare (save and digest) and keeps the quality tier.
// - `snapshotPayload` then `restore(payload:seed:)` gives the same digest and save.
// - The digest ignores the settings.
// - `PuzzleSaveRefusal.check(.valid)` returns; `.invalidPlay` and `.statusMismatch` throw their cases.
// - R03-G16-08 T-R03G1608-004: `recordsGuide` is false unless a core declares it, and the controls are then the 12 of
//   before; `LiftGuideCore`, which declares it, appends `guide.card` and `guide.step`; a core that does not refuses
//   both as "action.unknown-control".
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

// MARK: - The test-only cores

/// The adder game as a `PuzzleExperienceCore`: one game control `adder.add [1…9]`, then the shared tail.
struct LiftCore: PuzzleExperienceCore {
    typealias Game = AdderGame

    var session: PuzzleSession<AdderGame>
    /// The quality tier, 0 … 2; kept by `reset()`, never digested.
    private(set) var qualityTier: Int = 0

    init(session: PuzzleSession<AdderGame>) {
        self.session = session
    }

    static var digestDomain: String { "tt-g08.lift.v2" }
    static var gameControls: [ExperienceControl] { [ExperienceControl(id: "adder.add", ranges: [1...9])] }
    static var displayName: String { "Lift Adder" }
    static var firstLevelID: String { "ad-001" }
    static var qualityTiers: Int { 3 }

    static func playAction(_ control: String, _ values: [Int], tick: Int) -> AdderAction? {
        switch control {
        case "adder.add": .add(amount: values[0], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}

/// The catalog failure of ``LiftBrokenGame``: a fixed reason code and text.
struct LiftCatalogError: ReasonCodedError, Sendable, Equatable, CustomStringConvertible {
    /// The stable reason code: "tt-g08.lift-curriculum".
    var reasonCode: String { "tt-g08.lift-curriculum" }
    /// The text the failure message quotes: "resource".
    var description: String { "resource" }
}

/// The adder game with a catalog that never loads; every other member forwards to ``AdderGame``.
enum LiftBrokenGame: PuzzleSessionGame {
    typealias Codes = AdderCodes
    typealias Rules = AdderRules
    typealias Action = AdderAction
    typealias Level = AdderLevel
    typealias Catalog = AdderCatalog
    typealias Play = AdderPlay
    typealias State = AdderState

    static var playKeys: Set<String> { AdderGame.playKeys }

    static func loadCatalog() throws -> AdderCatalog {
        throw LiftCatalogError()
    }

    static func level(_ id: String, in catalog: AdderCatalog) -> AdderLevel? {
        AdderGame.level(id, in: catalog)
    }

    static func playObject(_ state: AdderState, aided: Bool) -> [String: Any] {
        AdderGame.playObject(state, aided: aided)
    }

    static func state(from object: [String: Any], level: AdderLevel)
        throws(PuzzleSaveRefusal<AdderCodes>) -> AdderState {
        try AdderGame.state(from: object, level: level)
    }

    static func freshPlay(_ level: AdderLevel) -> AdderPlay {
        AdderGame.freshPlay(level)
    }

    static func restoredPlay(_ level: AdderLevel, _ state: AdderState) -> AdderPlay? {
        AdderGame.restoredPlay(level, state)
    }

    static func state(of play: AdderPlay) -> AdderState {
        AdderGame.state(of: play)
    }

    static func level(of play: AdderPlay) -> AdderLevel {
        AdderGame.level(of: play)
    }

    static func verifies(_ solution: KeptSolution<AdderAction>, level: AdderLevel) -> Bool {
        AdderGame.verifies(solution, level: level)
    }

    static func reconcile(_ kept: [KeptSolution<AdderAction>], catalog: AdderCatalog)
        -> (kept: [KeptSolution<AdderAction>], dropped: Int) {
        AdderGame.reconcile(kept, catalog: catalog)
    }

    static func perform(_ action: AdderAction, on play: inout AdderPlay) -> PuzzleMoveResult {
        AdderGame.perform(action, on: &play)
    }

    static func end(of state: AdderState) -> PuzzleEnd? {
        AdderGame.end(of: state)
    }

    static func movesSpent(_ state: AdderState) -> Int {
        AdderGame.movesSpent(state)
    }

    static func fingerprint(_ state: AdderState) -> String {
        AdderGame.fingerprint(state)
    }
}

/// ``LiftBrokenGame`` as a `PuzzleExperienceCore`; its `prepare` always fails.
struct LiftBrokenCore: PuzzleExperienceCore {
    typealias Game = LiftBrokenGame

    var session: PuzzleSession<LiftBrokenGame>
    /// The quality tier, always 0 (one tier); declared as every game declares its own.
    private(set) var qualityTier: Int = 0

    init(session: PuzzleSession<LiftBrokenGame>) {
        self.session = session
    }

    static var digestDomain: String { "tt-g08.lift-broken.v2" }
    static var gameControls: [ExperienceControl] { [ExperienceControl(id: "adder.add", ranges: [1...9])] }
    static var displayName: String { "Lift Broken" }
    static var firstLevelID: String { "ad-001" }

    static func playAction(_ control: String, _ values: [Int], tick: Int) -> AdderAction? {
        LiftCore.playAction(control, values, tick: tick)
    }
}

// MARK: - Tests

@Suite struct PuzzleExperienceCoreTests {
    fileprivate typealias Refusal = PuzzleSaveRefusal<AdderCodes>

    // MARK: Helpers

    /// The digest of `core` under a fixed builder domain.
    fileprivate static func digest<Core: ExperienceCore>(_ core: Core) throws -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: "tt-lift")
        try core.writeDigest(into: &builder)
        return builder.finish()
    }

    /// Applies `control` with `values` at `step` and expects it accepted.
    fileprivate static func accept(_ core: inout LiftCore, _ control: String, _ values: [Double], step: Int) {
        let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: step))
        #expect(result == ActionResult.accepted, "\(control) \(values) should be accepted")
    }

    /// A prepared core with "ad-001" solved by adding 1 and 2 (kept), "ad-002" opened and 2 added, three hints
    /// taken and the settings changed.
    fileprivate static func played() async throws -> LiftCore {
        var core: LiftCore = try await LiftCore.prepare(seed: 11)
        accept(&core, "adder.add", [1], step: 1)
        accept(&core, "adder.add", [2], step: 2)
        accept(&core, "play.commit", [], step: 3)
        accept(&core, "level.open", [2], step: 4)
        accept(&core, "adder.add", [2], step: 1)
        for step in 5...7 {
            accept(&core, "hint.next", [], step: step)
        }
        accept(&core, "settings.tutorial", [0], step: 8)
        accept(&core, "settings.clues", [2], step: 9)
        return core
    }

    // MARK: Controls

    @Test func controlsAreTheGameControlsThenTheElevenTailIDs() {
        let tail: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        var tailIDs: [String] = []
        for control in tail {
            tailIDs.append(control.id)
        }
        #expect(tailIDs == ["play.undo", "play.redo", "play.restart", "play.commit", "level.open", "hint.next",
                            "watch.start", "watch.step", "watch.stop", "settings.tutorial", "settings.clues"])
        #expect(LiftCore.controls == LiftCore.gameControls + tail)
        var ids: [String] = []
        for control in LiftCore.controls {
            ids.append(control.id)
        }
        #expect(ids == ["adder.add"] + tailIDs)
        #expect(LiftCore.controls.count == 12)
    }

    // MARK: Prepare

    @Test func prepareOnAFailingCatalogGivesTheNamedMessageAndTheErrorsCode() async {
        do {
            _ = try await LiftBrokenCore.prepare(seed: 3)
            Issue.record("prepare should fail on a catalog that does not load")
        } catch {
            let failure: ExperienceFailure? = error as? ExperienceFailure
            #expect(failure?.code == "tt-g08.lift-curriculum")
            #expect(failure?.message == "Lift Broken catalog: resource")
            #expect(failure?.message == "Lift Broken catalog: \(LiftCatalogError())")
        }
    }

    @Test func prepareOpensTheFirstLevelFresh() async throws {
        let core: LiftCore = try await LiftCore.prepare(seed: 5)
        let opening: PuzzleSession<AdderGame> = try #require(PuzzleSession<AdderGame>.opening(
            catalog: AdderCatalog.standard))
        #expect(core.session.save == opening.save)
        #expect(core.qualityTier == 0)
    }

    // MARK: Apply

    @Test func aValueOfTwoAndAHalfIsRefusedNotWholeAndChangesNothing() async throws {
        var core: LiftCore = try await LiftCore.prepare(seed: 1)
        let before: StateDigest = try Self.digest(core)
        let saved: PuzzleSave<AdderGame> = core.session.save
        let result: ActionResult = core.apply(ExperienceAction(control: "adder.add", values: [2.5], step: 1))
        #expect(result == ActionResult.rejected(.rule(code: "tt-g08.not-whole")))
        #expect(try Self.digest(core) == before)
        #expect(core.session.save == saved)
    }

    // MARK: Reset

    @Test func resetEqualsAFreshPrepareAndKeepsTheQualityTier() async throws {
        var core: LiftCore = try await Self.played()
        core.setQualityTier(2)
        #expect(core.qualityTier == 2)
        let fresh: LiftCore = try await LiftCore.prepare(seed: 11)
        #expect(try Self.digest(core) != Self.digest(fresh))
        core.reset()
        #expect(core.qualityTier == 2)
        #expect(core.session.save == fresh.session.save)
        #expect(try Self.digest(core) == Self.digest(fresh))
        #expect(core.session.hintLevel == 0)
        #expect(core.session.watchPosition == nil)
        #expect(core.session.dropped == 0)
    }

    // MARK: Snapshot

    @Test func snapshotThenRestoreGivesTheSameDigest() async throws {
        let core: LiftCore = try await Self.played()
        let payload: Data = try core.snapshotPayload()
        #expect(payload == core.session.save.encoded())
        let restored: LiftCore = try LiftCore.restore(payload: payload, seed: 11)
        #expect(try Self.digest(restored) == Self.digest(core))
        #expect(restored.session.save == core.session.save)
        #expect(try restored.snapshotPayload() == payload)
    }

    // MARK: Digest

    @Test func theDigestIgnoresTheSettings() async throws {
        var core: LiftCore = try await LiftCore.prepare(seed: 2)
        let before: StateDigest = try Self.digest(core)
        let settings: GuideSettings = core.session.settings
        Self.accept(&core, "settings.tutorial", [0], step: 1)
        Self.accept(&core, "settings.clues", [1], step: 2)
        #expect(core.session.settings != settings)
        #expect(try Self.digest(core) == before)
        Self.accept(&core, "settings.clues", [2], step: 3)
        #expect(try Self.digest(core) == before)
    }

    // MARK: Restore check

    @Test func checkOfValidReturns() throws {
        try Refusal.check(PlayRestoreCheck.valid)
    }

    @Test func checkOfInvalidPlayAndStatusMismatchThrowTheirCases() {
        #expect(throws: Refusal.invalidPlay) {
            try Refusal.check(PlayRestoreCheck.invalidPlay)
        }
        #expect(throws: Refusal.statusMismatch) {
            try Refusal.check(PlayRestoreCheck.statusMismatch)
        }
        #expect(Refusal.invalidPlay.code == "tt-g08.save.invalidPlay")
        #expect(Refusal.statusMismatch.code == "tt-g08.save.statusMismatch")
    }

    // MARK: Guide records (T-R03G1608-004)

    /// `Core.recordsGuide` as shared code reads it, through the protocol.
    fileprivate static func recordsGuide<Core: PuzzleExperienceCore>(_ core: Core.Type) -> Bool {
        Core.recordsGuide
    }

    @Test func recordsGuideIsFalseByDefault() {
        #expect(!Self.recordsGuide(LiftCore.self))
        #expect(!Self.recordsGuide(LiftBrokenCore.self))
        let tail: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        #expect(LiftCore.controls == LiftCore.gameControls + tail)
        #expect(LiftCore.controls.count == 12)
        for control in LiftCore.controls { #expect(!control.id.hasPrefix("guide."), "\(control.id)") }
    }

    @Test func anOptedInCoreAppendsTheTwoGuideControls() async throws {
        #expect(Self.recordsGuide(LiftGuideCore.self))
        let controls: [ExperienceControl] = LiftGuideCore.controls
        #expect(controls.count == 14)
        #expect(Array(controls.prefix(12)) == LiftCore.controls, "the list of before is the prefix")
        #expect(Array(controls.suffix(2)) == PuzzleCoreParts.guideControls(finishedStep: AdderRules.finishedStep))
        // The records reach the session through the core.
        var core: LiftGuideCore = try await LiftGuideCore.prepare(seed: 1)
        let before: StateDigest = try Self.digest(core)
        let stepped: ActionResult = core.apply(ExperienceAction(control: "guide.step", values: [2], step: 1))
        #expect(stepped == ActionResult.accepted)
        #expect(core.session.progress.tutorialStep == 2)
        #expect(try Self.digest(core) != before)
        let carded: ActionResult = core.apply(ExperienceAction(control: "guide.card", values: [], step: 2))
        #expect(carded == ActionResult.accepted)
        let above: ActionResult = core.apply(ExperienceAction(control: "guide.step", values: [3], step: 3))
        #expect(above.code == "action.out-of-range", "the finished step of the adder rules is 2")
    }

    @Test func anUndeclaredGuideControlIsUnknown() async throws {
        var core: LiftCore = try await LiftCore.prepare(seed: 1)
        let before: StateDigest = try Self.digest(core)
        let saved: PuzzleSave<AdderGame> = core.session.save
        let requests: [(control: String, values: [Double])] = [(control: "guide.card", values: []),
                                                               (control: "guide.step", values: [1])]
        for request in requests {
            let result: ActionResult = core.apply(ExperienceAction(control: request.control, values: request.values,
                                                                   step: 1))
            #expect(result == ActionResult.rejected(.unknownControl(request.control)))
            #expect(result.code == "action.unknown-control", "\(request.control)")
            #expect(try Self.digest(core) == before, "\(request.control)")
            #expect(core.session.save == saved, "\(request.control)")
        }
    }
}

/// ``LiftCore`` opted in to the guide records (T-R03G1608-004): the same game, controls and play actions.
struct LiftGuideCore: PuzzleExperienceCore {
    typealias Game = AdderGame

    var session: PuzzleSession<AdderGame>
    /// The quality tier, always 0 (one tier); declared as every game declares its own.
    private(set) var qualityTier: Int = 0

    init(session: PuzzleSession<AdderGame>) {
        self.session = session
    }

    static var digestDomain: String { "tt-g08.lift-guide.v2" }
    static var gameControls: [ExperienceControl] { LiftCore.gameControls }
    static var displayName: String { "Lift Guide" }
    static var firstLevelID: String { "ad-001" }
    static var recordsGuide: Bool { true }

    static func playAction(_ control: String, _ values: [Int], tick: Int) -> AdderAction? {
        LiftCore.playAction(control, values, tick: tick)
    }
}
