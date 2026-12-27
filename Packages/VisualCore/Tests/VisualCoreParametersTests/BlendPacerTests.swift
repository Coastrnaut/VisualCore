// BlendPacerTests — feature R03-G23-06 T-R03G2306-009 (TESTS) (FR-R03G2306-008, SC-R03G2306-006; checklist F5; contract
// specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreParameters; research D3). The
// shared pacer of a picture that blends or cuts.
//
// Every expected frame is counted by hand from the table of the contract, or comes from `Ledger`, the table written
// again over a list of starts; the pacer is never asked what it would do. Where the gap matters a test runs with both
// pairs of gaps, 36 and 16 and 16 and 16, and with both kinds of `next`:
//   - `.direct`: `(wanted, true)`, blends of 18 … 27 frames (Moire Observatory);
//   - `.between`: a new light with a new setting is a cut of its own first, two changed values cut, blends of 22 … 27
//     frames (Aurora Geode).
// All tests count frame indices; no clock is read. The seeded series use a small generator of their own, seed 2306.
import Testing
import VisualCoreParameters

@Suite struct BlendPacerTests {
    /// A picture: two values that may blend and a light that cuts.
    struct Picture: Equatable, Sendable {
        var a: Int = 0
        var b: Int = 0
        var light: Int = 0
    }

    typealias Paint = BlendPaint<Picture>

    /// The two kinds of `next`.
    enum Rule: CaseIterable, Sendable {
        case direct, between

        /// The blend lengths of the game with this rule.
        var lengths: ClosedRange<Int> { self == .direct ? 18...27 : 22...27 }

        func next(_ shown: Picture, _ wanted: Picture) -> (picture: Picture, blends: Bool) {
            if self == .direct { return (wanted, true) }
            let changed: Int = (shown.a == wanted.a ? 0 : 1) + (shown.b == wanted.b ? 0 : 1)
            if changed != 1 { return (wanted, false) }
            if shown.light == wanted.light { return (wanted, true) }
            return (Picture(a: shown.a, b: shown.b, light: wanted.light), false)
        }
    }

    /// One pair of gaps with one rule.
    struct Setup: Sendable, CustomStringConvertible {
        let blendGap: Int
        let cutGap: Int
        let rule: Rule
        var description: String { "\(blendGap)/\(cutGap) \(rule)" }
    }

    static let setups: [Setup] = makeSetups()

    static func makeSetups() -> [Setup] {
        var out: [Setup] = []
        for rule in Rule.allCases {
            out.append(Setup(blendGap: 36, cutGap: 16, rule: rule))
            out.append(Setup(blendGap: 16, cutGap: 16, rule: rule))
        }
        return out
    }

    static let gapPairs: [(blend: Int, cut: Int)] = [(36, 16), (16, 16)]

    /// A pacer with its rule, and how often the rule was asked.
    struct Rig {
        var pacer: BlendPacer<Picture>
        let rule: Rule
        var asked: Int = 0

        init(_ setup: Setup) {
            pacer = BlendPacer<Picture>(blendGap: setup.blendGap, cutGap: setup.cutGap)
            rule = setup.rule
        }

        mutating func paint(_ frame: Int, _ wanted: Picture, _ length: Int) -> Paint {
            var count: Int = 0
            let rule: Rule = self.rule
            let answer: Paint = pacer.paint(at: frame, wanted: wanted, length: length) {
                (shown: Picture, wish: Picture) -> (picture: Picture, blends: Bool) in
                count += 1
                return rule.next(shown, wish)
            }
            asked += count
            return answer
        }
    }

    static let zero: Picture = Picture()
    static let one: Picture = Picture(a: 1)
    static let two: Picture = Picture(a: 2)
    static let three: Picture = Picture(a: 3)

    /// A rig that cut to `zero` on `frame` and rests there.
    static func rested(_ setup: Setup, at frame: Int = 0) -> Rig {
        var rig: Rig = Rig(setup)
        let first: Paint = rig.paint(frame, zero, 22)
        #expect(first == .cut(zero), "\(setup): the first picture")
        return rig
    }

