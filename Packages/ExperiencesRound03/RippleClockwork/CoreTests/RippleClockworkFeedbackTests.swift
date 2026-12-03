// RippleClockworkFeedbackTests — feature R03-G02-07 T-R03G0207-015 (agent E) (FR-R03G0207-005 … 007;
// SC-R03G0207-003, 004; US3 scenarios 1 … 7; edge cases "Hint on a solved or failed play", "Hint past the solver
// budget", "Unsolvable"; research D6, D7; contracts/guide.md §Ripple Clockwork). The feedback of Ripple Clockwork: one
// sentence per status kind from constructed statuses (numbers shown from 1; `playing` → nil), and plays that really
// produce each of the 5 kinds give the same sentences (5 of 5): solved (rc-001 at its witness target), a missed node
// (rc-001's catalog contrast from the target, and rc-002 committed at its start), a touched capsule (the setting of
// rc-022 nearest its start that holds every node but touches the capsule, found by judging its 128 settings in cost
// order, and rc-001 with a far sphere and a sphere around its node added, so the contact names capsule 2), out of
// moves (rc-001 with its budget spent on sets that keep dial 1 at its start) and impossible (rc-001 rebuilt with
// `certifiedImpossible`). Hint levels 1 … 3 on rc-001, rc-041 and rc-081 from their start and from fixed settings
// name the control, direction and target of the solver's witness from the current settings (dial forward and back,
// selector faster and slower); on all 100 catalog levels from their start, applying the level-3 hint (one `set` for
// a dial target, n `shift`s for a selector target) until it is "ready" and then committing solves within the budget
// (SC-004, `PROBE hint-solves 100/100`); the special hints (ready, not enough moves, solved, failed, no answer found
// by an unsolvable level) have their fixed sentences, and the undecided sentence is checked on the value alone (the
// hint API takes no solver budget, so no catalog-sized level reaches `undecided` within a short test); a hint never
// changes the play's state, fingerprint or move count.
// Assumption (contract): `ClockHintControl.dial(d)` and `.dialTarget(dial:)` carry the level's dial index (the index a
// `set` takes) and `.selector(k)` and `.selectorTarget(selector:)` the selector index (the index a `shift` takes);
// `ratio` is the allowed ratio value at the witness index. The texts number them from 1; the printed step number of a
// dial target is checked only by prefix.
// Explicit types, plain loops; one bounded solve per hint.
import Foundation
import Testing
import VisualCoreMath
@testable import RippleClockworkCore

