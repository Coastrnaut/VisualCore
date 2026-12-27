// GhostTrailTests — R03-G20-05 T-R03G2005-007 (agent A) (clarify Q1; contracts/ghost-trail.md §Tests): `GhostTrail`
// against the inline forms it replaces and against its documented limits. The weight equals the written-out expression
// bit for bit over the lives, floor and opacities of both callers, falls to the floor and stays there, and a fade the
// shared rule refuses gives the floor; the presences around a present sum to 1; the band rule finds every tick for a
// pitch of either sign and gives −1 where there is none. Plain loops, explicit types, no random source.
import Foundation
import Testing
import VisualCoreShaderSource

/// The echo-stack weights and the band rule (see the file header).
@Suite struct GhostTrailTests {
    /// The lives of the two callers, in ticks.
    static let lives: [Double] = [6, 8]
    /// The curve and the floor both callers use.
    static let curve: Double = 1.5
    static let ghostFloor: Double = 0.35
    /// The least, the neutral and the largest opacity.
    static let opacities: [Double] = [0.85, 1, 1.15]
    /// The ages 0 … 30 in steps of 0.25.
    static let ageSteps: Int = 120
    /// The ticks of the longest run, 0 … 120.
    static let ticks: Int = 121

    /// The weight with this suite's curve and floor.
    static func weight(_ age: Double, life: Double, opacity: Double) -> Double {
        GhostTrail.weight(age: age, life: life, curve: curve, ghostFloor: ghostFloor, opacity: opacity)
    }

    /// Bit-equal to min(1, floor + (1 − floor) · (1 − min(age ÷ life, 1))^curve · opacity), written out here.
    @Test func weightEqualsTheInlineForm() {
        var compared: Int = 0
        for life in Self.lives {
            for opacity in Self.opacities {
                for step in 0...Self.ageSteps {
                    let age: Double = Double(step) * 0.25
                    let share: Double = min(max(age / life, 0), 1)
                    let fade: Double = pow(1 - share, Self.curve)
                    let inline: Double = min(1, Self.ghostFloor + (1 - Self.ghostFloor) * fade * opacity)
                    let lifted: Double = Self.weight(age, life: life, opacity: opacity)
                    #expect(lifted.bitPattern == inline.bitPattern, "age \(age) life \(life) opacity \(opacity)")
                    compared += 1
                }
            }
        }
        #expect(compared == 2 * 3 * 121)
    }

    /// Non-increasing in age, exactly the floor from `life` on, 0.9025 at opacity 0.85 and 1 at 1 and 1.15 at age 0.
    @Test func weightFallsToTheFloorAndStays() {
        for life in Self.lives {
            for opacity in Self.opacities {
                var previous: Double = Self.weight(0, life: life, opacity: opacity)
                let first: Double = opacity < 1 ? 0.9025 : 1
                #expect(abs(previous - first) <= 1e-15, "life \(life) opacity \(opacity): \(previous) at age 0")
                for step in 1...Self.ageSteps {
                    let age: Double = Double(step) * 0.25
                    let value: Double = Self.weight(age, life: life, opacity: opacity)
                    #expect(value <= previous, "life \(life) opacity \(opacity): the weight grows at age \(age)")
                    if age >= life {
                        #expect(value == Self.ghostFloor, "life \(life) opacity \(opacity): \(value) at age \(age)")
                    } else {
                        #expect(value > Self.ghostFloor, "life \(life) opacity \(opacity): the floor at age \(age)")
                    }
                    previous = value
                }
            }
        }
    }

    /// An age, a life or a curve outside the shared fade's range gives the floor and nothing else.
    @Test func refusedFadesGiveTheFloor() {
        let refused: [(name: String, age: Double, life: Double, curve: Double)] = [
            (name: "age −1", age: -1, life: 8, curve: 1.5), (name: "age NaN", age: .nan, life: 8, curve: 1.5),
            (name: "age infinity", age: .infinity, life: 8, curve: 1.5), (name: "life 0", age: 0, life: 0, curve: 1.5),
            (name: "curve 0.4", age: 0, life: 8, curve: 0.4), (name: "curve 5", age: 0, life: 8, curve: 5),
        ]
        for item in refused {
            let value: Double = GhostTrail.weight(age: item.age, life: item.life, curve: item.curve,
                                                  ghostFloor: Self.ghostFloor, opacity: 1)
            #expect(value == Self.ghostFloor, "\(item.name): \(value)")
        }
        #expect(Self.weight(0, life: 8, opacity: 1) == 1, "an accepted fade at age 0 is not the floor")
    }

