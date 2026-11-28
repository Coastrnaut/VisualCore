// ErosionPainterRainSitesTests — feature 522 (R02-G23-02) T-R02G2302-002 (FR-R02G2302-006, 009; SC-R02G2302-007;
// clarification Q1). The kernel extension of feature 521 (R02-G23-01): optional rain sites. A hand level without rain
// sites keeps its literal pinned fingerprint and a byte-identical stored form (the `rainSites` key is absent, so the
// level is exactly feature 521's); a level with rain sites round-trips through `encoded()` and `decode(_:)` with its
// fingerprint and stores them in ascending (row, column); the level refusals "rain site count" (1 site, 13 sites, a
// duplicate), "rain site" (off the board) and "rain site taken" (an outlet or a fixed rain cell) come after the range
// and overlap checks and before "nothing playable"; the play refuses a cloud off the rain sites with `r02-g23.action`
// ("not a rain site", after "rain" and before "cloud limit"); the puzzle contract offers rains only on rain sites; the
// new refusals `generation` and `witness` have their reason codes. Explicit types, plain loops.
import Foundation
import Testing
@testable import ErosionPainterCore

@Suite struct ErosionPainterRainSitesTests {
    typealias Cell = ErosionPainterCell
    typealias Level = ErosionPainterLevel
    typealias Action = ErosionPainterAction

    /// The fingerprint of ``hand(rainSites:editable:maxClouds:fixedRain:budget:)`` without rain sites, recorded on
    /// 2026-11-28 with the unchanged feature-521 kernel before the extension was made.
    static let pinnedFingerprint: String = "99e8791062680a21c037b2e96bc3cb59880d7e42744352e2b7e51786c3a30c99"

