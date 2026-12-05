// CueLogTests — feature R03-G05-10 T-R03G0510-004 (agent C) (research R2 P8; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). Written before the code it proves: the
// shared log keeps exactly what the four presenters' hand-written log kept (append, then drop the oldest beyond the
// limit), for the presenters' limit 64 and the edges.
import Testing
import VisualCoreExperience

@Suite struct CueLogTests {
    /// The presenters' log (2026-12-05): append, then `removeFirst(count - limit)` past the limit.
    private static func reference(_ cues: [Int], limit: Int) -> [Int] {
        var cueLog: [Int] = []
        for cue in cues {
            cueLog.append(cue)
            if cueLog.count > limit { cueLog.removeFirst(cueLog.count - limit) }
        }
        return cueLog
    }

    @Test func theLogIsThePresentersLogAtEveryLength() {
        for count in [0, 1, 63, 64, 65, 200] {
            let cues: [Int] = Array(0..<count)
            var log: CueLog<Int> = CueLog(limit: 64)
            for cue in cues {
                log.append(cue)
            }
            #expect(log.entries == Self.reference(cues, limit: 64), "\(count) cues")
            #expect(log.entries.count == min(count, 64))
            #expect(log.limit == 64)
        }
    }

    @Test func theOldestAreDroppedFirst() {
        var log: CueLog<String> = CueLog(limit: 2)
        log.append("a")
        log.append("b")
        log.append("c")
        #expect(log.entries == ["b", "c"])
        log.removeAll()
        #expect(log.entries.isEmpty)
    }

    @Test func aZeroOrNegativeLimitKeepsNothing() {
        var zero: CueLog<Int> = CueLog(limit: 0)
        zero.append(1)
        #expect(zero.entries.isEmpty)
        var negative: CueLog<Int> = CueLog(limit: -3)
        negative.append(1)
        #expect(negative.limit == 0)
        #expect(negative.entries.isEmpty)
    }

    @Test func guidePresentationsFit() {
        var log: CueLog<GuideCuePresentation> = CueLog(limit: 64)
        #expect(log.entries.isEmpty)
        let copy: CueLog<GuideCuePresentation> = log
        #expect(copy == log)
        log.removeAll()
    }
}
