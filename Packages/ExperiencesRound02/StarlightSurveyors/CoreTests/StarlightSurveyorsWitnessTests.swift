// StarlightSurveyorsWitnessTests — feature 542 (R02-G25-02) T-R02G2502-006 (agent B) (FR-R02G2502-004;
// SC-R02G2502-003, 005; clarification Q5; research R7), on the rule kernel of feature 541 (R02-G25-01), modelled on
// CrystalQuarryWitnessTests (feature 532). Witnesses of generated levels 1 (band 1, with a tutorial), 21 (band 2) and
// 41 (band 3), each generated with no previous level, built once per process. The stored form round-trips byte for
// byte with sorted keys and one trailing newline, the level nested in its own stored form; encoding is deterministic;
// verify passes; the state digest is the first 16 hex characters of SHA-256 over
// `pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s` (checked against known values); digests, fingerprints and the terminal
// commit report (per locked checkpoint its pose and per pair star, lens, camera, u, v, residual and error as reduced
// fractions; the outcome) agree with an independent replay; the counterexample is the solver's count at the depth one
// below the plan with its nearest miss, which replays through the puzzle contract and fails as stored; damaged JSON, a
// newer or older schema, a missing key, an edited level, one changed character, an edited report, an edited action and
// a swapped digest are refused with their named reasons. The cached catalog is never built here (no upward skipped
// edit). Explicit types, plain loops (CI type-check rule), short runs, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import StarlightSurveyorsCore

/// The generated levels and witnesses the tests share, built once.
struct StarlightSurveyorsWitnessFixtures: Sendable {
    /// Generated levels with their witnesses: levels 1, 21 and 41, each generated with no previous level.
    let cases: [(generated: StarlightSurveyorsGeneratedLevel, witness: StarlightSurveyorsWitness)]

    /// The fixtures, built on first use.
    static let shared: StarlightSurveyorsWitnessFixtures = make()

    /// The generated level (with no previous level) and witness of manifest entry `index` (0-based).
    static func pair(_ index: Int) -> (generated: StarlightSurveyorsGeneratedLevel,
                                       witness: StarlightSurveyorsWitness) {
        let entry: StarlightSurveyorsManifestEntry = StarlightSurveyorsManifest.entries[index]
        let generated: StarlightSurveyorsGeneratedLevel
        do { generated = try StarlightSurveyorsGenerator.generate(entry, previous: nil) } catch {
            preconditionFailure("level \(entry.number) does not generate: \(error)")
        }
        return (generated, StarlightSurveyorsWitness(generated: generated))
    }

    private static func make() -> StarlightSurveyorsWitnessFixtures {
        var cases: [(generated: StarlightSurveyorsGeneratedLevel, witness: StarlightSurveyorsWitness)] = []
        for index in [0, 20, 40] { cases.append(pair(index)) }
        return StarlightSurveyorsWitnessFixtures(cases: cases)
    }
}

@Suite struct StarlightSurveyorsWitnessTests {
    let fixtures: StarlightSurveyorsWitnessFixtures = .shared

    /// The refusal `decode` raises for `data`, or nil when it decodes.
    func refusal(_ data: Data) -> StarlightSurveyorsError? {
        do {
            _ = try StarlightSurveyorsWitness.decode(data)
            return nil
        } catch {
            return error
        }
    }

    /// The payload of a `.witness` refusal, or nil for any other outcome.
    func witnessReason(_ error: StarlightSurveyorsError?) -> String? {
        if case .witness(let reason) = error { return reason }
        return nil
    }

    /// `w` with other actions, digests, fingerprints, report, counterexample, skipped count or number, through the
    /// unchecked initializer.
    func edited(_ w: StarlightSurveyorsWitness, actions: [StarlightSurveyorsAction]? = nil, digests: [String]? = nil,
                fingerprints: [String]? = nil, report: StarlightSurveyorsWitnessReport? = nil,
                counterexample: StarlightSurveyorsCounterexample? = nil, skipped: Int? = nil,
                number: Int? = nil) -> StarlightSurveyorsWitness {
        StarlightSurveyorsWitness(number: number ?? w.number, level: w.level, actions: actions ?? w.actions,
                                  digests: digests ?? w.digests, fingerprints: fingerprints ?? w.fingerprints,
                                  report: report ?? w.report, counterexample: counterexample ?? w.counterexample,
                                  difficulty: w.difficulty, skipped: skipped ?? w.skipped)
    }

