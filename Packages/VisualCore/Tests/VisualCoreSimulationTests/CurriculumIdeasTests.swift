// CurriculumIdeasTests — feature R03-G11-03 T-R03G1103-004 (US5; contracts/curriculum-ideas.md §Tests). The idea
// gate accepts the empty set, an idea introduced exactly at the band and a mixed set at its latest band, and refuses an
// idea one band later, a mixed set below its latest band and any idea under a negative band, whatever the set's
// order. The twin search finds nothing without a twin, skips the target wherever it stands (first, last, twice),
// returns the first of two twins, calls the key once for the target and at most once for each other setting, and
// works with integer-vector and string keys. Test data uses explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreSimulation

/// The ideas the gate tests use, each introduced in its own band.
private enum TestIdea: Hashable, CaseIterable {
    case wave
    case trough
    case node
    case echo
}

/// The band in which each test idea is introduced: wave 0, trough 1, node 3, echo 5.
private func introduction(of idea: TestIdea) -> Int {
    switch idea {
    case .wave: return 0
    case .trough: return 1
    case .node: return 3
    case .echo: return 5
    }
}

/// A setting of the twin tests: an id and two dials; its observable key is the dial pair.
private struct TestSetting: Equatable {
    let id: Int
    let left: Int
    let right: Int
}

/// The integer-vector key of a test setting.
private func dials(_ setting: TestSetting) -> [Int] {
    [setting.left, setting.right]
}

/// Settings `0 ..< count` with dials `(id % 3, id / 3)`: every key distinct.
private func distinctSettings(_ count: Int) -> [TestSetting] {
    var settings: [TestSetting] = []
    for id in 0..<count { settings.append(TestSetting(id: id, left: id % 3, right: id / 3)) }
    return settings
}

@Suite("CurriculumIdeas")
struct CurriculumIdeasTests {
    // MARK: isTaught

    @Test("isTaught accepts the empty set for every band, the negative ones included")
    func emptySetIsTaught() {
        let empty: Set<TestIdea> = []
        for band in -3...6 {
            #expect(CurriculumIdeas.isTaught(empty, band: band, introduction: introduction(of:)))
        }
    }

    @Test("isTaught accepts an idea exactly at its band and refuses it one band earlier")
    func ideaAtItsBand() {
        for idea in TestIdea.allCases {
            let ideas: Set<TestIdea> = [idea]
            let band: Int = introduction(of: idea)
            #expect(CurriculumIdeas.isTaught(ideas, band: band, introduction: introduction(of:)))
            #expect(CurriculumIdeas.isTaught(ideas, band: band + 1, introduction: introduction(of:)))
            #expect(!CurriculumIdeas.isTaught(ideas, band: band - 1, introduction: introduction(of:)))
        }
    }

    @Test("isTaught refuses an idea introduced one band after the level's band")
    func ideaOneBandLater() {
        let ideas: Set<TestIdea> = [.node]
        #expect(!CurriculumIdeas.isTaught(ideas, band: 2, introduction: introduction(of:)))
    }

    @Test("isTaught on a mixed set follows its latest idea, whatever the insertion order")
    func mixedSet() {
        let orders: [[TestIdea]] = [[.wave, .trough, .node], [.node, .trough, .wave], [.trough, .node, .wave]]
        for order in orders {
            var ideas: Set<TestIdea> = []
            for idea in order { ideas.insert(idea) }
            #expect(!CurriculumIdeas.isTaught(ideas, band: 0, introduction: introduction(of:)))
            #expect(!CurriculumIdeas.isTaught(ideas, band: 2, introduction: introduction(of:)))
            #expect(CurriculumIdeas.isTaught(ideas, band: 3, introduction: introduction(of:)))
            #expect(CurriculumIdeas.isTaught(ideas, band: 4, introduction: introduction(of:)))
        }
        let all: Set<TestIdea> = Set(TestIdea.allCases)
        #expect(!CurriculumIdeas.isTaught(all, band: 4, introduction: introduction(of:)))
        #expect(CurriculumIdeas.isTaught(all, band: 5, introduction: introduction(of:)))
    }

    @Test("isTaught under a negative band refuses every non-empty set")
    func negativeBand() {
        for idea in TestIdea.allCases {
            let ideas: Set<TestIdea> = [idea]
            #expect(!CurriculumIdeas.isTaught(ideas, band: -1, introduction: introduction(of:)))
        }
        let all: Set<TestIdea> = Set(TestIdea.allCases)
        #expect(!CurriculumIdeas.isTaught(all, band: -1, introduction: introduction(of:)))
    }

    @Test("isTaught calls introduction at most once per idea")
    func introductionCalls() {
        let all: Set<TestIdea> = Set(TestIdea.allCases)
        for band in -1...6 {
            var calls: Int = 0
            _ = CurriculumIdeas.isTaught(all, band: band) { (idea: TestIdea) -> Int in
                calls += 1
                return introduction(of: idea)
            }
            #expect(calls >= 1)
            #expect(calls <= all.count)
        }
    }

    // MARK: firstTwin

