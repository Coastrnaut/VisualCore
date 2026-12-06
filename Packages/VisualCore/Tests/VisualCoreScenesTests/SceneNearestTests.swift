// SceneNearestTests — feature R03-G07-06 T-R03G0706-003 (agent A) (research D8, lift L2; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The Double and `Vec3`
// forms: ties to the lower index, nil for an empty list or a non-finite query, non-finite entries skipped with the
// other indices kept; the spans form: 0 inside (ends included), the nearer end outside, ties lower, infinite ends;
// `radial`; and equality with Color Alchemy Spires' `slot(atWorldX:kinds:)` and Gradient Locksmith's
// `pin(nearest:level:)` loops (copied below over plain candidate lists, since VisualCore tests cannot import the
// games) on fixed grids. Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// Color Alchemy Spires' slot centre: (k − (kinds − 1) ÷ 2) · 0.90.
private func spiresSlotX(_ kind: Int, kinds: Int) -> Double {
    (Double(kind) - Double(kinds - 1) / 2) * 0.90
}

/// Color Alchemy Spires' `slot(atWorldX:kinds:)` body, copied.
private func spiresSlot(atWorldX x: Double, kinds: Int) -> Int {
    guard kinds > 1, x.isFinite else { return 0 }
    var best: Int = 0
    var bestDistance: Double = abs(x - spiresSlotX(0, kinds: kinds))
    for kind in 1..<kinds {
        let distance: Double = abs(x - spiresSlotX(kind, kinds: kinds))
        if distance < bestDistance {
            best = kind
            bestDistance = distance
        }
    }
    return best
}

/// Gradient Locksmith's `pin(nearest:level:)` body over plain centres (nil: a pin without a peg centre), copied.
private func locksmithPin(nearest point: Vec3, centres: [Vec3?]) -> Int? {
    guard point.isFinite else { return nil }
    var best: (pin: Int, distance: Double)? = nil
    for pin in centres.indices {
        guard let centre = centres[pin] else { continue }
        let offset: Vec3 = centre - point
        let distance: Double = offset.x * offset.x + offset.y * offset.y + offset.z * offset.z
        if let current = best, distance >= current.distance { continue }
        best = (pin, distance)
    }
    return best?.pin
}

@Suite struct SceneNearestTests {
    @Test func scalarNearestTiesLower() {
        let values: [Double] = [0, 1, 2]
        #expect(SceneNearest.index(of: 1.5, among: values) == 1)
        #expect(SceneNearest.index(of: 0.5, among: values) == 0)
        #expect(SceneNearest.index(of: 1.6, among: values) == 2)
        #expect(SceneNearest.index(of: -5, among: values) == 0)
        #expect(SceneNearest.index(of: 9, among: values) == 2)
        #expect(SceneNearest.index(of: 1, among: [1, 1, 1]) == 0)
    }

    @Test func scalarNilAndSkips() {
        #expect(SceneNearest.index(of: 1, among: []) == nil)
        #expect(SceneNearest.index(of: .nan, among: [0, 1]) == nil)
        #expect(SceneNearest.index(of: .infinity, among: [0, 1]) == nil)
        #expect(SceneNearest.index(of: -.infinity, among: [0, 1]) == nil)
        #expect(SceneNearest.index(of: 3, among: [.nan, 3, .infinity, 3]) == 1)
        #expect(SceneNearest.index(of: 0, among: [.nan, .infinity, 7]) == 2)
        #expect(SceneNearest.index(of: 0, among: [.nan, -.infinity]) == nil)
    }

    @Test func scalarEqualsSpiresSlot() {
        var checked: Int = 0
        for kinds in 2...7 {
            var centres: [Double] = []
            for kind in 0..<kinds { centres.append(spiresSlotX(kind, kinds: kinds)) }
            var xs: [Double] = []
            for step in -80...80 { xs.append(Double(step) * 0.05) }
            for kind in 0..<(kinds - 1) {
                let middle: Double = (centres[kind] + centres[kind + 1]) / 2
                xs += [middle, middle.nextDown, middle.nextUp]
            }
            for x in xs {
                #expect((SceneNearest.index(of: x, among: centres) ?? 0) == spiresSlot(atWorldX: x, kinds: kinds))
                checked += 1
            }
        }
        #expect(checked > 1_000)
    }

    @Test func pointNearestTiesLower() {
        let points: [Vec3] = [Vec3(0, 0, 0), Vec3(2, 0, 0), Vec3(0, 0, 2)]
        #expect(SceneNearest.index(of: Vec3(1, 0, 0), among: points) == 0)
        #expect(SceneNearest.index(of: Vec3(1.1, 0, 0), among: points) == 1)
        #expect(SceneNearest.index(of: Vec3(1, 0, 1), among: points) == 0)
        #expect(SceneNearest.index(of: Vec3(1, 0, 1.2), among: points) == 2)
        #expect(SceneNearest.index(of: Vec3(0, 5, 0), among: points) == 0)
    }

