// HueRingTests.swift — feature R03-G03-01 T-R03G0301-003 (FR-R03G0301-004, SC-R03G0301-007): the hue ring Z_12 and
// the six chord kinds.
import Testing
@testable import VisualCoreMath

@Suite struct HueStepTests {
    @Test func initAcceptsOnlyTheRing() {
        for value in 0...11 {
            #expect(HueStep(value)?.rawValue == value)
        }
        #expect(HueStep(-1) == nil)
        #expect(HueStep(12) == nil)
        #expect(HueStep.all.count == 12)
        #expect(HueStep.count == 12)
    }

    @Test func wrappingReducesAnyInteger() {
        #expect(HueStep(wrapping: -13).rawValue == 11)
        #expect(HueStep(wrapping: -1).rawValue == 11)
        #expect(HueStep(wrapping: 12).rawValue == 0)
        #expect(HueStep(wrapping: 25).rawValue == 1)
    }

    @Test func allPairsAddDifferAndMeasure() {
        for a in 0...11 {
            for b in 0...11 {
                let stepA: HueStep = HueStep(wrapping: a)
                let stepB: HueStep = HueStep(wrapping: b)
                #expect(stepA.adding(b).rawValue == (a + b) % 12)
                let d: Int = stepA.difference(to: stepB)
                #expect(d >= -5 && d <= 6)
                #expect(stepA.adding(d) == stepB)
                let distance: Int = stepA.distance(to: stepB)
                #expect(distance == (d < 0 ? -d : d))
                #expect(distance >= 0 && distance <= 6)
                #expect(distance == stepB.distance(to: stepA))
            }
        }
    }

    @Test func glyphsAndNamesAreDistinct() {
        var glyphs: Set<HueGlyph> = []
        var names: Set<String> = []
        var texts: Set<String> = []
        for step in HueStep.all {
            let glyph: HueGlyph = step.glyph
            #expect(glyph.shape == step.rawValue / 3)
            #expect(glyph.shape >= 0 && glyph.shape <= 3)
            #expect(glyph.marks == step.rawValue % 3 + 1)
            #expect(!step.name.isEmpty)
            #expect(!glyph.text.isEmpty)
            glyphs.insert(glyph)
            names.insert(step.name)
            texts.insert(glyph.text)
        }
        #expect(glyphs.count == 12)
        #expect(names.count == 12)
        #expect(texts.count == 12)
        #expect(HueStep(wrapping: 4).name == "hue 4 (triangle, two marks)")
    }
}

@Suite struct ChordKindTests {
    @Test func intervalsAreFixed() {
        #expect(ChordKind.allCases.count == 6)
        #expect(ChordKind.major.intervals == [0, 4, 7])
        #expect(ChordKind.minor.intervals == [0, 3, 7])
        #expect(ChordKind.diminished.intervals == [0, 3, 6])
        #expect(ChordKind.augmented.intervals == [0, 4, 8])
        #expect(ChordKind.suspended.intervals == [0, 5, 7])
        #expect(ChordKind.quartal.intervals == [0, 5, 10])
    }

    @Test func everyKindSoundsAtEveryRootInAnyOrder() {
        let orders: [[Int]] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
        for kind in ChordKind.allCases {
            for root in HueStep.all {
                let steps: [HueStep] = kind.steps(root: root)
                #expect(steps.count == 3)
                for order in orders {
                    let shuffled: [HueStep] = [steps[order[0]], steps[order[1]], steps[order[2]]]
                    let roots: [HueStep] = kind.roots(sounding: shuffled)
                    #expect(roots.contains(root))
                    #expect(roots == roots.sorted())
                    #expect(roots.count == (kind == .augmented ? 3 : 1))
                }
            }
        }
    }

    @Test func augmentedHasThreeRoots() {
        let steps: [HueStep] = ChordKind.augmented.steps(root: HueStep(wrapping: 1))
        let roots: [Int] = ChordKind.augmented.roots(sounding: steps).map(\.rawValue)
        #expect(roots == [1, 5, 9])
    }

    @Test func repeatsAndWrongSizesSoundNothing() {
        let c: HueStep = HueStep(wrapping: 0)
        let e: HueStep = HueStep(wrapping: 4)
        let g: HueStep = HueStep(wrapping: 7)
        let b: HueStep = HueStep(wrapping: 11)
        for kind in ChordKind.allCases {
            #expect(kind.roots(sounding: []).isEmpty)
            #expect(kind.roots(sounding: [c]).isEmpty)
            #expect(kind.roots(sounding: [c, e]).isEmpty)
            #expect(kind.roots(sounding: [c, c, g]).isEmpty)
            #expect(kind.roots(sounding: [c, e, e]).isEmpty)
            #expect(kind.roots(sounding: [c, c, c]).isEmpty)
            #expect(kind.roots(sounding: [c, e, g, b]).isEmpty)
            #expect(kind.roots(sounding: [c, e, g, c]).isEmpty)
        }
        #expect(ChordKind.major.roots(sounding: [g, c, e]) == [c])
    }
}