    /// `c` with another depth, states count, moves, failure or words.
    func countered(_ c: StarlightSurveyorsCounterexample, depth: Int? = nil, states: Int? = nil,
                   moves: [StarlightSurveyorsMove]? = nil, failure: StarlightSurveyorsFailure? = nil,
                   failureWords: String? = nil) -> StarlightSurveyorsCounterexample {
        StarlightSurveyorsCounterexample(depth: depth ?? c.depth, states: states ?? c.states,
                                         countsByDepth: c.countsByDepth, nearestMiss: c.nearestMiss,
                                         moves: moves ?? c.moves, failure: failure ?? c.failure,
                                         failureWords: failureWords ?? c.failureWords)
    }

    /// The stored form of `w` with one character changed: the last digit of the first number after `marker` (a
    /// JSON value preceded by a space, or any digit inside a string when `inString`) becomes the next digit mod 10.
    func oneCharacterChanged(_ w: StarlightSurveyorsWitness, after marker: String, inString: Bool) -> Data? {
        var bytes: [UInt8] = Array(w.encoded())
        let needle: [UInt8] = Array(marker.utf8)
        var start: Int?
        var i: Int = 0
        while start == nil && i + needle.count <= bytes.count {
            if Array(bytes[i..<(i + needle.count)]) == needle { start = i + needle.count }
            i += 1
        }
        guard var j = start else { return nil }
        while j < bytes.count {
            let byte: UInt8 = bytes[j]
            if byte >= 0x30, byte <= 0x39, inString || bytes[j - 1] == 0x20 {
                while !inString && j + 1 < bytes.count && bytes[j + 1] >= 0x30 && bytes[j + 1] <= 0x39 { j += 1 }
                bytes[j] = 0x30 + (bytes[j] - 0x30 + 1) % 10
                return Data(bytes)
            }
            j += 1
        }
        return nil
    }

    /// Whether `f` is reduced with a positive denominator.
    func isReduced(_ f: StarlightSurveyorsFraction) -> Bool {
        var p: Int = abs(f.numerator)
        var q: Int = f.denominator
        while q != 0 {
            let r: Int = p % q
            p = q
            q = r
        }
        return f.denominator > 0 && (p == 1 || (f.numerator == 0 && f.denominator == 1))
    }

    @Test("the fixtures cover bands 1, 2 and 3 and a tutorial level; verify passes")
    func fixturesCoverAndVerify() throws {
        #expect(fixtures.cases.count == 3)
        var bands: [Int] = []
        for (generated, witness) in fixtures.cases {
            bands.append(generated.entry.band)
            try witness.verify()
        }
        #expect(bands == [1, 2, 3])
        #expect(fixtures.cases[0].witness.level.tutorial)
        #expect(!fixtures.cases[1].witness.level.tutorial)
        #expect(StarlightSurveyorsWitness.schema == 1)
        #expect(StarlightSurveyorsWitness.levelID(1) == "starlight-surveyors-001")
        #expect(StarlightSurveyorsWitness.levelID(41) == "starlight-surveyors-041")
        #expect(StarlightSurveyorsWitness.levelID(100) == "starlight-surveyors-100")
    }

    @Test("the stored form round-trips byte for byte with sorted keys and one trailing newline")
    func roundTripByteForByte() throws {
        let keys: [String] = ["actions", "counterexample", "difficulty", "digests", "fingerprints", "level", "number",
                              "report", "schema", "skipped"]
        for (_, witness) in fixtures.cases {
            let data: Data = witness.encoded()
            #expect(data == witness.encoded())
            #expect(data.last == 0x0A)
            #expect(data.dropLast().last != 0x0A)
            let decoded: StarlightSurveyorsWitness = try StarlightSurveyorsWitness.decode(data)
            #expect(decoded == witness)
            #expect(decoded.encoded() == data)
            let text: String = String(decoding: data, as: UTF8.self)
            #expect(text.hasPrefix("{\n  \"actions\" : "))
            #expect(text.contains("\n  \"schema\" : 1,\n"))
            var found: [String] = []
            for line in text.components(separatedBy: "\n") where line.hasPrefix("  \"") {
                found.append(String(line.dropFirst(3).prefix { $0 != "\"" }))
            }
            #expect(found == keys)
            // The nested level is the level's own stored form, fingerprint included.
            #expect(text.contains("\"fingerprint\" : \"\(witness.level.fingerprint)\""))
            #expect(text.contains("\"commit\" : {"))
            #expect(text.contains("\"states\" : \(witness.counterexample.states)"))
            #expect(text.contains("\"failureWords\" : \""))
            #expect(text.contains("\"residual\" : {"))
            #expect(text.contains("\"camera\" : ["))
            #expect(text.contains("\"outcome\" : \"won\""))
        }
    }