    /// The stored form of the hand level without rain sites, byte for byte, recorded with the unchanged kernel.
    static let pinnedStoredForm: String = #"""
        {"basin":[{"column":4,"row":4}],"budget":3,\#
        "canyon":[{"cell":{"column":1,"row":0},"drain":3,"targetHeight":9}],"capacity":1,"ceiling":20,\#
        "depthTolerance":0,"difficulty":1,"drainageTolerance":0,"editable":[{"column":1,"row":0},\#
        {"column":1,"row":1}],"epochs":2,"erosionRate":1,\#
        "fingerprint":"99e8791062680a21c037b2e96bc3cb59880d7e42744352e2b7e51786c3a30c99",\#
        "fixedRain":[{"column":2,"row":0}],"floor":0,"height":5,"heights":[[8,10,11,10,10],[10,10,10,10,10],\#
        [10,10,10,10,10],[10,10,10,10,10],[10,10,10,10,10]],"id":"rain-sites-hand","maxClouds":1,\#
        "outlets":[{"column":0,"row":0}],"rainAmount":1,"reserve":2,\#
        "ridges":[{"cell":{"column":2,"row":0},"guardHeight":9}],"schema":1,"seed":522,"tutorial":false,"width":5}
        """#

    /// The outlet of the hand level.
    static let outlet: Cell = Cell(column: 0, row: 0)
    /// The fixed rain cell (and ridge) of the hand level.
    static let fixed: Cell = Cell(column: 2, row: 0)
    /// The editable cells of the hand level.
    static let editable: [Cell] = [Cell(column: 1, row: 0), Cell(column: 1, row: 1)]
    /// Three rain sites of the hand level, given out of order.
    static let threeSites: [Cell] = [Cell(column: 3, row: 1), Cell(column: 1, row: 2), Cell(column: 2, row: 3)]

    /// A 5 × 5 hand level at height 10: the outlet (0, 0) at 8, a ridge (2, 0) at 11 under fixed rain, canyon (1, 0)
    /// draining west to depth 9, basin (4, 4), editable (1, 0) and (1, 1); the values given override the defaults.
    static func hand(rainSites: [Cell]? = nil, editable: [Cell] = editable, maxClouds: Int = 1,
                     fixedRain: [Cell] = [fixed], budget: Int = 3) throws(ErosionPainterError) -> Level {
        var heights: [[Int]] = []
        for _ in 0..<5 { heights.append([10, 10, 10, 10, 10]) }
        heights[0][0] = 8
        heights[0][2] = 11
        let canyon: [ErosionPainterCanyonCell] = [
            ErosionPainterCanyonCell(cell: Cell(column: 1, row: 0), drain: .west, targetHeight: 9)
        ]
        return try Level(id: "rain-sites-hand", seed: 522, difficulty: 1, width: 5, height: 5, heights: heights,
                         floor: 0, ceiling: 20, outlets: [outlet],
                         ridges: [ErosionPainterRidge(cell: fixed, guardHeight: 9)], basin: [Cell(column: 4, row: 4)],
                         canyon: canyon, drainageTolerance: 0, depthTolerance: 0, editable: editable, reserve: 2,
                         maxClouds: maxClouds, fixedRain: fixedRain, rainAmount: 1, erosionRate: 1, capacity: 1,
                         epochs: 2, budget: budget, tutorial: false, rainSites: rainSites)
    }

    /// The level refusal of `make`, or nil when it is accepted.
    static func refusal(_ make: () throws(ErosionPainterError) -> Level) -> String? {
        do {
            _ = try make()
            return nil
        } catch {
            if case .level(let name) = error { return name }
            return "\(error)"
        }
    }

    /// A fresh play of `level` after `begin`.
    static func playing(_ level: Level) throws -> ErosionPainterPlay {
        var play: ErosionPainterPlay = ErosionPainterPlay(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    @Test func aLevelWithoutRainSitesKeepsFeature521sFingerprintAndStoredForm() throws {
        let level: Level = try Self.hand()
        #expect(level.rainSites == nil)
        #expect(level.fingerprint == Self.pinnedFingerprint, "fingerprint \(level.fingerprint)")
        let text: String = try #require(String(data: level.encoded(), encoding: .utf8))
        #expect(text == Self.pinnedStoredForm, "stored form \(text)")
        #expect(!text.contains("\"rainSites\""))
        let decoded: Level = try Level.decode(level.encoded())
        #expect(decoded == level)
        #expect(decoded.rainSites == nil)
        #expect(decoded.encoded() == level.encoded())
    }

    @Test func aLevelWithRainSitesRoundTripsWithItsFingerprint() throws {
        let level: Level = try Self.hand(rainSites: Self.threeSites)
        let sorted: [Cell] = Self.threeSites.sorted()
        #expect(level.rainSites == sorted)
        #expect(level.fingerprint != Self.pinnedFingerprint)
        let data: Data = level.encoded()
        let text: String = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains("\"rainSites\""))
        let decoded: Level = try Level.decode(data)
        #expect(decoded == level)
        #expect(decoded.fingerprint == level.fingerprint)
        #expect(decoded.rainSites == sorted)
        #expect(decoded.encoded() == data)
        let plain: Level = try JSONDecoder().decode(Level.self, from: data)
        #expect(plain == level)
        // The same rain sites in another order give the same level.
        let reordered: Level = try Self.hand(rainSites: sorted.reversed())
        #expect(reordered.fingerprint == level.fingerprint)
        // An edited rain site breaks the stored fingerprint.
        let edited: String = text.replacingOccurrences(of: "\"rainSites\":[{\"column\":3,\"row\":1}",
                                                       with: "\"rainSites\":[{\"column\":4,\"row\":1}")
        #expect(edited != text)
        do {
            _ = try Level.decode(Data(edited.utf8))
            Issue.record("an edited rain site decodes")
        } catch {
            #expect(error == .malformed("fingerprint"))
        }
    }

    @Test func rainSiteRefusalsComeInOrder() {
        // Accepted: 2 and 12 rain sites.
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1), Cell(column: 1, row: 2)])
        } == nil)
        var twelve: [Cell] = []
        for row in 2...4 {
            for column in 0...3 { twelve.append(Cell(column: column, row: row)) }
        }
        #expect(twelve.count == 12)
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in try Self.hand(rainSites: twelve) } == nil)
        // "rain site count": 1 site, 13 sites, a duplicate.
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1)])
        } == "rain site count")
        let thirteen: [Cell] = twelve + [Cell(column: 4, row: 1)]
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: thirteen)
        } == "rain site count")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1), Cell(column: 3, row: 1)])
        } == "rain site count")
        // "rain site": off the board.
        let offBoard: [Cell] = [Cell(column: 5, row: 2), Cell(column: 3, row: 5), Cell(column: -1, row: 0)]
        for cell in offBoard {
            #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
                try Self.hand(rainSites: [Cell(column: 3, row: 1), cell])
            } == "rain site", "\(cell)")
        }
        // "rain site taken": the outlet, the fixed rain cell.
        let taken: [Cell] = [Self.outlet, Self.fixed]
        for cell in taken {
            #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
                try Self.hand(rainSites: [Cell(column: 3, row: 1), cell])
            } == "rain site taken", "\(cell)")
        }
        // The order among the rain site rules: count before board, board before taken.
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 5, row: 2)])
        } == "rain site count")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Self.outlet, Cell(column: 5, row: 2)])
        } == "rain site")
        // After the range and overlap checks.
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1)], editable: [Self.outlet])
        } == "editable on outlet")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1)], fixedRain: [Self.outlet])
        } == "fixed rain on outlet")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1)], budget: 0)
        } == "budget")
        // Before "nothing playable" and "no rain".
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(editable: [], maxClouds: 0)
        } == "nothing playable")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1)], editable: [], maxClouds: 0)
        } == "rain site count")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1), Cell(column: 5, row: 2)], editable: [], maxClouds: 0)
        } == "rain site")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1), Self.fixed], editable: [], maxClouds: 0)
        } == "rain site taken")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(maxClouds: 0, fixedRain: [])
        } == "no rain")
        #expect(Self.refusal { () throws(ErosionPainterError) -> Level in
            try Self.hand(rainSites: [Cell(column: 3, row: 1)], maxClouds: 0, fixedRain: [])
        } == "rain site count")
    }

    @Test func thePlayRefusesACloudOffTheRainSites() throws {
        let level: Level = try Self.hand(rainSites: Self.threeSites)
        let offSite: Cell = Cell(column: 3, row: 3)
        #expect(!level.isRainSite(offSite))
        #expect(level.isRainSite(Cell(column: 3, row: 1)))
        var play: ErosionPainterPlay = try Self.playing(level)
        let before: String = play.fingerprint
        do {
            try play.apply(.rain(offSite), expecting: play.fingerprint)
            Issue.record("a cloud off the rain sites is accepted")
        } catch {
            #expect(error == .action("not a rain site"))
            #expect(error.reasonCode == "r02-g23.action")
        }
        #expect(play.fingerprint == before)
        #expect(play.actionsSpent == 0)
        // "rain" (the outlet, the fixed rain cell, off the board) comes before "not a rain site".
        let rainRefused: [Cell] = [Self.outlet, Self.fixed, Cell(column: 7, row: 1)]
        for cell in rainRefused {
            do {
                try play.apply(.rain(cell), expecting: play.fingerprint)
                Issue.record("rain on \(cell) is accepted")
            } catch {
                #expect(error == .action("rain"), "\(cell)")
            }
        }
        // On a rain site the cloud is accepted; at the cloud limit an off-site cloud is still "not a rain site" and
        // another rain site is "cloud limit".
        try play.apply(.rain(Cell(column: 3, row: 1)), expecting: play.fingerprint)
        #expect(play.actionsSpent == 1)
        do {
            try play.apply(.rain(offSite), expecting: play.fingerprint)
            Issue.record("a cloud off the rain sites is accepted at the limit")
        } catch {
            #expect(error == .action("not a rain site"))
        }
        do {
            try play.apply(.rain(Cell(column: 1, row: 2)), expecting: play.fingerprint)
            Issue.record("a cloud above the limit is accepted")
        } catch {
            #expect(error == .action("cloud limit"))
        }
        // Without rain sites the same off-site cell is accepted (feature 521's behaviour).
        let open: Level = try Self.hand()
        #expect(open.isRainSite(offSite))
        var free: ErosionPainterPlay = try Self.playing(open)
        try free.apply(.rain(offSite), expecting: free.fingerprint)
        #expect(free.actionsSpent == 1)
    }

    @Test func thePuzzleOffersRainsOnlyOnRainSites() throws {
        let level: Level = try Self.hand(rainSites: Self.threeSites)
        let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        let moves: [Action] = puzzle.moves(in: puzzle.initialState)
        var expected: [Action] = []
        for cell in Self.editable { expected.append(.raise(cell)) }
        for cell in Self.editable { expected.append(.lower(cell)) }
        for cell in Self.editable { expected.append(.spillway(cell)) }
        for cell in Self.threeSites.sorted() { expected.append(.rain(cell)) }
        #expect(moves == expected)
        #expect(puzzle.apply(.rain(Cell(column: 3, row: 3)), to: puzzle.initialState) == nil)
        let placed: ErosionPainterPuzzle.Position? = puzzle.apply(.rain(Cell(column: 3, row: 1)),
                                                                  to: puzzle.initialState)
        let after: ErosionPainterPuzzle.Position = try #require(placed)
        #expect(after.arrangement.clouds == [Cell(column: 3, row: 1)])
        // At the cloud limit only the clear of the placed cloud remains among the rain moves.
        let next: [Action] = puzzle.moves(in: after)
        var rains: Int = 0
        for move in next {
            if case .rain = move { rains += 1 }
        }
        #expect(rains == 0)
        #expect(next.last == .clearRain(Cell(column: 3, row: 1)))
        // Without rain sites every board cell but the outlet and the fixed rain cell is offered.
        let open: Level = try Self.hand()
        let openPuzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: open)
        #expect(openPuzzle.moves(in: openPuzzle.initialState).count == 6 + 25 - 2)
    }

    @Test func theNewRefusalsHaveTheirReasonCodes() {
        #expect(ErosionPainterError.generation(7).reasonCode == "r02-g23.generation")
        #expect(ErosionPainterError.witness("digest").reasonCode == "r02-g23.witness")
        #expect(ErosionPainterError.generation(7) != ErosionPainterError.generation(8))
    }
}
