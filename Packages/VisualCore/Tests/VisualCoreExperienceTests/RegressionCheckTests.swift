// RegressionCheckTests — feature R03-G03-09 T-R03G0309-003 (agent A) (FR-R03G0309-012; research D9): the shared
// regression checker skeleton. The catalog item and digest part strings; a matching digest gives only the entries'
// failures; a different digest puts `level catalog digest` in its sorted place; `entry(level:failing:)` reports each
// failed part once, sorted. Byte-identity with the games: Ripple Clockwork's and Harmonic Helix's current
// `check(catalog:digest:)` / `check(entry:)` bodies are copied below as private reference functions over in-memory
// fake entries (the replay result and the solve result stand in for the game calls) and compared with the shared
// skeleton across passing, single-part, multi-part and digest cases. Explicit types, plain loops; no clock, no random
// source.
//
// R03-G04-09 T-R03G0409-003 (agent A) (research D9, lift L2): `RegressionCheck.replay` on a tiny test-only play (a
// counter tuned by ±n toward a target, refused on a stale tick, a zero step or after the level ended): an accepted
// witness returns the final play with its ticks 0, 1, 2, … and the commit at the next tick; a refused action, a
// refused commit, an unsolved commit and a wrong move count give nil; and the replay loops of Prism Symphony (a
// ready action list), Ripple Clockwork (moves mapped with their tick) and Harmonic Helix (turns at ticks 0, 1, 2, …),
// copied below as private reference functions over the tiny play, give the same final states through closures.
import Testing
import VisualCoreExperience

/// A fake Ripple Clockwork catalog entry: the result of the witness replay (nil when it fails) and of the solve
/// (nil when undecided, unsolvable or refused) stand in for the game calls.
private struct FakeRippleEntry {
    let id: String
    let replayed: [Int]?
    let budget: Int
    let moveCount: Int
    let target: [Int]
    let solved: (moves: Int, target: [Int])?
}

/// A fake Harmonic Helix catalog entry (Helix names the stored count `moves` and the final state `steps`).
private struct FakeHelixEntry {
    let id: String
    let replayed: [Int]?
    let budget: Int
    let moves: Int
    let target: [Int]
    let solved: (moves: Int, target: [Int])?
}

// MARK: Reference copies of the games' current bodies

/// Ripple's `check(entry:)` body (RippleClockworkRegression.swift 59-79) over a fake entry.
private func rippleReferenceEntry(_ entry: FakeRippleEntry) -> [RegressionFailure] {
    var parts: [String] = []
    let replayed: [Int]? = entry.replayed
    if replayed == nil { parts.append("witness") }
    if entry.budget < entry.moveCount { parts.append("budget") }
    var targetDiffers: Bool = false
    if let settings = replayed, settings != entry.target { targetDiffers = true }
    switch entry.solved {
    case .some(let answer):
        if answer.moves != entry.moveCount { parts.append("fewest") }
        if answer.target != entry.target { targetDiffers = true }
    case .none:
        parts.append("fewest")
    }
    if targetDiffers { parts.append("target") }
    var failures: [RegressionFailure] = []
    for part in parts { failures.append(RegressionFailure(level: entry.id, part: part)) }
    failures.sort()
    return failures
}

/// Ripple's `check(catalog:digest:)` body (RippleClockworkRegression.swift 42-52) over fake entries.
private func rippleReferenceCatalog(_ entries: [FakeRippleEntry], recomputed: String,
                                    digest: String) -> [RegressionFailure] {
    var failures: [RegressionFailure] = []
    if recomputed != digest {
        failures.append(RegressionFailure(level: "catalog", part: "digest"))
    }
    for entry in entries {
        failures.append(contentsOf: rippleReferenceEntry(entry))
    }
    failures.sort()
    return failures
}

/// Helix's `check(entry:)` body (HarmonicHelixRegression.swift 64-85) over a fake entry.
private func helixReferenceEntry(_ entry: FakeHelixEntry) -> [RegressionFailure] {
    var parts: [String] = []
    let replayed: [Int]? = entry.replayed
    if replayed == nil { parts.append("witness") }
    if entry.budget < entry.moves { parts.append("budget") }
    var targetDiffers: Bool = false
    if let steps = replayed, steps != entry.target { targetDiffers = true }
    switch entry.solved {
    case .some(let answer):
        if answer.moves != entry.moves { parts.append("fewest") }
        if answer.target != entry.target { targetDiffers = true }
    case .none:
        parts.append("fewest")
    }
    if targetDiffers { parts.append("target") }
    var failures: [RegressionFailure] = []
    for part in parts { failures.append(RegressionFailure(level: entry.id, part: part)) }
    failures.sort()
    return failures
}