    @Test("encoding is deterministic: a witness built again gives the same bytes")
    func encodingIsDeterministic() {
        for (generated, witness) in fixtures.cases {
            let again = StarlightSurveyorsWitness(generated: generated)
            #expect(again == witness)
            #expect(again.encoded() == witness.encoded())
        }
    }

    @Test("the counterexample, difficulty and provenance are the solver's and the generator's")
    func partsAreTheSolutions() throws {
        for (generated, witness) in fixtures.cases {
            let solution: StarlightSurveyorsSolution = generated.solution
            let level: StarlightSurveyorsLevel = witness.level
            #expect(witness.number == generated.entry.number)
            #expect(level == generated.level)
            #expect(level.id == StarlightSurveyorsWitness.levelID(witness.number))
            #expect(witness.actions == solution.actions)
            #expect(witness.actions.last == .commit)
            #expect(solution.length <= level.budget)
            let length: Int = solution.length
            let c: StarlightSurveyorsCounterexample = witness.counterexample
            #expect(c.depth == length - 1)
            #expect(c.states == solution.countsByDepth[length - 1])
            #expect(c.countsByDepth == solution.countsByDepth)
            #expect(c.countsByDepth.count == length)
            for count in c.countsByDepth { #expect(count >= 1) }
            #expect(c.nearestMiss == solution.nearestMissLoss)
            #expect(c.moves == solution.nearestMiss)
            #expect(c.failure == solution.nearestMissFailure)
            #expect(c.failureWords == level.failureDescription(c.failure))
            // The nearest miss replays through the puzzle contract, short of the plan, and fails as stored.
            let rules = StarlightSurveyorsPuzzle(level: level)
            var state: StarlightSurveyorsPuzzle.Position = rules.initialState
            var spending: Int = 0
            for move in c.moves {
                let next: StarlightSurveyorsPuzzle.Position = try #require(rules.apply(move, to: state))
                if move != .lock { spending += 1 }
                state = next
            }
            #expect(spending < length)
            #expect(!rules.isSolved(state))
            #expect(c.nearestMiss.unlocked >= 1)
            #expect(StarlightSurveyorsSolver.loss(level, locked: state.locks.count, pose: state.pose) == c.nearestMiss)
            var locks: [StarlightSurveyorsPose] = state.locks
            locks.append(state.pose)
            #expect(StarlightSurveyorsSky.report(level, pose: state.pose, locks: locks).failure == c.failure)
            #expect(StarlightSurveyorsWitness.nearestMissHolds(c, level: level, length: length))
            #expect(witness.difficulty == generated.difficulty)
            #expect(witness.difficulty == StarlightSurveyorsDifficulty(level: level, solution: solution))
            #expect(witness.difficulty.nearestMiss == c.nearestMiss)
            #expect(witness.difficulty.witnessLength == length)
            #expect(witness.difficulty.countsByDepth == c.countsByDepth)
            #expect(witness.skipped == generated.skipped)
        }
    }

    @Test("the canonical text lists the pose, the locks in lock order and spent; the digest has known values")
    func digestDefinition() {
        let start = StarlightSurveyorsPuzzle.Position(pose: StarlightSurveyorsPose(x: 0, y: 0, z: 0, zoom: 4),
                                                      locks: [], actionsSpent: 0)
        let tilted = StarlightSurveyorsPose(x: 3, y: -2, z: 70, zoom: 8)
        let one = StarlightSurveyorsPuzzle.Position(pose: tilted, locks: [tilted], actionsSpent: 5)
        let two = StarlightSurveyorsPuzzle.Position(pose: StarlightSurveyorsPose(x: 71, y: 17, z: 5, zoom: 16),
                                                    locks: [StarlightSurveyorsPose(x: 0, y: 0, z: 0, zoom: 4), tilted],
                                                    actionsSpent: 11)
        #expect(StarlightSurveyorsWitness.canonicalText(start) == "pose=[0,0,0,4];locks=;spent=0")
        #expect(StarlightSurveyorsWitness.canonicalText(one) == "pose=[3,-2,70,8];locks=[3,-2,70,8];spent=5")
        #expect(StarlightSurveyorsWitness.canonicalText(two)
                == "pose=[71,17,5,16];locks=[0,0,0,4],[3,-2,70,8];spent=11")
        // Known values: `printf '<text>' | shasum -a 256`, first 16 characters.
        #expect(StarlightSurveyorsWitness.digest(start) == "cb7200256f52739d")
        #expect(StarlightSurveyorsWitness.digest(one) == "8eb42586fd75ba3d")
        #expect(StarlightSurveyorsWitness.digest(two) == "785c0dfcb4d92778")
        for (_, witness) in fixtures.cases {
            #expect(witness.digests.count == witness.actions.count)
            for value in witness.digests { #expect(value.count == 16) }
        }
    }

    @Test("state digests, fingerprints and the terminal commit report agree with an independent replay")
    func partsAgreeWithReplay() throws {
        for (_, witness) in fixtures.cases {
            let level: StarlightSurveyorsLevel = witness.level
            var play = StarlightSurveyorsPlay(level: level)
            try play.handle(.begin)
            var fingerprints: [String] = [play.fingerprint]
            if level.tutorial {
                try play.handle(.dismissTutorial)
                fingerprints.append(play.fingerprint)
            }
            var digests: [String] = []
            for action in witness.actions {
                try play.apply(action, expecting: play.fingerprint)
                fingerprints.append(play.fingerprint)
                var lockTexts: [String] = []
                for lock in play.locks {
                    lockTexts.append("[\(lock.x),\(lock.y),\(lock.z),\(lock.zoom)]")
                }
                let pose: StarlightSurveyorsPose = play.pose
                let text: String = "pose=[\(pose.x),\(pose.y),\(pose.z),\(pose.zoom)];locks="
                    + lockTexts.joined(separator: ",") + ";spent=\(play.actionsSpent)"
                digests.append(String(StableHash.sha256Hex(Array(text.utf8)).prefix(16)))
            }
            #expect(play.stage == .won)
            #expect(fingerprints == witness.fingerprints)
            #expect(fingerprints.count == witness.actions.count + (level.tutorial ? 2 : 1))
            #expect(digests == witness.digests)
            // The commit spends nothing and changes no position: the last two digests are equal.
            #expect(witness.digests[witness.digests.count - 1] == witness.digests[witness.digests.count - 2])
            let stored: StarlightSurveyorsWitnessReport = witness.report
            #expect(stored == StarlightSurveyorsWitnessReport(report: play.report))
            #expect(stored.outcome == "won")
            #expect(stored.checkpoints.count == level.checkpoints.count)
            for k in 0..<stored.checkpoints.count {
                let checkpoint: StarlightSurveyorsWitnessCheckpoint = stored.checkpoints[k]
                #expect(checkpoint.checkpoint == k)
                #expect(checkpoint.pose == play.locks[k])
                #expect(checkpoint.pairs.count == level.checkpoints[k].count)
                let measured: StarlightSurveyorsCheckpointReport =
                    StarlightSurveyorsSky.checkpointReport(level, checkpoint: k, pose: play.locks[k], locked: true)
                for p in 0..<checkpoint.pairs.count {
                    let pair: StarlightSurveyorsWitnessPair = checkpoint.pairs[p]
                    let kernel: StarlightSurveyorsPairReport = measured.pairs[p]
                    #expect(pair.star == level.checkpoints[k][p].star)
                    #expect(pair.lens == level.checkpoints[k][p].lens)
                    #expect(pair.camera == [kernel.camera.x, kernel.camera.y, kernel.camera.z])
                    #expect(pair.camera[2] > level.near)
                    let u: StarlightSurveyorsFraction = try #require(pair.u)
                    let v: StarlightSurveyorsFraction = try #require(pair.v)
                    #expect(u == kernel.u)
                    #expect(v == kernel.v)
                    #expect(pair.residual == kernel.residual)
                    #expect(pair.error == kernel.error)
                    // A winning pair is inside its lens: no error, residual within r²/256².
                    let radius: Int = level.lenses[pair.lens].radius
                    #expect(pair.error == StarlightSurveyorsFraction(0, 1))
                    #expect(!(StarlightSurveyorsFraction(radius * radius, 65_536) < pair.residual))
                    for f in [u, v, pair.residual, pair.error] { #expect(isReduced(f)) }
                }
            }
        }
    }

    @Test("damaged JSON, a newer or older schema and a missing key are refused")
    func damagedBodiesRefused() {
        let w: StarlightSurveyorsWitness = fixtures.cases[0].witness
        let data: Data = w.encoded()
        let text: String = String(decoding: data, as: UTF8.self)
        let bytes: [UInt8] = Array(data)
        #expect(refusal(Data(bytes.prefix(bytes.count / 2))) == .malformed("unreadable"))
        #expect(refusal(Data(bytes.prefix(bytes.count - 3))) == .malformed("unreadable"))
        #expect(refusal(Data("not json".utf8)) == .malformed("unreadable"))
        #expect(refusal(Data("not json".utf8))?.reasonCode == "r02-g25.malformed")
        let newer: String = text.replacingOccurrences(of: "\n  \"schema\" : 1,\n", with: "\n  \"schema\" : 2,\n")
        #expect(newer != text)
        #expect(refusal(Data(newer.utf8)) == .newerSchema(2))
        #expect(refusal(Data(newer.utf8))?.reasonCode == "r02-g25.newer-schema")
        let zero: String = text.replacingOccurrences(of: "\n  \"schema\" : 1,\n", with: "\n  \"schema\" : 0,\n")
        #expect(refusal(Data(zero.utf8)) == .malformed("schema 0"))
        let missing: String = text.replacingOccurrences(of: "\n  \"skipped\" : \(w.skipped)\n", with: "\n")
            .replacingOccurrences(of: ",\n}", with: "\n}")
        #expect(missing != text)
        #expect(refusal(Data(missing.utf8)) == .malformed("unreadable"))
    }

    @Test("an edited level is refused as malformed level")
    func editedLevelRefused() throws {
        let w: StarlightSurveyorsWitness = fixtures.cases[1].witness
        let nearEdit: Data = try #require(oneCharacterChanged(w, after: "\"near\" :", inString: false))
        #expect(refusal(nearEdit) == .malformed("level"))
        #expect(refusal(nearEdit)?.reasonCode == "r02-g25.malformed")
        let budgetEdit: Data = try #require(oneCharacterChanged(w, after: "\"budget\" :", inString: false))
        #expect(refusal(budgetEdit) == .malformed("level"))
        let fingerprintEdit: Data = try #require(oneCharacterChanged(w, after: "\"fingerprint\" : \"",
                                                                     inString: true))
        #expect(refusal(fingerprintEdit) == .malformed("level"))
    }