    /// A rig whose blend from `zero` to `one`, `length` frames long, started on frame 16.
    static func blending(_ setup: Setup, length: Int) -> Rig {
        var rig: Rig = rested(setup)
        let first: Paint = rig.paint(16, one, length)
        #expect(first == .blend(from: zero, to: one, frame: 0, length: length), "\(setup): the start")
        return rig
    }

    // MARK: The table

    /// The table of the contract over the starts seen so far, for indices that never fall and never overflow.
    struct Ledger {
        let setup: Setup
        var shown: Picture?
        var lastStart: Int = 0
        var lastGap: Int = 0
        var running: (from: Picture, to: Picture, start: Int, length: Int)?

        mutating func expected(_ frame: Int, _ wanted: Picture, _ length: Int) -> Paint {
            guard let rest = shown else {
                shown = wanted
                lastStart = frame
                lastGap = setup.cutGap
                return .cut(wanted)
            }
            if let blend = running, frame - blend.start < blend.length {
                return .blend(from: blend.from, to: blend.to, frame: frame - blend.start, length: blend.length)
            }
            let otherwise: Paint = running == nil ? .hold : .cut(rest)
            running = nil
            guard wanted != rest, frame - lastStart >= lastGap else { return otherwise }
            let next: (picture: Picture, blends: Bool) = setup.rule.next(rest, wanted)
            shown = next.picture
            lastStart = frame
            if next.blends, length > 0 {
                lastGap = setup.blendGap
                running = (rest, next.picture, frame, length)
                return .blend(from: rest, to: next.picture, frame: 0, length: length)
            }
            lastGap = setup.cutGap
            return .cut(next.picture)
        }
    }

    /// A small generator (an LCG of 64 bits, upper bits used).
    struct Dice {
        var state: UInt64

