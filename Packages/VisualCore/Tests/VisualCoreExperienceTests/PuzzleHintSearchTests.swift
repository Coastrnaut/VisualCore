// PuzzleHintSearchTests — feature R03-G04-10, T-R03G0410-031 and T-R03G0410-033: the shared hint search and the
// guide's acknowledge decision.
import Testing
import VisualCoreExperience

/// The hint search keeps only a current result; the acknowledge decision matches the four presenters' order.
@MainActor
@Suite struct PuzzleHintSearchTests {
    @Test func aSearchKeepsItsTextAndCallsShown() async {
        let search = PuzzleHintSearch<PuzzleHintKey>()
        let key = PuzzleHintKey(fingerprint: "f", level: 1)
        var shown = 0
        search.request(key: key, search: { "Tune island 1." }, shown: { shown += 1 })
        #expect(search.key == key)
        await search.settle()
        #expect(search.text == "Tune island 1.")
        #expect(shown == 1)
        #expect(!search.isSearching)
    }

    @Test func aNewerRequestWinsAndClearDropsEverything() async {
        let search = PuzzleHintSearch<String>()
        var shown: [String?] = []
        search.request(key: "a", search: { "first" }, shown: { shown.append(search.text) })
        search.request(key: "b", search: { "second" }, shown: { shown.append(search.text) })
        await search.settle()
        #expect(search.key == "b")
        #expect(search.text == "second")
        #expect(shown == ["second"], "the first search was cancelled or its key is stale")
        search.request(key: "c", search: { "third" }, shown: {})
        #expect(search.text == "second", "the previous text stays until the new search finishes")
        await search.settle()
        #expect(search.text == "third")
        search.clear()
        #expect(search.key == nil)
        #expect(search.text == nil)
    }

    @Test func followClearsOnlyOnAnotherKey() async {
        let search = PuzzleHintSearch<String>()
        search.follow(current: "x")
        #expect(search.key == nil)
        search.request(key: "a", search: { "hint" }, shown: {})
        await search.settle()
        search.follow(current: "a")
        #expect(search.text == "hint")
        search.follow(current: nil)
        #expect(search.key == nil)
        #expect(search.text == nil)
    }

    @Test func theAcknowledgeDecisionFollowsThePresentersOrder() {
        #expect(GuideAcknowledgement.decide(cardShown: true, cardDismissed: false, tutorialStep: 3) == .dismissCard)
        #expect(GuideAcknowledgement.decide(cardShown: true, cardDismissed: true, tutorialStep: 3) == .finishTutorial)
        #expect(GuideAcknowledgement.decide(cardShown: false, cardDismissed: false, tutorialStep: 3) == .finishTutorial)
        #expect(GuideAcknowledgement.decide(cardShown: false, cardDismissed: false, tutorialStep: 2) == .nothing)
        #expect(GuideAcknowledgement.decide(cardShown: true, cardDismissed: true, tutorialStep: 4) == .nothing)
    }
}