/// Helix's `check(catalog:digest:)` body (HarmonicHelixRegression.swift 48-58) over fake entries.
private func helixReferenceCatalog(_ entries: [FakeHelixEntry], recomputed: String,
                                   digest: String) -> [RegressionFailure] {
    var failures: [RegressionFailure] = []
    if recomputed != digest {
        failures.append(RegressionFailure(level: "catalog", part: "digest"))
    }
    for entry in entries {
        failures.append(contentsOf: helixReferenceEntry(entry))
    }
    failures.sort()
    return failures
}

// MARK: The games' entries through the shared skeleton

/// Whether the target part fails: the replay solved to another state, or the solver's target differs.
private func targetDiffers(replayed: [Int]?, solved: (moves: Int, target: [Int])?, target: [Int]) -> Bool {
    if let state = replayed, state != target { return true }
    if let answer = solved, answer.target != target { return true }
    return false
}

/// A Ripple entry checked through `RegressionCheck.entry(level:failing:)`, parts in Ripple's check order.
private func rippleShared(_ entry: FakeRippleEntry) -> [RegressionFailure] {
    let fewest: Bool = entry.solved == nil || entry.solved?.moves != entry.moveCount
    let target: Bool = targetDiffers(replayed: entry.replayed, solved: entry.solved, target: entry.target)
    let parts: [(part: String, failed: Bool)] = [
        (part: "witness", failed: entry.replayed == nil),
        (part: "budget", failed: entry.budget < entry.moveCount),
        (part: "fewest", failed: fewest),
        (part: "target", failed: target)
    ]
    return RegressionCheck.entry(level: entry.id, failing: parts)
}

/// A Helix entry checked through `RegressionCheck.entry(level:failing:)`, parts in Helix's check order.
private func helixShared(_ entry: FakeHelixEntry) -> [RegressionFailure] {
    let fewest: Bool = entry.solved == nil || entry.solved?.moves != entry.moves
    let target: Bool = targetDiffers(replayed: entry.replayed, solved: entry.solved, target: entry.target)
    let parts: [(part: String, failed: Bool)] = [
        (part: "witness", failed: entry.replayed == nil),
        (part: "budget", failed: entry.budget < entry.moves),
        (part: "fewest", failed: fewest),
        (part: "target", failed: target)
    ]
    return RegressionCheck.entry(level: entry.id, failing: parts)
}

/// The texts of `failures`, in order.
private func texts(_ failures: [RegressionFailure]) -> [String] {
    var result: [String] = []
    for failure in failures { result.append(failure.text) }
    return result
}

@Suite struct RegressionCheckTests {
    /// A passing Ripple-shaped fake level `index` (1-based): target [5], 4 moves, budget 6.
    private static func ripple(_ index: Int, replayed: [Int]? = [5], budget: Int = 6, moveCount: Int = 4,
                               target: [Int] = [5],
                               solved: (moves: Int, target: [Int])? = (moves: 4, target: [5])) -> FakeRippleEntry {
        let id: String = index < 10 ? "rc-00" + String(index) : "rc-0" + String(index)
        return FakeRippleEntry(id: id, replayed: replayed, budget: budget, moveCount: moveCount, target: target,
                               solved: solved)
    }

    /// A passing Helix-shaped fake level `index` (1-based): target [1, 2], 3 moves, budget 5.
    private static func helix(_ index: Int, replayed: [Int]? = [1, 2], budget: Int = 5, moves: Int = 3,
                              target: [Int] = [1, 2],
                              solved: (moves: Int, target: [Int])? = (moves: 3, target: [1, 2])) -> FakeHelixEntry {
        let id: String = index < 10 ? "hh-00" + String(index) : "hh-0" + String(index)
        return FakeHelixEntry(id: id, replayed: replayed, budget: budget, moves: moves, target: target,
                              solved: solved)
    }