    @Test func pointNilAndSkips() {
        #expect(SceneNearest.index(of: Vec3(0, 0, 0), among: []) == nil)
        #expect(SceneNearest.index(of: Vec3(.nan, 0, 0), among: [Vec3(0, 0, 0)]) == nil)
        #expect(SceneNearest.index(of: Vec3(0, 0, .infinity), among: [Vec3(0, 0, 0)]) == nil)
        let points: [Vec3] = [Vec3(.nan, 0, 0), Vec3(5, 0, 0), Vec3(0, .infinity, 0), Vec3(4, 0, 0)]
        #expect(SceneNearest.index(of: Vec3(0, 0, 0), among: points) == 3)
        #expect(SceneNearest.index(of: Vec3(0, 0, 0), among: [Vec3(.nan, .nan, .nan)]) == nil)
    }

    @Test func pointEqualsLocksmithPin() {
        let centres: [Vec3?] = [Vec3(0.5, 0.18, 0), nil, Vec3(-0.5, 0.18, 0), Vec3(0, 0.18, 0.5), Vec3(0, 0.18, -0.5),
                                Vec3(0.5, 0.18, 0)]
        var points: [Vec3] = []
        for (index, centre) in centres.enumerated() {
            points.append(centre ?? Vec3(.nan, Double(index), 0))
        }
        var checked: Int = 0
        for i in -6...6 {
            for j in -3...3 {
                for k in -6...6 {
                    let point: Vec3 = Vec3(Double(i) * 0.125, Double(j) * 0.1, Double(k) * 0.125)
                    #expect(SceneNearest.index(of: point, among: points) == locksmithPin(nearest: point,
                                                                                         centres: centres))
                    checked += 1
                }
            }
        }
        #expect(checked == 1_183)
        #expect(SceneNearest.index(of: Vec3(.nan, 0, 0), among: points) == locksmithPin(nearest: Vec3(.nan, 0, 0),
                                                                                         centres: centres))
    }

    @Test func spansInsideOutsideAndTies() {
        let spans: [ClosedRange<Double>] = [0...1, 2...3, 5...5]
        #expect(SceneNearest.index(of: 0.5, spans: spans) == 0)
        #expect(SceneNearest.index(of: 0, spans: spans) == 0)
        #expect(SceneNearest.index(of: 1, spans: spans) == 0)
        #expect(SceneNearest.index(of: 2, spans: spans) == 1)
        #expect(SceneNearest.index(of: 3, spans: spans) == 1)
        #expect(SceneNearest.index(of: 5, spans: spans) == 2)
        #expect(SceneNearest.index(of: 1.5, spans: spans) == 0)
        #expect(SceneNearest.index(of: 1.6, spans: spans) == 1)
        #expect(SceneNearest.index(of: 4, spans: spans) == 1)
        #expect(SceneNearest.index(of: 4.25, spans: spans) == 2)
        #expect(SceneNearest.index(of: -1, spans: spans) == 0)
        #expect(SceneNearest.index(of: 40, spans: spans) == 2)
        #expect(SceneNearest.index(of: 1.5, spans: [0...2, 1...3]) == 0)
        #expect(SceneNearest.index(of: 2.5, spans: [0...2, 1...3]) == 1)
    }

    @Test func spansNilAndInfiniteEnds() {
        #expect(SceneNearest.index(of: 1, spans: []) == nil)
        #expect(SceneNearest.index(of: .nan, spans: [0...1]) == nil)
        #expect(SceneNearest.index(of: .infinity, spans: [0...1]) == nil)
        let open: [ClosedRange<Double>] = [-Double.infinity...0, 1...Double.infinity]
        #expect(SceneNearest.index(of: -100, spans: open) == 0)
        #expect(SceneNearest.index(of: 100, spans: open) == 1)
        #expect(SceneNearest.index(of: 0.5, spans: open) == 0)
        #expect(SceneNearest.index(of: 0.75, spans: open) == 1)
    }

    @Test func radialIsTheDistanceFromTheYAxis() {
        #expect(SceneNearest.radial(Vec3(3, 7, 4)) == 5)
        #expect(SceneNearest.radial(Vec3(-3, -7, -4)) == 5)
        #expect(SceneNearest.radial(Vec3(0, -2, 0)) == 0)
        #expect(SceneNearest.radial(Vec3(0.6, 100, 0.8)) == (0.6 * 0.6 + 0.8 * 0.8).squareRoot())
        #expect(SceneNearest.radial(Vec3(.nan, 0, 0)).isNaN)
    }
}