    @Test("an edited terminal report is refused")
    func editedReportRefused() {
        let w: StarlightSurveyorsWitness = fixtures.cases[1].witness
        let r: StarlightSurveyorsWitnessReport = w.report
        let failed = StarlightSurveyorsWitnessReport(checkpoints: r.checkpoints, outcome: "aperture")
        #expect(refusal(edited(w, report: failed).encoded()) == .witness("report"))
        #expect(refusal(edited(w, report: failed).encoded())?.reasonCode == "r02-g25.witness")
        let fewer = StarlightSurveyorsWitnessReport(checkpoints: Array(r.checkpoints.dropLast()), outcome: r.outcome)
        #expect(refusal(edited(w, report: fewer).encoded()) == .witness("report"))
        let first: StarlightSurveyorsWitnessCheckpoint = r.checkpoints[0]
        let pair: StarlightSurveyorsWitnessPair = first.pairs[0]
        let off = StarlightSurveyorsWitnessPair(star: pair.star, lens: pair.lens, camera: pair.camera, u: pair.u,
                                                v: pair.v, residual: StarlightSurveyorsFraction(
                                                    pair.residual.numerator + 1, pair.residual.denominator),
                                                error: pair.error)
        var pairs: [StarlightSurveyorsWitnessPair] = first.pairs
        pairs[0] = off
        var checkpoints: [StarlightSurveyorsWitnessCheckpoint] = r.checkpoints
        checkpoints[0] = StarlightSurveyorsWitnessCheckpoint(checkpoint: first.checkpoint, pose: first.pose,
                                                             pairs: pairs)
        let residual = StarlightSurveyorsWitnessReport(checkpoints: checkpoints, outcome: r.outcome)
        #expect(refusal(edited(w, report: residual).encoded()) == .witness("report"))
        let moved = StarlightSurveyorsPose(x: (first.pose.x + 1) % 72, y: first.pose.y, z: first.pose.z,
                                           zoom: first.pose.zoom)
        checkpoints[0] = StarlightSurveyorsWitnessCheckpoint(checkpoint: first.checkpoint, pose: moved,
                                                             pairs: first.pairs)
        let pose = StarlightSurveyorsWitnessReport(checkpoints: checkpoints, outcome: r.outcome)
        #expect(refusal(edited(w, report: pose).encoded()) == .witness("report"))
    }