    /// Ripple-shaped fake catalogs: passing, each alteration kind of the Ripple regression tests, and a mix.
    private static func rippleCases() -> [[FakeRippleEntry]] {
        [
            [ripple(1), ripple(2)],
            // geometry: no setting holds the nodes, so the replay and the solve both fail
            [ripple(1, replayed: nil, solved: nil), ripple(2)],
            // budget below the move count: the replay refuses the last move too
            [ripple(1), ripple(37, replayed: nil, budget: 3)],
            // witness move reversed: only the replay fails
            [ripple(1, replayed: nil), ripple(2)],
            // target one step off: both the replay's and the solver's target differ
            [ripple(1, target: [6]), ripple(2)],
            // move count one above the moves: the count check and the re-solve count
            [ripple(1, replayed: nil, moveCount: 5), ripple(2)],
            // every part on two levels, given out of order
            [ripple(12, replayed: nil, budget: 0, target: [9], solved: (moves: 2, target: [7])),
             ripple(3, replayed: [4], solved: (moves: 4, target: [4]))]
        ]
    }

    /// Helix-shaped fake catalogs: passing, each alteration kind of the Helix regression tests, and a mix.
    private static func helixCases() -> [[FakeHelixEntry]] {
        [
            [helix(1), helix(2)],
            [helix(1, replayed: nil, solved: nil), helix(2)],
            [helix(1), helix(37, replayed: nil, budget: 2)],
            [helix(1, replayed: nil), helix(2)],
            [helix(1, target: [1, 3]), helix(2)],
            [helix(1, replayed: [1, 3], solved: (moves: 3, target: [1, 3])), helix(2)],
            [helix(40, replayed: nil, budget: 1, solved: (moves: 4, target: [2, 2])),
             helix(5, solved: (moves: 2, target: [1, 2]))]
        ]
    }

    @Test func theCatalogItemAndDigestPartAreFixed() {
        #expect(RegressionCheck.catalogItem == "catalog")
        #expect(RegressionCheck.digestPart == "digest")
    }

    @Test func aMatchingDigestGivesOnlyTheEntryFailures() {
        let entries: [[RegressionFailure]] = [
            [RegressionFailure(level: "rc-002", part: "witness")],
            [],
            [RegressionFailure(level: "rc-001", part: "budget"), RegressionFailure(level: "rc-001", part: "target")]
        ]
        let failures: [RegressionFailure] = RegressionCheck.catalog(entries, digest: "ab12", pinned: "ab12",
                                                                    check: { (entry: [RegressionFailure]) in entry })
        #expect(texts(failures) == ["level rc-001 budget", "level rc-001 target", "level rc-002 witness"])
        let none: [RegressionFailure] = RegressionCheck.catalog([[RegressionFailure]](), digest: "x", pinned: "x",
                                                                check: { (entry: [RegressionFailure]) in entry })
        #expect(none.isEmpty)
    }

    @Test func aDifferentDigestIsReportedInSortedPlace() {
        let entries: [[RegressionFailure]] = [
            [RegressionFailure(level: "hh-010", part: "fewest")],
            [RegressionFailure(level: "hh-001", part: "witness")]
        ]
        let failures: [RegressionFailure] = RegressionCheck.catalog(entries, digest: "ab12", pinned: "ab13",
                                                                    check: { (entry: [RegressionFailure]) in entry })
        #expect(texts(failures) == ["level catalog digest", "level hh-001 witness", "level hh-010 fewest"])
        // Plain string order: an id such as "a-001" sorts before "catalog".
        let early: [[RegressionFailure]] = [[RegressionFailure(level: "a-001", part: "budget")]]
        let mixed: [RegressionFailure] = RegressionCheck.catalog(early, digest: "1", pinned: "2",
                                                                 check: { (entry: [RegressionFailure]) in entry })
        #expect(texts(mixed) == ["level a-001 budget", "level catalog digest"])
    }

