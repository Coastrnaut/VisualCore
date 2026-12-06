// LevelListFollowTests — feature R03-G06-10 (T-R03G0610-002, research R2 Q7; contracts/api.md §VisualCoreUI).
// `LevelListView.follow(_:)` reproduces the list part of the games' `follow(core)`: a list made with `.fresh` ignores
// a fresh progress, takes a changed progress in once (list and progress), ignores the same progress again (cells kept)
// and follows every later change. A legacy copy of the games' block (`listedProgress` plus `update`) runs the same
// progress sequence on a second list and must show the same list and progress after every step. The rules are a test
// fixture ("lf-001" … "lf-004", two bands of 2); nothing here is a shipped game's.
#if os(iOS)
import Testing
import UIKit
import VisualCoreSimulation
@testable import VisualCoreUI

/// "lf-001" … "lf-004", two bands of 2; band 2 opens after one solve of band 1.
enum FollowRules: LevelProgressRules {
    static var idPrefix: String { "lf-" }
    static var levelCount: Int { 4 }
    static var perBand: Int { 2 }
    static var bandOpening: Int { 1 }
    static var finishedStep: Int { 2 }
    static var cardIDs: [String] { [] }
    static var reasonCode: String { "test.follow-progress" }
    static var completeHeader: String { "Every follow level done" }
}

/// The fixture's progress, as each game names its own.
typealias FollowProgress = LevelProgress<FollowRules>

@Suite("LevelListView.follow")
@MainActor
struct LevelListFollowTests {
    /// A progress sequence as the cores deliver it: fresh, opened, solved, the same again, tutorial step, solved more.
    static func sequence() -> [FollowProgress] {
        let fresh: FollowProgress = .fresh
        let opened: FollowProgress = (try? fresh.open("lf-001").get()) ?? fresh
        let solved: FollowProgress = opened.recordSolve("lf-001", unaided: true)
        let stepped: FollowProgress = solved.setTutorialStep(1)
        let more: FollowProgress = stepped.recordSolve("lf-002", unaided: false)
        return [fresh, opened, opened, solved, solved, stepped, more, more, fresh]
    }

    @Test("a fresh list ignores a fresh progress")
    func freshIgnored() {
        let list: LevelListView<FollowRules> = LevelListView(list: LevelList(progress: .fresh), progress: .fresh)
        let cells: [LevelListCell] = list.cells
        #expect(!list.follow(.fresh))
        #expect(list.cells == cells, "the cells are kept")
    }

    @Test("a changed progress is taken in once; the same progress again changes nothing")
    func changedOnce() {
        let list: LevelListView<FollowRules> = LevelListView(list: LevelList(progress: .fresh), progress: .fresh)
        let solved: FollowProgress = FollowProgress.fresh.recordSolve("lf-001", unaided: false)
        #expect(list.follow(solved))
        #expect(list.progress == solved)
        #expect(list.list == LevelList(progress: solved))
        let cells: [LevelListCell] = list.cells
        #expect(!list.follow(solved))
        #expect(list.cells == cells, "the same ids keep the same cells")
        #expect(list.cell(id: "lf-001")?.symbol == .filledRing(unaided: false))
    }

    @Test("follow agrees with the games' listedProgress block step by step")
    func matchesLegacyBlock() {
        let shared: LevelListView<FollowRules> = LevelListView(list: LevelList(progress: .fresh), progress: .fresh)
        let legacy: LevelListView<FollowRules> = LevelListView(list: LevelList(progress: .fresh), progress: .fresh)
        var listedProgress: FollowProgress = .fresh
        var legacyUpdates: Int = 0
        var sharedUpdates: Int = 0
        for (step, progress) in Self.sequence().enumerated() {
            // The games' block, copied verbatim, game types replaced.
            if listedProgress != progress {
                listedProgress = progress
                legacy.update(LevelList(progress: progress), progress: progress)
                legacyUpdates += 1
            }
            if shared.follow(progress) { sharedUpdates += 1 }
            #expect(shared.list == legacy.list, "step \(step): list")
            #expect(shared.progress == legacy.progress, "step \(step): progress")
            #expect(sharedUpdates == legacyUpdates, "step \(step): updates")
        }
        #expect(sharedUpdates == 5)
    }
}
#endif