@Suite struct RippleClockworkFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "The wave point holds in every node, in order: solved."
    static let outOfMovesText: String = "Out of moves — undo or restart to keep playing"
    static let noAnswerText: String = "This clockwork has no answer."
    static let readyText: String = "The clockwork is ready: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The clockwork is solved."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do throws(ClockCurriculumError) {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> ClockCurriculumEntry {
        let curriculum: ClockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The witness the solver finds from the play's current settings.
    static func witness(_ play: RippleClockworkPlay) throws -> ClockWitness {
        let result: ClockSolveResult = try RippleClockworkSolver.solve(play.level, start: play.state.settings)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: RippleClockworkAction, to play: inout RippleClockworkPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// Sets the dials of `play` to `dials` (one set per differing dial) from `tick` on; returns the next free tick.
    static func setDials(_ dials: [Int], on play: inout RippleClockworkPlay, from tick: Int) -> Int {
        var next: Int = tick
        for dial in 0..<dials.count where play.state.settings.dialSteps[dial] != dials[dial] {
            apply(.set(dial: dial, step: dials[dial], tick: next), to: &play)
            next += 1
        }
        return next
    }

    /// Shifts the selectors of `play` to `indices` (one shift per place) from `tick` on; returns the next free tick.
    static func shiftSelectors(_ indices: [Int], on play: inout RippleClockworkPlay, from tick: Int) -> Int {
        var next: Int = tick
        for selector in 0..<indices.count {
            let delta: Int = indices[selector] - play.state.settings.ratioIndices[selector]
            let sign: Int = delta > 0 ? 1 : -1
            for _ in 0..<abs(delta) {
                apply(.shift(selector: selector, by: sign, tick: next), to: &play)
                next += 1
            }
        }
        return next
    }

    /// A play of `entry` set to its witness target, not committed; returns the next free tick.
    static func atTarget(_ entry: ClockCurriculumEntry) -> (RippleClockworkPlay, Int) {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        var tick: Int = setDials(entry.target.dialSteps, on: &play, from: 1)
        tick = shiftSelectors(entry.target.ratioIndices, on: &play, from: tick)
        return (play, tick)
    }

    /// A play of `level` with `moves` moves spent on sets that keep dial 0 at its start; returns the next free tick.
    static func spending(_ level: RippleClockworkLevel, moves: Int) -> (RippleClockworkPlay, Int) {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
        let start: Int = play.state.settings.dialSteps[0]
        var tick: Int = 1
        while tick <= moves {
            apply(.set(dial: 0, step: start, tick: tick), to: &play)
            tick += 1
        }
        return (play, moves + 1)
    }

    /// `level` rebuilt with other nodes, volumes or certificate.
    static func rebuilt(_ level: RippleClockworkLevel, id: String, nodes: [ClockNode]? = nil,
                        volumes: [ClockVolume]? = nil,
                        certifiedImpossible: Bool = false) throws -> RippleClockworkLevel {
        try RippleClockworkLevel(id: id, gears: level.gears, dials: level.dials, ratios: level.ratios,
                                 nodes: nodes ?? level.nodes, volumes: volumes ?? level.volumes,
                                 budget: level.budget, certifiedImpossible: certifiedImpossible)
    }

    /// The hint at `ladder`, checked not to change the play.
    static func hint(_ ladder: Int, _ play: RippleClockworkPlay) -> ClockHint {
        let before: RippleClockworkState = play.state
        let hint: ClockHint = ClockFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        return hint
    }

    // MARK: Status sentences (SC-R03G0207-003, FR-R03G0207-005)

    @Test func everyStatusKindHasItsSentence() {
        let cases: [(ClockStatus, String)] = [
            (.solved, Self.solvedText),
            (.blocked(.missedNode(order: 1, tick: 290)), "The wave point misses node 2 at tick 290."),
            (.blocked(.missedNode(order: 0, tick: 0)), "The wave point misses node 1 at tick 0."),
            (.blocked(.missedNode(order: 3, tick: 511)), "The wave point misses node 4 at tick 511."),
            (.blocked(.touchedVolume(VolumeContact(tick: 37, subTick: 0, volume: 0))),
             "The wave point touches capsule 1 at tick 37."),
            (.blocked(.touchedVolume(VolumeContact(tick: 400, subTick: 5, volume: 3))),
             "The wave point touches capsule 4 at tick 400."),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noAnswerText),
        ]
        var kinds: Set<String> = []
        for (status, sentence) in cases {
            #expect(ClockFeedback.sentence(for: status) == sentence, "\(status)")
            switch status {
            case .solved: kinds.insert("solved")
            case .blocked(.missedNode): kinds.insert("missedNode")
            case .blocked(.touchedVolume): kinds.insert("touchedVolume")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            case .playing: break
            }
        }
        #expect(kinds.count == 5, "5 of 5 status kinds")
        #expect(ClockFeedback.sentence(for: .playing) == nil, "no sentence while playing")
        #expect(ClockFeedback.nothingToAcknowledge == "Nothing to acknowledge.")
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let first: ClockCurriculumEntry = try Self.entry("rc-001")
        var kinds: Set<String> = []
        // Solved: the witness target committed.
        let solvedStart: (RippleClockworkPlay, Int) = Self.atTarget(first)
        var solved: RippleClockworkPlay = solvedStart.0
        Self.apply(.commit(tick: solvedStart.1), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(ClockFeedback.sentence(for: solved.state.status) == Self.solvedText)
        if solved.state.status == .solved { kinds.insert("solved") }

        // A missed node: the catalog contrast turned from the target, then committed.
        let contrast: ClockContrast = try #require(first.contrast)
        let missedStart: (RippleClockworkPlay, Int) = Self.atTarget(first)
        var missed: RippleClockworkPlay = missedStart.0
        let next: Int = missedStart.1
        Self.apply(.turn(dial: contrast.move.control, by: contrast.move.delta, tick: next), to: &missed)
        Self.apply(.commit(tick: next + 1), to: &missed)
        #expect(missed.state.status == .blocked(contrast.reason))
        if case .blocked(.missedNode(let order, let tick)) = missed.state.status {
            #expect(ClockFeedback.sentence(for: missed.state.status)
                    == "The wave point misses node \(order + 1) at tick \(tick).")
            kinds.insert("missedNode")
        } else {
            Issue.record("rc-001 contrast gives \(missed.state.status)")
        }
        // rc-002 committed at its start misses a node too.
        let secondEntry: ClockCurriculumEntry = try Self.entry("rc-002")
        var second: RippleClockworkPlay = RippleClockworkPlay(level: secondEntry.level)
        Self.apply(.commit(tick: 1), to: &second)
        if case .blocked(.missedNode(let order, let tick)) = second.state.status {
            #expect(ClockFeedback.sentence(for: second.state.status)
                    == "The wave point misses node \(order + 1) at tick \(tick).")
        } else {
            Issue.record("rc-002 start commit gives \(second.state.status)")
        }

        // A touched capsule (catalog): rc-022's nearest setting that holds every node but touches the capsule.
        if let touched = try Self.touchedCapsulePlay("rc-022") {
            if case .blocked(.touchedVolume(let contact)) = touched.state.status {
                #expect(ClockFeedback.sentence(for: touched.state.status)
                        == "The wave point touches capsule \(contact.volume + 1) at tick \(contact.tick).")
                kinds.insert("touchedVolume")
            } else {
                Issue.record("rc-022 grazing setting gives \(touched.state.status)")
            }
        } else {
            Issue.record("rc-022 has no setting that holds every node and touches its capsule")
        }
        // A touched capsule (constructed): rc-001 with a far sphere (capsule 1) and a sphere around its node (2).
        let node: ClockNode = try #require(first.level.nodes.first)
        let far: ClockVolume = ClockVolume(a: GridPoint(x: 900_000, y: 900_000, z: 0),
                                           b: GridPoint(x: 900_000, y: 900_000, z: 0), radius: 1_024)
        let around: ClockVolume = ClockVolume(a: node.centre, b: node.centre, radius: node.radius * 2)
        let caged: RippleClockworkLevel = try Self.rebuilt(first.level, id: "rc-001-caged", volumes: [far, around])
        let judgement: ClockJudgement = RippleClockworkField.judge(caged, first.target)
        #expect(judgement.firstMiss == nil, "the caged node is still held")
        let contact: VolumeContact = try #require(judgement.contact)
        #expect(contact.volume == 1)
        var cagedPlay: RippleClockworkPlay = RippleClockworkPlay(level: caged)
        let cagedTick: Int = Self.setDials(first.target.dialSteps, on: &cagedPlay, from: 1)
        Self.apply(.commit(tick: cagedTick), to: &cagedPlay)
        #expect(cagedPlay.state.status == .blocked(.touchedVolume(contact)))
        #expect(ClockFeedback.sentence(for: cagedPlay.state.status)
                == "The wave point touches capsule 2 at tick \(contact.tick).")

        // Out of moves: every move spent away from the answer, then a commit.
        let spentStart: (RippleClockworkPlay, Int) = Self.spending(first.level, moves: first.level.budget)
        var failed: RippleClockworkPlay = spentStart.0
        Self.apply(.commit(tick: spentStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(ClockFeedback.sentence(for: failed.state.status) == Self.outOfMovesText)
        if failed.state.status == .failed(.noMovesLeft) { kinds.insert("noMovesLeft") }

        // Impossible: rc-001 marked certifiedImpossible fails on any commit, even at its witness target.
        let impossibleLevel: RippleClockworkLevel = try Self.rebuilt(first.level, id: "rc-001-impossible",
                                                                     certifiedImpossible: true)
        var impossible: RippleClockworkPlay = RippleClockworkPlay(level: impossibleLevel)
        let impossibleTick: Int = Self.setDials(first.target.dialSteps, on: &impossible, from: 1)
        Self.apply(.commit(tick: impossibleTick), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(ClockFeedback.sentence(for: impossible.state.status) == Self.noAnswerText)
        if impossible.state.status == .failed(.impossible) { kinds.insert("impossible") }
        #expect(kinds.count == 5, "5 of 5 status kinds produced by plays: \(kinds.sorted())")
    }

    /// The play of level `id` at the setting nearest its start (cost, then control order) that holds every node but
    /// touches a capsule, committed; nil when no setting does. Judges at most every setting of the level's dials (the
    /// level must have no selector).
    static func touchedCapsulePlay(_ id: String) throws -> RippleClockworkPlay? {
        let entry: ClockCurriculumEntry = try Self.entry(id)
        let level: RippleClockworkLevel = entry.level
        #expect(level.ratios.isEmpty && !level.volumes.isEmpty, "\(id) has dials only and a capsule")
        var settings: [ClockSettings] = [ClockSettings(dialSteps: [], ratioIndices: [])]
        for dial in level.dials {
            var grown: [ClockSettings] = []
            for partial in settings {
                for step in 0..<dial.steps {
                    grown.append(ClockSettings(dialSteps: partial.dialSteps + [step], ratioIndices: []))
                }
            }
            settings = grown
        }
        var costs: [(Int, Int)] = []
        for index in 0..<settings.count {
            costs.append((RippleClockworkSolver.cost(level, from: level.startSettings, to: settings[index]), index))
        }
        costs.sort { (a: (Int, Int), b: (Int, Int)) -> Bool in a.0 != b.0 ? a.0 < b.0 : a.1 < b.1 }
        for (cost, index) in costs {
            let setting: ClockSettings = settings[index]
            let judgement: ClockJudgement = RippleClockworkField.judge(level, setting)
            guard judgement.firstMiss == nil, let contact = judgement.contact else { continue }
            var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
            let tick: Int = Self.setDials(setting.dialSteps, on: &play, from: 1)
            Self.apply(.commit(tick: tick), to: &play)
            #expect(play.state.status == .blocked(.touchedVolume(contact)), "\(id) at \(setting.dialSteps)")
            print("PROBE grazing \(id) cost \(cost) dials \(setting.dialSteps) capsule \(contact.volume + 1) "
                  + "tick \(contact.tick)")
            return play
        }
        return nil
    }

    // MARK: Hint levels (US3 scenario 5, FR-R03G0207-006)

    /// The control of a witness move: a dial below the dial count, else the selector `control − dials`.
    static func control(of move: ClockMove, in level: RippleClockworkLevel) -> ClockHintControl {
        move.control < level.dials.count ? .dial(move.control) : .selector(move.control - level.dials.count)
    }

    /// Checks hint levels 1 … 3 of `play` against the witness solved from its current settings; returns the control
    /// and direction it named.
    @discardableResult
    static func checkHintLevels(_ play: RippleClockworkPlay, name: String) throws -> (ClockHintControl, Bool) {
        let level: RippleClockworkLevel = play.level
        let witness: ClockWitness = try Self.witness(play)
        let move: ClockMove = try #require(witness.moves.first)
        let control: ClockHintControl = Self.control(of: move, in: level)
        let forward: Bool = move.delta > 0

        let first: ClockHint = Self.hint(1, play)
        #expect(first == .control(control), "\(name) level 1 is \(first)")
        let second: ClockHint = Self.hint(2, play)
        #expect(second == .direction(control, forward: forward), "\(name) level 2 is \(second)")
        let third: ClockHint = Self.hint(3, play)
        switch control {
        case .dial(let d):
            #expect(first.text == "Work on dial \(d + 1).", "\(name): \(first.text)")
            #expect(second.text == "Turn dial \(d + 1) \(forward ? "forward" : "back").", "\(name): \(second.text)")
            #expect(third == .dialTarget(dial: d, step: witness.target.dialSteps[d]), "\(name) level 3 is \(third)")
            #expect(third.text.hasPrefix("Set dial \(d + 1) to step "), "\(name): \(third.text)")
            #expect(third.text.hasSuffix("."), "\(name): \(third.text)")
        case .selector(let k):
            let index: Int = witness.target.ratioIndices[k]
            let ratio: Int = level.ratios[k].allowed[index]
            let shifts: Int = abs(index - play.state.settings.ratioIndices[k])
            #expect(first.text == "Work on selector \(k + 1).", "\(name): \(first.text)")
            #expect(second.text == "Shift selector \(k + 1) \(forward ? "faster" : "slower").",
                    "\(name): \(second.text)")
            #expect(third == .selectorTarget(selector: k, ratio: ratio, shifts: shifts), "\(name) level 3 is \(third)")
            #expect(third.text.hasPrefix("Shift selector \(k + 1) to ratio \(ratio) (\(shifts) shift"),
                    "\(name): \(third.text)")
        }
        return (control, forward)
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSettings() throws {
        let ids: [String] = ["rc-001", "rc-041", "rc-081"]
        for id in ids {
            let entry: ClockCurriculumEntry = try Self.entry(id)
            let play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
            let named: (ClockHintControl, Bool) = try Self.checkHintLevels(play, name: "\(id) start")
            #expect(named.0 == .dial(0) && named.1, "\(id): the witness starts by turning dial 1 forward")
        }
        // rc-041 with its dial at the target: the witness shifts selector 1 faster.
        let ratioEntry: ClockCurriculumEntry = try Self.entry("rc-041")
        var ratioPlay: RippleClockworkPlay = RippleClockworkPlay(level: ratioEntry.level)
        _ = Self.setDials(ratioEntry.target.dialSteps, on: &ratioPlay, from: 1)
        let faster: (ClockHintControl, Bool) = try Self.checkHintLevels(ratioPlay, name: "rc-041 dial set")
        #expect(faster.0 == .selector(0) && faster.1, "rc-041: selector 1 faster")
        // rc-081 with dial 1 at its target: the witness turns dial 2 back.
        let threeEntry: ClockCurriculumEntry = try Self.entry("rc-081")
        var backPlay: RippleClockworkPlay = RippleClockworkPlay(level: threeEntry.level)
        Self.apply(.set(dial: 0, step: threeEntry.target.dialSteps[0], tick: 1), to: &backPlay)
        let back: (ClockHintControl, Bool) = try Self.checkHintLevels(backPlay, name: "rc-081 dial 1 set")
        #expect(back.0 == .dial(1) && !back.1, "rc-081: dial 2 back")
        // rc-081 with every dial at its target: the witness shifts selector 1 slower.
        var slowPlay: RippleClockworkPlay = RippleClockworkPlay(level: threeEntry.level)
        _ = Self.setDials(threeEntry.target.dialSteps, on: &slowPlay, from: 1)
        let slower: (ClockHintControl, Bool) = try Self.checkHintLevels(slowPlay, name: "rc-081 dials set")
        #expect(slower.0 == .selector(0) && !slower.1, "rc-081: selector 1 slower")
        // A blocked commit leaves the settings, so the hint is the one from the start.
        let start: ClockCurriculumEntry = try Self.entry("rc-001")
        var blocked: RippleClockworkPlay = RippleClockworkPlay(level: start.level)
        Self.apply(.commit(tick: 1), to: &blocked)
        if case .blocked = blocked.state.status {} else { Issue.record("rc-001 start commit: \(blocked.state.status)") }
        try Self.checkHintLevels(blocked, name: "rc-001 blocked")
    }

    // MARK: Hints on all 100 levels (SC-R03G0207-004)

    @Test func levelThreeHintsSolveEveryCatalogLevel() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        for entry in curriculum.entries {
            let level: RippleClockworkLevel = entry.level
            var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
            var tick: Int = 0
            var committed: Bool = false
            let rounds: Int = level.dials.count + level.ratios.count + 1
            following: for _ in 0..<rounds {
                let hint: ClockHint = Self.hint(3, play)
                switch hint {
                case .dialTarget(let dial, let step):
                    guard dial >= 0, dial < level.dials.count, step >= 0, step < level.dials[dial].steps else {
                        Issue.record("\(level.id): hint names dial \(dial) step \(step)")
                        break following
                    }
                    #expect(hint.text.hasPrefix("Set dial \(dial + 1) to step "), "\(level.id): \(hint.text)")
                    tick += 1
                    if case .failure(let rejected) = play.apply(.set(dial: dial, step: step, tick: tick)) {
                        Issue.record("\(level.id): hinted set refused: \(rejected)")
                        break following
                    }
                case .selectorTarget(let selector, let ratio, let shifts):
                    guard selector >= 0, selector < level.ratios.count,
                          let index = level.ratios[selector].allowed.firstIndex(of: ratio) else {
                        Issue.record("\(level.id): hint names selector \(selector) ratio \(ratio)")
                        break following
                    }
                    #expect(hint.text.hasPrefix("Shift selector \(selector + 1) to ratio \(ratio) ("),
                            "\(level.id): \(hint.text)")
                    let delta: Int = index - play.state.settings.ratioIndices[selector]
                    #expect(shifts == abs(delta) && shifts > 0, "\(level.id): \(shifts) shifts for \(delta)")
                    let sign: Int = delta > 0 ? 1 : -1
                    for _ in 0..<abs(delta) {
                        tick += 1
                        if case .failure(let rejected) = play.apply(.shift(selector: selector, by: sign, tick: tick)) {
                            Issue.record("\(level.id): hinted shift refused: \(rejected)")
                            break following
                        }
                    }
                case .ready:
                    #expect(hint.text == Self.readyText)
                    tick += 1
                    _ = play.apply(.commit(tick: tick))
                    committed = true
                    break following
                default:
                    Issue.record("\(level.id): unexpected hint \(hint) \(hint.text)")
                    break following
                }
            }
            #expect(committed, "\(level.id) reached the ready hint")
            #expect(play.state.status == .solved, "\(level.id) solved by the hints")
            #expect(play.state.movesSpent <= level.budget, "\(level.id) within budget")
            #expect(play.state.movesSpent <= entry.moveCount, "\(level.id) no more moves than the witness")
            if play.state.status == .solved { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
    }

    // MARK: Special hints (US3 scenarios 6, 7; FR-R03G0207-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: ClockCurriculumEntry = try Self.entry("rc-001")
        // Ready: the settings already solve.
        let readyStart: (RippleClockworkPlay, Int) = Self.atTarget(first)
        var ready: RippleClockworkPlay = readyStart.0
        for ladder in 1...3 {
            let hint: ClockHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(hint.text == Self.readyText)
        }
        // Solved: the hint refuses with its sentence.
        Self.apply(.commit(tick: readyStart.1), to: &ready)
        #expect(ready.state.status == .solved)
        for ladder in 1...3 {
            let hint: ClockHint = Self.hint(ladder, ready)
            #expect(hint == .solvedAlready, "solved at level \(ladder)")
            #expect(hint.text == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer still differs on dial 1.
        let spentStart: (RippleClockworkPlay, Int) = Self.spending(first.level, moves: first.level.budget)
        var spent: RippleClockworkPlay = spentStart.0
        #expect(spent.state.status == .playing)
        #expect(spent.state.settings != first.target)
        for ladder in 1...3 {
            let hint: ClockHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(hint.text == Self.notEnoughText)
        }
        // Not enough moves with moves left: rc-021 changes 2 dials, and only 1 move is left.
        let twoDials: ClockCurriculumEntry = try Self.entry("rc-021")
        let twoLevel: RippleClockworkLevel = twoDials.level
        var changed: Int = 0
        for dial in 0..<twoLevel.dials.count where twoLevel.dials[dial].start != twoDials.target.dialSteps[dial] {
            changed += 1
        }
        #expect(changed == 2, "rc-021 changes both dials")
        let shortStart: (RippleClockworkPlay, Int) = Self.spending(twoLevel, moves: twoLevel.budget - 1)
        let short: RippleClockworkPlay = shortStart.0
        #expect(twoLevel.budget - short.state.movesSpent == 1)
        #expect(Self.hint(1, short) == .notEnoughMoves, "1 move left for 2 changed dials")
        #expect(Self.hint(3, short).text == Self.notEnoughText)
        // Failed: the failure's sentence.
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        let failedHint: ClockHint = Self.hint(1, spent)
        #expect(failedHint == .failed(.noMovesLeft))
        #expect(failedHint.text == Self.outOfMovesText)
        let impossibleLevel: RippleClockworkLevel = try Self.rebuilt(first.level, id: "rc-001-impossible",
                                                                     certifiedImpossible: true)
        var impossible: RippleClockworkPlay = RippleClockworkPlay(level: impossibleLevel)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        let impossibleHint: ClockHint = Self.hint(2, impossible)
        #expect(impossibleHint == .failed(.impossible))
        #expect(impossibleHint.text == Self.noAnswerText)
        // Unsolvable: rc-001 with its node moved far off every reachable path.
        var farNodes: [ClockNode] = []
        for node in first.level.nodes {
            let far: GridPoint = GridPoint(x: 900_000, y: 900_000, z: node.centre.z)
            farNodes.append(ClockNode(order: node.order, centre: far, radius: node.radius, tick: node.tick))
        }
        let unreachable: RippleClockworkLevel = try Self.rebuilt(first.level, id: "rc-unreachable", nodes: farNodes)
        let result: ClockSolveResult = try RippleClockworkSolver.solve(unreachable)
        guard case .unsolvable = result else {
            Issue.record("the unreachable level is \(result)")
            return
        }
        let none: RippleClockworkPlay = RippleClockworkPlay(level: unreachable)
        for ladder in 1...3 {
            let hint: ClockHint = Self.hint(ladder, none)
            #expect(hint == .notFound, "no answer at level \(ladder)")
            #expect(hint.text == Self.noAnswerText)
        }
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(ClockHint.noAnswer.text == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() {
        let cases: [(ClockHint, String)] = [
            (.control(.dial(1)), "Work on dial 2."),
            (.control(.selector(0)), "Work on selector 1."),
            (.direction(.dial(1), forward: true), "Turn dial 2 forward."),
            (.direction(.dial(0), forward: false), "Turn dial 1 back."),
            (.direction(.selector(0), forward: true), "Shift selector 1 faster."),
            (.direction(.selector(1), forward: false), "Shift selector 2 slower."),
            (.selectorTarget(selector: 0, ratio: 3, shifts: 2), "Shift selector 1 to ratio 3 (2 shifts)."),
            (.ready, Self.readyText),
            (.notEnoughMoves, Self.notEnoughText),
            (.noAnswer, Self.undecidedText),
            (.notFound, Self.noAnswerText),
            (.solvedAlready, Self.solvedHintText),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noAnswerText),
        ]
        for (hint, text) in cases { #expect(hint.text == text, "\(hint)") }
        #expect(ClockHint.dialTarget(dial: 1, step: 4).text.hasPrefix("Set dial 2 to step "))
    }
}