    @Test func entryReportsEachFailedPartOnceSorted() {
        let parts: [(part: String, failed: Bool)] = [
            (part: "witness", failed: true),
            (part: "budget", failed: false),
            (part: "target", failed: true),
            (part: "witness", failed: true),
            (part: "fewest", failed: true),
            (part: "budget", failed: true)
        ]
        let failures: [RegressionFailure] = RegressionCheck.entry(level: "rc-037", failing: parts)
        #expect(texts(failures) == [
            "level rc-037 budget", "level rc-037 fewest", "level rc-037 target", "level rc-037 witness"
        ])
        let passing: [(part: String, failed: Bool)] = [
            (part: "witness", failed: false), (part: "fewest", failed: false)
        ]
        #expect(RegressionCheck.entry(level: "rc-001", failing: passing).isEmpty)
        #expect(RegressionCheck.entry(level: "rc-001", failing: []).isEmpty)
    }

    @Test func rippleShapedCatalogsMatchRipplesCurrentAlgorithm() {
        let pins: [(recomputed: String, pinned: String)] = [(recomputed: "e32f", pinned: "e32f"),
                                                            (recomputed: "e32f", pinned: "e32e")]
        for entries in Self.rippleCases() {
            for pin in pins {
                let expected: [RegressionFailure] = rippleReferenceCatalog(entries, recomputed: pin.recomputed,
                                                                           digest: pin.pinned)
                let shared: [RegressionFailure] = RegressionCheck.catalog(entries, digest: pin.recomputed,
                                                                          pinned: pin.pinned, check: rippleShared)
                #expect(shared == expected)
            }
            for entry in entries {
                #expect(rippleShared(entry) == rippleReferenceEntry(entry))
            }
        }
        // Spot checks of the reference itself: the parts each alteration implies.
        let cases: [[FakeRippleEntry]] = Self.rippleCases()
        #expect(texts(rippleShared(cases[1][0])) == ["level rc-001 fewest", "level rc-001 witness"])
        #expect(texts(rippleShared(cases[2][1])) == ["level rc-037 budget", "level rc-037 witness"])
        #expect(texts(rippleShared(cases[4][0])) == ["level rc-001 target"])
    }

    @Test func helixShapedCatalogsMatchHelixsCurrentAlgorithm() {
        let pins: [(recomputed: String, pinned: String)] = [(recomputed: "de1d", pinned: "de1d"),
                                                            (recomputed: "de1d", pinned: "de1e")]
        for entries in Self.helixCases() {
            for pin in pins {
                let expected: [RegressionFailure] = helixReferenceCatalog(entries, recomputed: pin.recomputed,
                                                                          digest: pin.pinned)
                let shared: [RegressionFailure] = RegressionCheck.catalog(entries, digest: pin.recomputed,
                                                                          pinned: pin.pinned, check: helixShared)
                #expect(shared == expected)
            }
            for entry in entries {
                #expect(helixShared(entry) == helixReferenceEntry(entry))
            }
        }
        let cases: [[FakeHelixEntry]] = Self.helixCases()
        #expect(texts(helixShared(cases[5][0])) == ["level hh-001 target"])
        #expect(texts(helixShared(cases[6][0])) == [
            "level hh-040 budget", "level hh-040 fewest", "level hh-040 target", "level hh-040 witness"
        ])
    }
}

// MARK: Witness replay (R03-G04-09, lift L2)

/// Why the tiny play refuses an action.
private enum TinyRejection: Error, Equatable {
    case staleTick
    case zeroStep
    case ended
}

/// The status of the tiny play.
private enum TinyStatus: Equatable {
    case playing
    case solved
    case failed
}

/// An action of the tiny play: move the counter by `by` at `tick`, or commit at `tick`.
private enum TinyAction: Equatable {
    case step(by: Int, tick: Int)
    case commit(tick: Int)

    var tick: Int {
        switch self {
        case .step(_, let tick), .commit(let tick): tick
        }
    }
}

/// A test-only play: a counter from 0 toward `target`; a step moves it and spends one move, a commit solves when the
/// counter is on the target (failed otherwise); every accepted action records its tick.
private struct TinyPlay {
    let target: Int
    var value: Int = 0
    var movesSpent: Int = 0
    var status: TinyStatus = .playing
    var ticks: [Int] = []

    init(target: Int) {
        self.target = target
    }

    mutating func apply(_ action: TinyAction) -> Result<TinyStatus, TinyRejection> {
        if status != .playing { return .failure(.ended) }
        if let last = ticks.last, action.tick < last { return .failure(.staleTick) }
        switch action {
        case .step(let by, _):
            if by == 0 { return .failure(.zeroStep) }
            value += by
            movesSpent += 1
        case .commit:
            status = value == target ? .solved : .failed
        }
        ticks.append(action.tick)
        return .success(status)
    }
}

/// Prism's `replay(_:)` loop (PrismSymphonyRegression.swift 99-108) over the tiny play: ready actions, the commit at
/// `actions.count`.
private func prismReferenceReplay(target: Int, actions: [TinyAction], fewest: Int) -> Int? {
    var play: TinyPlay = TinyPlay(target: target)
    for action in actions {
        if case .failure = play.apply(action) { return nil }
    }
    if case .failure = play.apply(.commit(tick: actions.count)) { return nil }
    guard play.status == .solved, play.movesSpent == fewest else { return nil }
    return play.value
}