    /// Over 121 lower ticks and 19 presents inside each step: the two echoes around the present sum to 1, every other
    /// echo has presence 0; the past weight is 0 at the present and 1 one tick before it.
    @Test func presencesOfAStepSumToOne() {
        for lower in 0..<Self.ticks {
            for part in 1...19 {
                let share: Double = Double(part) / 20
                let present: Double = Double(lower) + share
                let below: Double = GhostTrail.presence(tick: lower, present: present)
                let above: Double = GhostTrail.presence(tick: lower + 1, present: present)
                #expect(abs(below - (1 - share)) <= 1e-12, "tick \(lower) at \(present): \(below)")
                #expect(abs(below + above - 1) <= 1e-12, "presents around \(present): \(below) and \(above)")
                #expect(GhostTrail.presence(tick: lower - 1, present: present) == 0, "one tick below \(present)")
                #expect(GhostTrail.presence(tick: lower + 2, present: present) == 0, "one tick above \(present)")
                #expect(abs(GhostTrail.past(tick: lower, present: present) - share) <= 1e-12, "past at \(present)")
            }
            let rest: Double = Double(lower)
            #expect(GhostTrail.presence(tick: lower, present: rest) == 1, "the present \(lower)")
            #expect(GhostTrail.past(tick: lower, present: rest) == 0, "the present \(lower) is not past")
            #expect(GhostTrail.past(tick: lower + 1, present: rest) == 0, "a tick ahead of \(lower) is not past")
            #expect(GhostTrail.past(tick: lower - 1, present: rest) == 1, "one tick before \(lower)")
            #expect(GhostTrail.past(tick: lower - 7, present: rest) == 1, "seven ticks before \(lower)")
        }
    }

    /// Every tick is found from its centre and both edges of its echo, for a rising and for a falling stack; the
    /// falling one bit-equal to floor((0.20 − z) ÷ 0.5 + 0.5).
    @Test func bandRuleFindsEveryTick() {
        for tick in 0..<Self.ticks {
            for offset in [-0.10, 0, 0.10] {
                let y: Double = 1.60 + 0.25 * Double(tick) + offset
                #expect(GhostTrail.tick(at: y, origin: 1.60, pitch: 0.25) == tick, "rising, tick \(tick) at \(y)")
            }
            for offset in [-0.12, 0, 0.12] {
                let z: Double = 0.20 - 0.5 * Double(tick) + offset
                let found: Int = GhostTrail.tick(at: z, origin: 0.20, pitch: -0.5)
                let inline: Double = ((0.20 - z) / 0.5 + 0.5).rounded(.down)
                #expect(found == tick, "falling, tick \(tick) at \(z)")
                #expect(Double(found) == inline, "falling, the inline form at \(z)")
            }
        }
    }

    /// A coordinate without a tick gives −1: not finite, outside Int32, or a pitch of 0.
    @Test func noTickForWildCoordinates() {
        let wild: [Double] = [.nan, .infinity, -.infinity, 1e300, -1e300]
        for coordinate in wild {
            #expect(GhostTrail.tick(at: coordinate, origin: 1.60, pitch: 0.25) == -1, "\(coordinate)")
        }
        #expect(GhostTrail.tick(at: 2, origin: 1.60, pitch: 0) == -1, "pitch 0 off the origin")
        #expect(GhostTrail.tick(at: 1.60, origin: 1.60, pitch: 0) == -1, "pitch 0 on the origin")
        #expect(GhostTrail.tick(at: 2.10, origin: 1.60, pitch: 0.25) == 2, "a plain coordinate has its tick")
    }
}