        mutating func roll(_ count: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 33) % UInt64(count))
        }
    }

    // MARK: Tests

    @Test func firstPictureIsACut() {
        for setup in Self.setups {
            for frame in [0, -1, -4_000, 7, 9_000_000_000, Int.min, Int.max] {
                for length in [27, 0] {
                    var rig: Rig = Rig(setup)
                    #expect(rig.pacer.shown == nil)
                    #expect(rig.pacer.blendGap == setup.blendGap && rig.pacer.cutGap == setup.cutGap)
                    let answer: Paint = rig.paint(frame, Self.one, length)
                    #expect(answer == .cut(Self.one), "\(setup), index \(frame), length \(length)")
                    #expect(rig.pacer.shown == Self.one)
                    #expect(rig.asked == 0, "there is no shown picture to go on from")
                }
            }
        }
    }

    @Test func equalWishHolds() {
        for setup in Self.setups {
            var rig: Rig = Self.rested(setup)
            for frame in 1...200 {
                let answer: Paint = rig.paint(frame, Self.zero, 22)
                #expect(answer == .hold, "\(setup), frame \(frame)")
            }
            // No gap was used up: the wish starts on the frame it comes.
            let start: Paint = rig.paint(201, Self.one, 22)
            #expect(start == .blend(from: Self.zero, to: Self.one, frame: 0, length: 22), "\(setup)")
        }
    }

    @Test func cutThenCutGap() {
        for setup in Self.setups {
            var rig: Rig = Self.rested(setup)
            var starts: [Int] = []
            // A new wish at every frame, cuts only.
            for frame in 1...64 {
                let answer: Paint = rig.paint(frame, Picture(a: frame), 0)
                if answer == .hold { continue }
                #expect(answer == .cut(Picture(a: frame)), "\(setup), frame \(frame)")
                starts.append(frame)
            }
            #expect(starts == [16, 32, 48, 64], "\(setup)")
            // A blend after a cut waits for the same gap.
            for frame in 65..<80 {
                let answer: Paint = rig.paint(frame, Picture(a: 100), 22)
                #expect(answer == .hold, "\(setup), frame \(frame)")
            }
            let blend: Paint = rig.paint(80, Picture(a: 100), 22)
            #expect(blend == .blend(from: Picture(a: 64), to: Picture(a: 100), frame: 0, length: 22), "\(setup)")
        }
    }

    @Test func blendRunsToItsEnd() {
        for setup in Self.setups {
            for length in setup.rule.lengths {
                // The wish and the passed length change on every frame of the blend.
                var rig: Rig = Self.blending(setup, length: length)
                #expect(rig.pacer.shown == Self.one, "the end of the running blend")
                for i in 1..<length {
                    let answer: Paint = rig.paint(16 + i, Picture(a: 5 + i, light: i % 3), (i * 7) % 40 - 5)
                    #expect(answer == .blend(from: Self.zero, to: Self.one, frame: i, length: length),
                            "\(setup), length \(length), frame \(i)")
                    #expect(rig.pacer.shown == Self.one)
                }
                // Back at the end picture: one cut to it, then rest.
                var ending: Rig = rig
                let last: Paint = ending.paint(16 + length, Self.one, length)
                #expect(last == .cut(Self.one), "\(setup), length \(length): the end, once")
                let after: Paint = ending.paint(17 + length, Self.one, length)
                #expect(after == .hold, "\(setup), length \(length)")
                // Another wish: the next start at once when the gap is over, else the end first.
                let direct: Paint = rig.paint(16 + length, Self.two, length)
                if length >= setup.blendGap {
                    #expect(direct == .blend(from: Self.one, to: Self.two, frame: 0, length: length), "\(setup)")
                } else {
                    #expect(direct == .cut(Self.one), "\(setup), length \(length)")
                }
            }
        }
    }

    @Test func laterOfGapAndLengthDecides() {
        let cases: [(blendGap: Int, length: Int, start: Int)] = [(36, 27, 36), (36, 22, 36), (36, 36, 36), (36, 40, 40),
                                                                 (16, 27, 27), (16, 18, 18), (16, 16, 16), (16, 9, 16)]
        for rule in Rule.allCases {
            for row in cases {
                let setup: Setup = Setup(blendGap: row.blendGap, cutGap: 16, rule: rule)
                var rig: Rig = Self.blending(setup, length: row.length)
                for i in 1..<row.start {
                    let answer: Paint = rig.paint(16 + i, Self.two, 22)
                    let running: Paint = .blend(from: Self.zero, to: Self.one, frame: i, length: row.length)
                    let wanted: Paint = i < row.length ? running : (i == row.length ? .cut(Self.one) : .hold)
                    #expect(answer == wanted, "\(setup), length \(row.length), frame \(i)")
                }
                let next: Paint = rig.paint(16 + row.start, Self.two, 22)
                #expect(next == .blend(from: Self.one, to: Self.two, frame: 0, length: 22),
                        "\(setup), length \(row.length): the next start on frame \(row.start)")
            }
        }
    }

    @Test func newestWishWins() {
        for setup in Self.setups {
            // During a blend and the rest of its gap a new wish on every frame.
            var rig: Rig = Self.blending(setup, length: 22)
            let due: Int = 16 + max(setup.blendGap, 22)
            for frame in 17..<due {
                let answer: Paint = rig.paint(frame, Picture(a: 1_000 + frame), 22)
                if case .blend(_, let to, let i, _) = answer {
                    #expect(to == Self.one && i > 0, "\(setup), frame \(frame): no start")
                }
            }
            let start: Paint = rig.paint(due, Self.three, 24)
            #expect(start == .blend(from: Self.one, to: Self.three, frame: 0, length: 24), "\(setup): the last wish")
            // None of the wishes on the way was kept.
            for frame in (due + 1)...(due + 200) {
                let answer: Paint = rig.paint(frame, Self.three, 24)
                let i: Int = frame - due
                let running: Paint = .blend(from: Self.one, to: Self.three, frame: i, length: 24)
                let wanted: Paint = i < 24 ? running : (i == 24 ? .cut(Self.three) : .hold)
                #expect(answer == wanted, "\(setup), frame \(frame): nothing is queued")
            }
            // A wish that came and went in a gap is never drawn.
            var calm: Rig = Self.rested(setup)
            for frame in 1..<16 {
                let answer: Paint = calm.paint(frame, frame < 12 ? Self.two : Self.zero, 22)
                #expect(answer == .hold, "\(setup), frame \(frame)")
            }
            for frame in 16...60 {
                let answer: Paint = calm.paint(frame, Self.zero, 22)
                #expect(answer == .hold, "\(setup), frame \(frame): the wish was withdrawn")
            }
        }
    }

    @Test func nextMayNameAPictureBetween() {
        let wanted: Picture = Picture(a: 1, light: 2)
        let between: Picture = Picture(a: 0, light: 2)
        for gaps in Self.gapPairs {
            let setup: Setup = Setup(blendGap: gaps.blend, cutGap: gaps.cut, rule: .between)
            var rig: Rig = Self.rested(setup)
            let light: Paint = rig.paint(16, wanted, 22)
            #expect(light == .cut(between), "\(setup): the light first")
            #expect(rig.pacer.shown == between)
            for frame in 17..<32 {
                let answer: Paint = rig.paint(frame, wanted, 22)
                #expect(answer == .hold, "\(setup), frame \(frame)")
            }
            let step: Paint = rig.paint(32, wanted, 22)
            #expect(step == .blend(from: between, to: wanted, frame: 0, length: 22), "\(setup): then the blend")
            // The other rule blends both together.
            var direct: Rig = Self.rested(Setup(blendGap: gaps.blend, cutGap: gaps.cut, rule: .direct))
            let both: Paint = direct.paint(16, wanted, 22)
            #expect(both == .blend(from: Self.zero, to: wanted, frame: 0, length: 22))
        }
    }

    @Test func nextNamingTheShownPictureHolds() {
        for gaps in Self.gapPairs {
            for blends in [true, false] {
                var pacer: BlendPacer<Picture> = BlendPacer<Picture>(blendGap: gaps.blend, cutGap: gaps.cut)
                var asked: Int = 0
                var refuses: Bool = true
                func paint(_ frame: Int, _ wanted: Picture, _ length: Int) -> Paint {
                    pacer.paint(at: frame, wanted: wanted, length: length) {
                        (shown: Picture, wish: Picture) -> (picture: Picture, blends: Bool) in
                        asked += 1
                        return refuses ? (shown, blends) : (wish, true)
                    }
                }
                let first: Paint = paint(0, Self.zero, 22)
                #expect(first == .cut(Self.zero))
                for frame in 16...40 {
                    let answer: Paint = paint(frame, Self.one, 22)
                    #expect(answer == .hold, "\(gaps), frame \(frame)")
                    #expect(asked == frame - 15, "\(gaps), frame \(frame): asked again on every frame")
                    #expect(pacer.shown == Self.zero)
                }
                refuses = false
                let start: Paint = paint(41, Self.one, 27)
                #expect(start == .blend(from: Self.zero, to: Self.one, frame: 0, length: 27), "\(gaps): no gap was used")
                // At the end of a blend the picture is finished, whatever `next` says.
                refuses = true
                var answers: [Paint] = []
                for frame in 42...90 {
                    let answer: Paint = paint(frame, Self.two, 27)
                    if frame >= 41 + 27, answer != .hold { answers.append(answer) }
                }
                #expect(answers == [.cut(Self.one)], "\(gaps): finished once, no start")
            }
        }
    }

    @Test func nextIsAskedOnlyWhenDue() {
        for setup in Self.setups {
            var rig: Rig = Self.rested(setup)
            for frame in 1..<16 { _ = rig.paint(frame, Self.one, 22) }
            #expect(rig.asked == 0, "\(setup): not in a gap")
            _ = rig.paint(16, Self.one, 22)
            #expect(rig.asked == 1, "\(setup): once at the start")
            let due: Int = 16 + max(setup.blendGap, 22)
            for frame in 17..<due { _ = rig.paint(frame, Self.two, 22) }
            #expect(rig.asked == 1, "\(setup): not during a blend or its gap")
            for frame in due...(due + 100) { _ = rig.paint(frame, Self.one, 22) }
            #expect(rig.asked == 1, "\(setup): not at rest")
            _ = rig.paint(due + 101, Self.two, 22)
            #expect(rig.asked == 2, "\(setup): when the next start is due")
        }
    }

    @Test func lengthZeroCuts() {
        for setup in Self.setups {
            for length in [0, -1, Int.min] {
                // For good: every start is a cut.
                var rig: Rig = Self.rested(setup)
                for frame in 1...100 {
                    let wish: Picture = Picture(a: frame / 16)
                    let answer: Paint = rig.paint(frame, wish, length)
                    let wanted: Paint = frame % 16 == 0 ? .cut(wish) : .hold
                    #expect(answer == wanted, "\(setup), length \(length), frame \(frame)")
                }
                // For a while: with a length again the next start is a blend.
                let blend: Paint = rig.paint(112, Picture(a: 7), 22)
                #expect(blend == .blend(from: Picture(a: 6), to: Picture(a: 7), frame: 0, length: 22), "\(setup)")
            }
        }
        // The rule names the picture also when only cuts are allowed.
        var between: Rig = Self.rested(Setup(blendGap: 36, cutGap: 16, rule: .between))
        let light: Paint = between.paint(16, Picture(a: 1, light: 1), 0)
        #expect(light == .cut(Picture(a: 0, light: 1)))
    }

    @Test func lengthZeroInMidBlend() {
        for setup in Self.setups {
            var rig: Rig = Self.blending(setup, length: 27)
            for i in 1..<27 {
                let answer: Paint = rig.paint(16 + i, Self.two, i < 5 ? 27 : 0)
                #expect(answer == .blend(from: Self.zero, to: Self.one, frame: i, length: 27), "\(setup), frame \(i)")
            }
            let due: Int = 16 + max(setup.blendGap, 27)
            var frame: Int = 16 + 27
            while frame < due {
                let answer: Paint = rig.paint(frame, Self.two, 0)
                #expect(answer == (frame == 43 ? .cut(Self.one) : .hold), "\(setup), frame \(frame)")
                frame += 1
            }
            let cut: Paint = rig.paint(due, Self.two, 0)
            #expect(cut == .cut(Self.two), "\(setup): from then on only cuts")
            for later in (due + 1)..<(due + 16) {
                let answer: Paint = rig.paint(later, Self.three, 0)
                #expect(answer == .hold, "\(setup), frame \(later): the cut's own gap")
            }
            let second: Paint = rig.paint(due + 16, Self.three, 0)
            #expect(second == .cut(Self.three), "\(setup)")
        }
    }

    @Test func repeatedIndexChangesNothing() {
        for setup in Self.setups {
            for times in [2, 5] {
                let name: String = "\(setup), \(times) times"
                var rig: Rig = Self.rested(setup)
                // In a gap, with a wish that waits.
                for frame in 1..<16 {
                    for _ in 0..<times {
                        let answer: Paint = rig.paint(frame, Self.one, 22)
                        #expect(answer == .hold, "\(name), frame \(frame)")
                    }
                }
                // In a blend, its first frame included.
                for i in 0..<22 {
                    for _ in 0..<times {
                        let answer: Paint = rig.paint(16 + i, i == 0 ? Self.one : Self.two, 22)
                        #expect(answer == .blend(from: Self.zero, to: Self.one, frame: i, length: 22),
                                "\(name), blend frame \(i)")
                    }
                }
                // The end comes once, also when its index is asked for again.
                let end: Paint = rig.paint(38, Self.one, 22)
                #expect(end == .cut(Self.one), "\(name)")
                for _ in 1..<times {
                    let again: Paint = rig.paint(38, Self.one, 22)
                    #expect(again == .hold, "\(name)")
                }
                // At rest, and the gap was not lengthened by the repeats.
                for _ in 0..<times {
                    let rest: Paint = rig.paint(51, Self.one, 22)
                    #expect(rest == .hold, "\(name)")
                }
                let next: Paint = rig.paint(52, Self.two, 0)
                #expect(next == .cut(Self.two), "\(name): 36 frames after the start of the blend")
                for _ in 1..<times {
                    let other: Paint = rig.paint(52, Self.three, 0)
                    #expect(other == .hold, "\(name): one start on one index")
                }
            }
        }
    }

    @Test func fallingIndexEndsABlend() {
        for setup in Self.setups {
            for low in [29, 16, 3, -500] {
                var rig: Rig = Self.blending(setup, length: 22)
                let running: Paint = rig.paint(30, Self.one, 22)
                #expect(running == .blend(from: Self.zero, to: Self.one, frame: 14, length: 22))
                let fallen: Paint = rig.paint(low, Self.two, 22)
                #expect(fallen == .cut(Self.one), "\(setup), to \(low): the end of the blend, not the wish")
                #expect(rig.pacer.shown == Self.one)
                for frame in (low + 1)..<(low + 16) {
                    let answer: Paint = rig.paint(frame, Self.two, 22)
                    #expect(answer == .hold, "\(setup), to \(low), frame \(frame)")
                }
                let next: Paint = rig.paint(low + 16, Self.two, 22)
                #expect(next == .blend(from: Self.one, to: Self.two, frame: 0, length: 22),
                        "\(setup), to \(low): the gap of a cut counts from the fall")
            }
        }
    }

    @Test func fallingIndexInAGapHolds() {
        for setup in Self.setups {
            // Once, in the gap of a cut and long after it.
            for from in [110, 500] {
                var rig: Rig = Self.rested(setup, at: 100)
                let before: Paint = rig.paint(from, Self.zero, 22)
                #expect(before == .hold)
                let fallen: Paint = rig.paint(40, Self.one, 22)
                #expect(fallen == .hold, "\(setup), from \(from): never at once")
                for frame in 41..<56 {
                    let answer: Paint = rig.paint(frame, Self.one, 22)
                    #expect(answer == .hold, "\(setup), from \(from), frame \(frame)")
                }
                let drawn: Paint = rig.paint(56, Self.one, 22)
                #expect(drawn == .blend(from: Self.zero, to: Self.one, frame: 0, length: 22), "\(setup), from \(from)")
            }
            // Repeatedly: as long as the index falls nothing is drawn.
            var rig: Rig = Self.rested(setup, at: 1_000)
            for frame in stride(from: 999, through: 0, by: -3) {
                let answer: Paint = rig.paint(frame, Self.one, 22)
                #expect(answer == .hold, "\(setup), falling to \(frame)")
            }
            for frame in 1..<16 {
                let answer: Paint = rig.paint(frame, Self.one, 22)
                #expect(answer == .hold, "\(setup), rising to \(frame)")
            }
            let drawn: Paint = rig.paint(16, Self.one, 22)
            #expect(drawn == .blend(from: Self.zero, to: Self.one, frame: 0, length: 22), "\(setup): when it rises again")
            // After a finished blend it is the blend's gap that counts anew.
            for frame in 17...50 { _ = rig.paint(frame, Self.one, 22) }
            let again: Paint = rig.paint(20, Self.two, 22)
            #expect(again == .hold, "\(setup): after a blend")
            for frame in 21..<(20 + setup.blendGap) {
                let answer: Paint = rig.paint(frame, Self.two, 22)
                #expect(answer == .hold, "\(setup), after a blend, frame \(frame)")
            }
            let next: Paint = rig.paint(20 + setup.blendGap, Self.two, 22)
            #expect(next == .blend(from: Self.one, to: Self.two, frame: 0, length: 22), "\(setup)")
        }
    }

    @Test func missedFramesAreSkipped() {
        for setup in Self.setups {
            // Over some frames of the blend.
            var rig: Rig = Self.blending(setup, length: 22)
            for i in [3, 4, 9, 21] {
                let answer: Paint = rig.paint(16 + i, Self.one, 22)
                #expect(answer == .blend(from: Self.zero, to: Self.one, frame: i, length: 22), "\(setup), frame \(i)")
            }
            // Over the end, with the old wish and with a new one.
            for jump in [22, 40, 5_000] {
                var same: Rig = Self.blending(setup, length: 22)
                let end: Paint = same.paint(16 + jump, Self.one, 22)
                #expect(end == .cut(Self.one), "\(setup), jump \(jump)")
                let rest: Paint = same.paint(17 + jump, Self.one, 22)
                #expect(rest == .hold, "\(setup), jump \(jump)")
                var other: Rig = Self.blending(setup, length: 22)
                let next: Paint = other.paint(16 + jump, Self.two, 25)
                let start: Paint = .blend(from: Self.one, to: Self.two, frame: 0, length: 25)
                #expect(next == (jump >= setup.blendGap ? start : .cut(Self.one)), "\(setup), jump \(jump)")
            }
            // A jump over a whole gap is one start, not two.
            var gap: Rig = Self.rested(setup)
            let first: Paint = gap.paint(400, Self.one, 0)
            #expect(first == .cut(Self.one))
            let second: Paint = gap.paint(401, Self.two, 0)
            #expect(second == .hold, "\(setup)")
        }
    }

    /// A difference taken with a plain minus stops the process here.
    @Test func extremeIndicesDoNotTrap() {
        for setup in Self.setups {
            let blend: Paint = .blend(from: Self.zero, to: Self.one, frame: 0, length: 22)
            // At rest and in a gap: the way from the lowest index overflows, so the gap is over.
            for high in [0, 1, Int.max] {
                var rest: Rig = Self.rested(setup, at: Int.min)
                let hold: Paint = rest.paint(high, Self.zero, 22)
                #expect(hold == .hold, "\(setup), \(high): nothing is wanted")
                var gap: Rig = Self.rested(setup, at: Int.min)
                let start: Paint = gap.paint(high, Self.one, 22)
                #expect(start == blend, "\(setup), \(high)")
            }
            // In a running blend: it is over.
            for wish in [Self.one, Self.two] {
                var rig: Rig = Self.rested(setup, at: Int.min)
                let start: Paint = rig.paint(Int.min + 16, Self.one, 22)
                #expect(start == blend)
                let far: Paint = rig.paint(Int.max, wish, 22)
                let next: Paint = .blend(from: Self.one, to: Self.two, frame: 0, length: 22)
                #expect(far == (wish == Self.one ? .cut(Self.one) : next), "\(setup): the blend is over")
            }
            // A blend that could never end by its length.
            var endless: Rig = Self.rested(setup, at: Int.min)
            _ = endless.paint(Int.min + 16, Self.one, Int.max)
            let over: Paint = endless.paint(Int.max, Self.one, 22)
            #expect(over == .cut(Self.one), "\(setup): whatever its length")
            // Up to the highest index.
            var top: Rig = Self.rested(setup, at: Int.max - 21)
            for frame in (Int.max - 20)..<(Int.max - 5) {
                let answer: Paint = top.paint(frame, Self.one, 22)
                #expect(answer == .hold, "\(setup)")
            }
            let late: Paint = top.paint(Int.max - 5, Self.one, 22)
            #expect(late == blend, "\(setup)")
            let last: Paint = top.paint(Int.max, Self.one, 22)
            #expect(last == .blend(from: Self.zero, to: Self.one, frame: 5, length: 22), "\(setup)")
            // Down again: a fall, in a blend and in a gap.
            let fallen: Paint = top.paint(Int.min, Self.two, 22)
            #expect(fallen == .cut(Self.one), "\(setup): a fall ends the blend")
            let waits: Paint = top.paint(Int.min + 15, Self.two, 22)
            #expect(waits == .hold, "\(setup)")
            var held: Rig = Self.rested(setup, at: Int.max)
            let gapFall: Paint = held.paint(Int.min, Self.one, 22)
            #expect(gapFall == .hold, "\(setup): a fall in a gap holds")
            let risen: Paint = held.paint(Int.min + 16, Self.one, 22)
            #expect(risen == blend, "\(setup)")
        }
    }

    @Test func gapsBelowOneCountAsOne() {
        for gap in [0, -1, Int.min, 1] {
            var pacer: BlendPacer<Picture> = BlendPacer<Picture>(blendGap: gap, cutGap: gap)
            #expect(pacer.blendGap == 1 && pacer.cutGap == 1, "gap \(gap)")
            for frame in 0..<10 {
                // Two calls on one index never give two starts.
                for call in 0..<2 {
                    let wish: Picture = Picture(a: 2 * frame + call)
                    let answer: Paint = pacer.paint(at: frame, wanted: wish, length: 0) { ($1, true) }
                    #expect(answer == (call == 0 ? .cut(wish) : .hold), "gap \(gap), frame \(frame)")
                }
            }
            // A blend is not cut short by the small gap.
            var blending: BlendPacer<Picture> = BlendPacer<Picture>(blendGap: gap, cutGap: gap)
            _ = blending.paint(at: 0, wanted: Self.zero, length: 5) { ($1, true) }
            for i in 0..<5 {
                let wish: Picture = i == 0 ? Self.one : Self.two
                let answer: Paint = blending.paint(at: 1 + i, wanted: wish, length: 5) { ($1, true) }
                #expect(answer == .blend(from: Self.zero, to: Self.one, frame: i, length: 5), "gap \(gap)")
            }
        }
        let mixed: BlendPacer<Picture> = BlendPacer<Picture>(blendGap: 36, cutGap: 0)
        #expect(mixed.blendGap == 36 && mixed.cutGap == 1)
    }

    @Test func seededSeriesKeepTheRules() {
        for (number, setup) in Self.setups.enumerated() {
            for series in 0..<4 {
                let name: String = "\(setup), series \(series)"
                var dice: Dice = Dice(state: 2_306 &+ UInt64(100 * number + series))
                let lengths: ClosedRange<Int> = setup.rule.lengths
                var rig: Rig = Rig(setup)
                var ledger: Ledger = Ledger(setup: setup)
                var frame: Int = 0
                var wish: Picture = Self.zero
                var shown: Picture?
                var lastStart: Int?
                var lastGap: Int = 0
                var ownGap: Int = 0
                var blendEnd: Int = 0
                var starts: Int = 0
                var blends: Int = 0
                var faults: [String] = []
                for call in 0..<2_000 {
                    // Mostly one frame, now and then none or some missed ones.
                    if call > 0 { frame += dice.roll(12) == 0 ? dice.roll(30) : 1 }
                    if dice.roll(3) == 0 {
                        wish = Picture(a: dice.roll(4), b: dice.roll(2), light: dice.roll(3))
                    }
                    let length: Int = dice.roll(6) == 0 ? 0 : lengths.lowerBound + dice.roll(lengths.count)
                    let expected: Paint = ledger.expected(frame, wish, length)
                    let answer: Paint = rig.paint(frame, wish, length)
                    if answer != expected { faults.append("call \(call): \(answer), not \(expected)") }
                    // The promises, read from the answers alone.
                    var started: Bool = false
                    switch answer {
                    case .hold:
                        if frame < blendEnd { faults.append("call \(call): a blend broken off") }
                    case .cut(let picture):
                        if frame < blendEnd { faults.append("call \(call): a blend cut short") }
                        started = picture != shown
                        if started { ownGap = setup.cutGap }
                        shown = picture
                    case .blend(let from, let to, let i, let blendLength):
                        started = i == 0 && frame != lastStart
                        if started {
                            if from != shown { faults.append("call \(call): a blend from elsewhere") }
                            if frame < blendEnd { faults.append("call \(call): a start in a blend") }
                            ownGap = setup.blendGap
                            blendEnd = frame + blendLength
                            blends += 1
                        } else if to != shown {
                            faults.append("call \(call): another end")
                        }
                        shown = to
                    }
                    if started {
                        if let last = lastStart, frame - last < lastGap {
                            faults.append("call \(call): \(frame - last) frames after the last start")
                        }
                        lastStart = frame
                        lastGap = ownGap
                        starts += 1
                    }
                    if rig.pacer.shown != shown { faults.append("call \(call): `shown` is something else") }
                }
                // The last wish comes to rest: a gap, a cut before the blend, its gap, the blend.
                let limit: Int = setup.blendGap + setup.cutGap + 27
                for _ in 0..<limit {
                    frame += 1
                    let expected: Paint = ledger.expected(frame, wish, 27)
                    let answer: Paint = rig.paint(frame, wish, 27)
                    if answer != expected { faults.append("at the end: \(answer), not \(expected)") }
                }
                let rest: Paint = rig.paint(frame + 1, wish, 27)
                #expect(rest == .hold && rig.pacer.shown == wish, "\(name): the last wish at rest")
                #expect(faults.isEmpty, "\(name): \(faults.count) faults, first \(faults.first ?? "")")
                #expect(starts > 40 && blends > 10, "\(name): \(starts) starts, \(blends) blends")
            }
        }
    }
}