/// Ripple's `replay(_:)` loop (RippleClockworkRegression.swift 81-93) over the tiny play: the count guard, each move
/// mapped with its tick, the commit at the next tick. Helix's loop (HarmonicHelixRegression.swift 88-99) is the same
/// with its turn action, so it is checked through this reference too.
private func rippleReferenceReplay(target: Int, moves: [Int], moveCount: Int) -> Int? {
    guard moves.count == moveCount else { return nil }
    var play: TinyPlay = TinyPlay(target: target)
    var tick: Int = 0
    for move in moves {
        if case .failure = play.apply(.step(by: move, tick: tick)) { return nil }
        tick += 1
    }
    if case .failure = play.apply(.commit(tick: tick)) { return nil }
    guard play.status == .solved, play.movesSpent == moveCount else { return nil }
    return play.value
}

/// The shared replay over the tiny play with step moves.
private func sharedReplay(target: Int, moves: [Int], expected: Int) -> TinyPlay? {
    RegressionCheck.replay(from: TinyPlay(target: target), moves: moves,
                           action: { (move: Int, tick: Int) -> TinyAction in .step(by: move, tick: tick) },
                           commit: { (tick: Int) -> TinyAction in .commit(tick: tick) },
                           apply: { (play: inout TinyPlay, action: TinyAction) -> Result<TinyStatus, TinyRejection> in
                               play.apply(action)
                           },
                           solved: { (play: TinyPlay) -> Bool in play.status == .solved },
                           movesSpent: { (play: TinyPlay) -> Int in play.movesSpent }, expected: expected)
}

/// Ripple's and Helix's replay through the shared one: the count guard kept, the final value read from the play.
private func rippleSharedReplay(target: Int, moves: [Int], moveCount: Int) -> Int? {
    guard moves.count == moveCount else { return nil }
    return sharedReplay(target: target, moves: moves, expected: moveCount)?.value
}

/// Prism's replay through the shared one: the ready actions passed as moves, each kept as it is.
private func prismSharedReplay(target: Int, actions: [TinyAction], fewest: Int) -> Int? {
    let play: TinyPlay? = RegressionCheck.replay(
        from: TinyPlay(target: target), moves: actions,
        action: { (action: TinyAction, _: Int) -> TinyAction in action },
        commit: { (tick: Int) -> TinyAction in .commit(tick: tick) },
        apply: { (play: inout TinyPlay, action: TinyAction) -> Result<TinyStatus, TinyRejection> in
            play.apply(action)
        },
        solved: { (play: TinyPlay) -> Bool in play.status == .solved },
        movesSpent: { (play: TinyPlay) -> Int in play.movesSpent }, expected: fewest)
    return play?.value
}

@Suite struct RegressionCheckReplayTests {
    @Test func anAcceptedWitnessGivesTheFinalPlayAtTicksZeroOneTwo() {
        let play: TinyPlay? = sharedReplay(target: 4, moves: [1, 2, 1], expected: 3)
        #expect(play?.value == 4)
        #expect(play?.status == .solved)
        #expect(play?.movesSpent == 3)
        #expect(play?.ticks == [0, 1, 2, 3], "moves at 0, 1, 2 and the commit at 3")
        let empty: TinyPlay? = sharedReplay(target: 0, moves: [], expected: 0)
        #expect(empty?.ticks == [0], "a trivial witness commits at tick 0")
        #expect(empty?.status == .solved)
    }