    @Test("one changed character in a digest, a fingerprint, a camera, the counterexample or the difficulty is refused")
    func oneCharacterRefused() throws {
        let w: StarlightSurveyorsWitness = fixtures.cases[1].witness
        let digestEdit: Data = try #require(oneCharacterChanged(w, after: "\"digests\" : [", inString: true))
        #expect(refusal(digestEdit) == .witness("digests"))
        #expect(refusal(digestEdit)?.reasonCode == "r02-g25.witness")
        let fingerprintEdit: Data = try #require(oneCharacterChanged(w, after: "\"fingerprints\" : [",
                                                                     inString: true))
        #expect(refusal(fingerprintEdit) == .witness("fingerprints"))
        let cameraEdit: Data = try #require(oneCharacterChanged(w, after: "\"camera\" : [", inString: false))
        #expect(refusal(cameraEdit) == .witness("report"))
        let statesEdit: Data = try #require(oneCharacterChanged(w, after: "\"states\" :", inString: false))
        #expect(refusal(statesEdit) == .witness("counterexample"))
        let depthEdit: Data = try #require(oneCharacterChanged(w, after: "\"depth\" :", inString: false))
        #expect(refusal(depthEdit) == .witness("counterexample"))
        let workEdit: Data = try #require(oneCharacterChanged(w, after: "\"work\" :", inString: false))
        #expect(refusal(workEdit) == .witness("difficulty"))
        let slackEdit: Data = try #require(oneCharacterChanged(w, after: "\"budgetSlack\" :", inString: false))
        #expect(refusal(slackEdit) == .witness("difficulty"))
        let settledEdit: Data = try #require(oneCharacterChanged(w, after: "\"posesSettled\" :", inString: false))
        #expect(refusal(settledEdit) == .witness("difficulty"))
    }

    @Test("a counterexample with other words, another failure, depth, count or moves is refused")
    func editedCounterexampleRefused() {
        let w: StarlightSurveyorsWitness = fixtures.cases[2].witness
        let c: StarlightSurveyorsCounterexample = w.counterexample
        #expect(refusal(edited(w, counterexample: countered(c, failureWords: c.failureWords + ".")).encoded())
                == .witness("counterexample"))
        let other: StarlightSurveyorsFailure = c.failure == .unfinished(checkpoint: 0, locked: 0, total: 9)
            ? .unfinished(checkpoint: 1, locked: 1, total: 9) : .unfinished(checkpoint: 0, locked: 0, total: 9)
        let failure: StarlightSurveyorsCounterexample = countered(c, failure: other,
                                                                  failureWords: w.level.failureDescription(other))
        #expect(refusal(edited(w, counterexample: failure).encoded()) == .witness("counterexample"))
        #expect(refusal(edited(w, counterexample: countered(c, depth: c.depth + 1)).encoded())
                == .witness("counterexample"))
        #expect(refusal(edited(w, counterexample: countered(c, states: c.states + 1)).encoded())
                == .witness("counterexample"))
        let longer: [StarlightSurveyorsMove] = c.moves + [.lock]
        #expect(refusal(edited(w, counterexample: countered(c, moves: longer)).encoded())
                == .witness("counterexample"))
        // A stored nearest miss that does not replay, or reaches the plan's length, does not hold.
        let length: Int = c.depth + 1
        #expect(!StarlightSurveyorsWitness.nearestMissHolds(countered(c, depth: c.depth + 1), level: w.level,
                                                            length: length))
        var planMoves: [StarlightSurveyorsMove] = []
        for action in w.actions {
            switch action {
            case .turn(let axis, let step): planMoves.append(.turn(axis, step))
            case .zoom(let step): planMoves.append(.zoom(step))
            case .lock, .unlock, .commit: break
            }
        }
        #expect(!StarlightSurveyorsWitness.nearestMissHolds(countered(c, moves: planMoves), level: w.level,
                                                            length: length))
    }

    @Test("a swapped digest, an edited fingerprint and another provenance are refused")
    func swappedDigestAndProvenanceRefused() {
        let w: StarlightSurveyorsWitness = fixtures.cases[1].witness
        var swapped: [String] = w.digests
        swapped.swapAt(0, swapped.count - 1)
        if swapped != w.digests {
            #expect(refusal(edited(w, digests: swapped).encoded()) == .witness("digests"))
        }
        var stale: [String] = w.digests
        stale[0] = "0000000000000000"
        #expect(refusal(edited(w, digests: stale).encoded()) == .witness("digests"))
        #expect(refusal(edited(w, digests: Array(w.digests.dropLast())).encoded()) == .witness("digests"))
        var other: [String] = w.fingerprints
        other[0] = other[1]
        #expect(refusal(edited(w, fingerprints: other).encoded()) == .witness("fingerprints"))
        #expect(refusal(edited(w, number: w.number + 1).encoded()) == .witness("number"))
        #expect(refusal(edited(w, number: 0).encoded()) == .witness("number"))
        #expect(refusal(edited(w, number: 101).encoded()) == .witness("number"))
        #expect(refusal(edited(w, skipped: StarlightSurveyorsGenerator.candidateBound).encoded())
                == .witness("skipped"))
        #expect(refusal(edited(w, skipped: -1).encoded()) == .witness("skipped"))
        // A smaller skipped count than the generator's names a candidate the generator refused (no catalog build).
        for (_, fixture) in fixtures.cases where fixture.skipped >= 1 {
            #expect(refusal(edited(fixture, skipped: fixture.skipped - 1).encoded()) == .witness("candidate"))
        }
    }

    @Test("an edited action, or actions that no longer replay, are refused")
    func editedActionsRefused() throws {
        let w: StarlightSurveyorsWitness = fixtures.cases[1].witness
        let level: StarlightSurveyorsLevel = w.level
        let planActions: [StarlightSurveyorsAction] = Array(w.actions.dropLast())
        // One turn or zoom fewer plays without winning (nothing shorter than the plan wins).
        var shorter: [StarlightSurveyorsAction] = planActions
        var cut: Int = shorter.count - 1
        while cut >= 0 && shorter[cut] == .lock { cut -= 1 }
        try #require(cut >= 0)
        shorter.remove(at: cut)
        let shortReason: String = try #require(witnessReason(refusal(edited(w, actions: shorter + [.commit])
                                                                          .encoded())))
        #expect(shortReason == "replay not won" || shortReason == "replay r02-g25.action")
        // A turn of a gimbal the level does not list is refused by the play.
        var fixed: StarlightSurveyorsAxis?
        for axis in StarlightSurveyorsAxis.allCases where !level.turnable.contains(axis) && fixed == nil {
            fixed = axis
        }
        if let fixed {
            let refused: [StarlightSurveyorsAction] = [.turn(fixed, .up)] + w.actions
            #expect(refusal(edited(w, actions: refused).encoded()) == .witness("replay r02-g25.action"))
        }
        // Shape refusals before the replay: no turn or zoom, no commit, a commit inside, an unlock, too many turns,
        // a lock missing or one too many.
        #expect(refusal(edited(w, actions: [.commit]).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.lock, .commit]).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: planActions).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.commit] + w.actions).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.unlock] + w.actions).encoded()) == .witness("actions"))
        var tooMany: [StarlightSurveyorsAction] = []
        for _ in 0...level.budget { tooMany.append(.turn(level.turnable[0], .up)) }
        for _ in 0..<level.checkpoints.count { tooMany.append(.lock) }
        #expect(refusal(edited(w, actions: tooMany + [.commit]).encoded()) == .witness("actions"))
        var noLock: [StarlightSurveyorsAction] = planActions
        if let index = noLock.lastIndex(of: .lock) { noLock.remove(at: index) }
        #expect(refusal(edited(w, actions: noLock + [.commit]).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: planActions + [.lock, .commit]).encoded()) == .witness("actions"))
        // The plan's actions in another order may win but are not the solver's plan.
        var reordered: [StarlightSurveyorsAction] = planActions
        reordered.reverse()
        if reordered != planActions {
            let reason: String = try #require(witnessReason(refusal(edited(w, actions: reordered + [.commit])
                                                                        .encoded())))
            #expect(reason == "solution" || reason == "digests" || reason.hasPrefix("replay "))
        }
    }
}