    @Test("firstTwin gives nil when no other setting shares the target's key, and for an empty sequence")
    func noTwin() {
        let settings: [TestSetting] = distinctSettings(9)
        for target in settings {
            #expect(CurriculumIdeas.firstTwin(settings, target: target, key: dials) == nil)
        }
        let empty: [TestSetting] = []
        let target: TestSetting = TestSetting(id: 0, left: 0, right: 0)
        #expect(CurriculumIdeas.firstTwin(empty, target: target, key: dials) == nil)
    }

    @Test("firstTwin skips the target when it stands first or last")
    func targetFirstOrLast() {
        let target: TestSetting = TestSetting(id: 100, left: 1, right: 1)
        let twin: TestSetting = TestSetting(id: 101, left: 1, right: 1)
        var first: [TestSetting] = [target]
        first.append(contentsOf: distinctSettings(3))
        first.append(twin)
        #expect(CurriculumIdeas.firstTwin(first, target: target, key: dials) == twin)
        var last: [TestSetting] = [twin]
        last.append(contentsOf: distinctSettings(3))
        last.append(target)
        #expect(CurriculumIdeas.firstTwin(last, target: target, key: dials) == twin)
        let alone: [TestSetting] = [target]
        #expect(CurriculumIdeas.firstTwin(alone, target: target, key: dials) == nil)
    }

    @Test("firstTwin returns the first of two twins in sequence order")
    func twoTwins() {
        let target: TestSetting = TestSetting(id: 100, left: 2, right: 2)
        let early: TestSetting = TestSetting(id: 101, left: 2, right: 2)
        let late: TestSetting = TestSetting(id: 102, left: 2, right: 2)
        var settings: [TestSetting] = distinctSettings(2)
        settings.append(early)
        settings.append(target)
        settings.append(late)
        #expect(CurriculumIdeas.firstTwin(settings, target: target, key: dials) == early)
        var swapped: [TestSetting] = distinctSettings(2)
        swapped.append(late)
        swapped.append(early)
        #expect(CurriculumIdeas.firstTwin(swapped, target: target, key: dials) == late)
    }

    @Test("firstTwin skips every copy of the target, so a sequence holding it twice has no twin by itself")
    func targetTwice() {
        let target: TestSetting = TestSetting(id: 100, left: 4, right: 4)
        var settings: [TestSetting] = [target]
        settings.append(contentsOf: distinctSettings(3))
        settings.append(target)
        #expect(CurriculumIdeas.firstTwin(settings, target: target, key: dials) == nil)
        let twin: TestSetting = TestSetting(id: 101, left: 4, right: 4)
        settings.append(twin)
        #expect(CurriculumIdeas.firstTwin(settings, target: target, key: dials) == twin)
    }

    @Test("firstTwin calls the key once for the target and at most once for each other setting, never for a copy")
    func keyCalls() {
        let target: TestSetting = TestSetting(id: 100, left: 5, right: 5)
        let twin: TestSetting = TestSetting(id: 101, left: 5, right: 5)
        var settings: [TestSetting] = [target]
        settings.append(contentsOf: distinctSettings(6))
        settings.append(target)
        settings.append(twin)
        settings.append(contentsOf: distinctSettings(3))
        var calls: [Int: Int] = [:]
        let found: TestSetting? = CurriculumIdeas.firstTwin(settings,
                                                           target: target) { (setting: TestSetting) -> [Int] in
            calls[setting.id, default: 0] += 1
            return dials(setting)
        }
        #expect(found == twin)
        #expect(calls[target.id] == 1)
        #expect(calls[twin.id] == 1)
        for id in 0..<6 { #expect(calls[id] == 1) }
        var total: Int = 0
        for (_, count) in calls { total += count }
        #expect(total == 8)
        var missing: Int = 0
        let none: TestSetting? = CurriculumIdeas.firstTwin(distinctSettings(5),
                                                          target: target) { (setting: TestSetting) -> [Int] in
            missing += 1
            return dials(setting)
        }
        #expect(none == nil)
        #expect(missing == 6)
    }

    @Test("firstTwin works with an integer-vector key over a lazy sequence")
    func integerVectorKey() {
        let settings: [TestSetting] = distinctSettings(9)
        let target: TestSetting = TestSetting(id: 50, left: 2, right: 1)
        let lazy: LazyFilterSequence<[TestSetting]> = settings.lazy.filter { (setting: TestSetting) -> Bool in
            setting.id >= 0
        }
        let found: TestSetting? = CurriculumIdeas.firstTwin(lazy, target: target, key: dials)
        #expect(found == settings[5])
    }

    @Test("firstTwin works with a string key")
    func stringKey() {
        let words: [String] = ["sine", "wave", "node", "Wave", "crest", "WAVE"]
        let found: String? = CurriculumIdeas.firstTwin(words, target: "wave") { (word: String) -> String in
            word.lowercased()
        }
        #expect(found == "Wave")
        let none: String? = CurriculumIdeas.firstTwin(words, target: "trough") { (word: String) -> String in
            word.lowercased()
        }
        #expect(none == nil)
        let sameLength: String? = CurriculumIdeas.firstTwin(words, target: "node") { (word: String) -> Int in
            word.count
        }
        #expect(sameLength == "sine")
    }
}