    @Test func aRefusedActionOrCommitGivesNil() {
        #expect(sharedReplay(target: 2, moves: [1, 0, 1], expected: 3) == nil, "a zero step is refused")
        // A refused commit: the commit closure gives an action the play refuses (a zero step stands in).
        var calls: Int = 0
        let refusedCommit: TinyPlay? = RegressionCheck.replay(
            from: TinyPlay(target: 1), moves: [1],
            action: { (move: Int, tick: Int) -> TinyAction in .step(by: move, tick: tick) },
            commit: { (_: Int) -> TinyAction in .step(by: 0, tick: 5) },
            apply: { (play: inout TinyPlay, action: TinyAction) -> Result<TinyStatus, TinyRejection> in
                calls += 1
                return play.apply(action)
            },
            solved: { (play: TinyPlay) -> Bool in play.status == .solved },
            movesSpent: { (play: TinyPlay) -> Int in play.movesSpent }, expected: 1)
        #expect(refusedCommit == nil)
        #expect(calls == 2)
        // The remaining actions are not applied after a refusal.
        var applied: Int = 0
        let stopped: TinyPlay? = RegressionCheck.replay(
            from: TinyPlay(target: 3), moves: [0, 1, 1, 1],
            action: { (move: Int, tick: Int) -> TinyAction in .step(by: move, tick: tick) },
            commit: { (tick: Int) -> TinyAction in .commit(tick: tick) },
            apply: { (play: inout TinyPlay, action: TinyAction) -> Result<TinyStatus, TinyRejection> in
                applied += 1
                return play.apply(action)
            },
            solved: { (play: TinyPlay) -> Bool in play.status == .solved },
            movesSpent: { (play: TinyPlay) -> Int in play.movesSpent }, expected: 4)
        #expect(stopped == nil)
        #expect(applied == 1)
    }

    @Test func anUnsolvedCommitGivesNil() {
        #expect(sharedReplay(target: 5, moves: [1, 2], expected: 2) == nil, "the commit fails off the target")
    }

    @Test func aWrongMoveCountGivesNil() {
        #expect(sharedReplay(target: 3, moves: [1, 1, 1], expected: 2) == nil)
        #expect(sharedReplay(target: 3, moves: [1, 1, 1], expected: 4) == nil)
        #expect(sharedReplay(target: 3, moves: [1, 1, 1], expected: 3)?.value == 3)
    }

    @Test func rippleAndHelixShapedReplaysMatchTheirCurrentLoops() {
        let cases: [(target: Int, moves: [Int], moveCount: Int)] = [
            (target: 4, moves: [1, 2, 1], moveCount: 3),
            (target: 0, moves: [], moveCount: 0),
            (target: -2, moves: [-1, -1], moveCount: 2),
            (target: 4, moves: [1, 2, 1], moveCount: 2),
            (target: 4, moves: [1, 2, 1], moveCount: 4),
            (target: 4, moves: [1, 0, 3], moveCount: 3),
            (target: 5, moves: [1, 2, 1], moveCount: 3),
            (target: 2, moves: [3, -1], moveCount: 2)
        ]
        for item in cases {
            let expected: Int? = rippleReferenceReplay(target: item.target, moves: item.moves,
                                                       moveCount: item.moveCount)
            let shared: Int? = rippleSharedReplay(target: item.target, moves: item.moves, moveCount: item.moveCount)
            #expect(shared == expected, "target \(item.target) moves \(item.moves) count \(item.moveCount)")
        }
        #expect(rippleSharedReplay(target: 4, moves: [1, 2, 1], moveCount: 3) == 4)
        #expect(rippleSharedReplay(target: 4, moves: [1, 0, 3], moveCount: 3) == nil)
    }

    @Test func prismShapedReplaysMatchItsCurrentLoop() {
        let cases: [(target: Int, actions: [TinyAction], fewest: Int)] = [
            (target: 3, actions: [.step(by: 1, tick: 0), .step(by: 2, tick: 1)], fewest: 2),
            (target: 0, actions: [], fewest: 0),
            (target: 3, actions: [.step(by: 1, tick: 0), .step(by: 2, tick: 1)], fewest: 1),
            (target: 3, actions: [.step(by: 3, tick: 4)], fewest: 1),
            (target: 3, actions: [.step(by: 1, tick: 1), .step(by: 2, tick: 0)], fewest: 2),
            (target: 4, actions: [.step(by: 1, tick: 0), .step(by: 2, tick: 1)], fewest: 2),
            (target: 3, actions: [.step(by: 1, tick: 0), .commit(tick: 1), .step(by: 2, tick: 2)], fewest: 2)
        ]
        for item in cases {
            let expected: Int? = prismReferenceReplay(target: item.target, actions: item.actions, fewest: item.fewest)
            let shared: Int? = prismSharedReplay(target: item.target, actions: item.actions, fewest: item.fewest)
            #expect(shared == expected, "target \(item.target) fewest \(item.fewest)")
        }
        #expect(prismSharedReplay(target: 3, actions: [.step(by: 1, tick: 0), .step(by: 2, tick: 1)], fewest: 2) == 3)
        // An action ticked past its place leaves the commit stale: refused.
        #expect(prismSharedReplay(target: 3, actions: [.step(by: 3, tick: 4)], fewest: 1) == nil)
    }
}
