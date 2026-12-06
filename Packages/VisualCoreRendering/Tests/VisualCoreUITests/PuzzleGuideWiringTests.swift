// PuzzleGuideWiringTests — feature R03-G06-10 (T-R03G0610-002, research R2 Q8; contracts/api.md §VisualCoreUI).
// `PuzzleGuideWiring.wire(_:guide:levels:acknowledge:hint:open:refused:)` reproduces the guide and level-list wiring
// of the five games' presenter `init`: the acknowledge and hint buttons reach the owner's actions, an open level's id
// reaches the owner's open action, a locked level's refusal reaches it as `refusal.text` (exactly one of open and
// refused per tap, decided by the list's progress), and the owner is held weakly (after it is released nothing is
// forwarded and it is not kept alive). A legacy owner wired with the games' closures, copied verbatim, records the
// same events for the same presses and taps. Fixture rules from `LevelListFollowTests` ("lf-001" … "lf-004").
#if os(iOS)
import Testing
import UIKit
import VisualCoreSimulation
@testable import VisualCoreUI

/// A presenter stand-in recording what reached it.
@MainActor
final class WiringOwner {
    var events: [String] = []
    func acknowledge() { events.append("acknowledge") }
    func requestHint() { events.append("hint") }
    func open(_ id: String) { events.append("open \(id)") }
    func say(_ text: String) { events.append("say \(text)") }
}

@Suite("PuzzleGuideWiring")
@MainActor
struct PuzzleGuideWiringTests {
    /// A guide panel and a fresh level list of the fixture rules.
    static func makeViews() -> (guide: GuidePanelView, levels: LevelListView<FollowRules>) {
        let guide: GuidePanelView = GuidePanelView(identifierPrefix: "wt")
        guide.announcer = { (_: String) in }
        let levels: LevelListView<FollowRules> = LevelListView(list: LevelList(progress: .fresh), progress: .fresh)
        return (guide, levels)
    }

    /// Wires `owner` with the shared piece.
    static func sharedWire(_ owner: WiringOwner, guide: GuidePanelView, levels: LevelListView<FollowRules>) {
        PuzzleGuideWiring.wire(owner, guide: guide, levels: levels,
                               acknowledge: { (owner: WiringOwner) in owner.acknowledge() },
                               hint: { (owner: WiringOwner) in owner.requestHint() },
                               open: { (owner: WiringOwner, id: String) in owner.open(id) },
                               refused: { (owner: WiringOwner, text: String) in owner.say(text) })
    }

    /// Wires `owner` with the games' closures, copied verbatim (the port guard and level number left out: they stay
    /// in the game's open action).
    static func legacyWire(_ owner: WiringOwner, guide: GuidePanelView, levels: LevelListView<FollowRules>) {
        guide.onAcknowledge = { [weak owner] in owner?.acknowledge() }
        guide.onHint = { [weak owner] in owner?.requestHint() }
        levels.onOpen = { [weak owner] (id: String) in
            guard let owner else { return }
            owner.open(id)
        }
        levels.onRefused = { [weak owner] refusal in
            owner?.say(refusal.text)
        }
    }

    /// Presses and taps: both buttons, an open level, a locked level, a band opener, an unknown id.
    static func drive(guide: GuidePanelView, levels: LevelListView<FollowRules>) {
        guide.acknowledge()
        guide.requestHint()
        levels.select("lf-001")
        levels.select("lf-002")
        levels.select("lf-003")
        levels.select("lf-999")
        guide.requestHint()
    }

    @Test("buttons and taps reach the owner's actions")
    func forwards() {
        let views = Self.makeViews()
        let owner: WiringOwner = WiringOwner()
        Self.sharedWire(owner, guide: views.guide, levels: views.levels)
        Self.drive(guide: views.guide, levels: views.levels)
        let locked: String = LevelOpenRefusal.locked(previous: 1).text
        #expect(owner.events.count == 7)
        #expect(owner.events.prefix(3) == ["acknowledge", "hint", "open lf-001"])
        #expect(owner.events[3] == "say " + locked)
        #expect(owner.events.last == "hint")
    }

    @Test("the shared wiring records what the games' wiring recorded")
    func matchesLegacyWiring() {
        let sharedViews = Self.makeViews()
        let legacyViews = Self.makeViews()
        let shared: WiringOwner = WiringOwner()
        let legacy: WiringOwner = WiringOwner()
        Self.sharedWire(shared, guide: sharedViews.guide, levels: sharedViews.levels)
        Self.legacyWire(legacy, guide: legacyViews.guide, levels: legacyViews.levels)
        Self.drive(guide: sharedViews.guide, levels: sharedViews.levels)
        Self.drive(guide: legacyViews.guide, levels: legacyViews.levels)
        let solved: FollowProgress = FollowProgress.fresh.recordSolve("lf-001", unaided: true)
        sharedViews.levels.follow(solved)
        legacyViews.levels.follow(solved)
        Self.drive(guide: sharedViews.guide, levels: sharedViews.levels)
        Self.drive(guide: legacyViews.guide, levels: legacyViews.levels)
        #expect(shared.events == legacy.events)
        #expect(shared.events.contains("open lf-003"), "band 2 opened after one solve of band 1")
    }

    @Test("the owner is held weakly")
    func holdsOwnerWeakly() {
        let views = Self.makeViews()
        weak var released: WiringOwner?
        do {
            let owner: WiringOwner = WiringOwner()
            released = owner
            Self.sharedWire(owner, guide: views.guide, levels: views.levels)
        }
        #expect(released == nil, "the wiring does not keep the owner alive")
        Self.drive(guide: views.guide, levels: views.levels)
        #expect(views.guide.onAcknowledge != nil, "the closures stay set and do nothing")
    }
}
#endif
