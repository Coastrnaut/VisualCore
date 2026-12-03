// HarmonicHelixCluesTests — feature R03-G01-07 T-R03G0107-012 and T-R03G0107-016 (agent B) (FR-R03G0107-008, 010,
// 012; SC-R03G0107-005, 006; US4, US5; clarifications 1, 3, 4; research D2, D3, D8; data-model §HelixClueSet,
// §HelixComfort, §HelixCelebration; contracts/guide.md). The colour-independent clues, the comfort resolution and the
// calm celebration of Harmonic Helix:
// - the clue set: spiral 0 circle solid "circles", 1 triangle stripes "triangles", 2 diamond dots "diamonds"; the
//   three pairs differ and their coverage maps differ; `clue(spiral: 3)` is nil; darkening 0.45, antialias 0.08, the
//   fallback luminances 0.12, 0.30, 0.55 and the cell 2 × the tube radius on hh-001, hh-041 and hh-061;
// - the CPU twin with a clue equals `encode(clamp(c · (1 − 0.45 · coverage)))` with the coverage of
//   `SurfaceClue.coverage` (c recovered from the clue-less shading where it is not clamped), equals the R03-G01-06
//   shading bit for bit where the coverage is 0, and `clue: nil` equals it everywhere;
// - comfort: every settings choice × system flag × shell choice resolves as data-model §HelixComfort, with the camera
//   cut, no spin interpolation and the cue substitutions of US5 (flashBudget → outlinedCounter(1.0), shakeDial → none);
// - the celebration curves of research D8, and the reduced curve sampled at 60 Hz for 2 s through
//   `FlashLimiterModel(limitPerSecond: 0.3)` is never clipped (|displayed − measured| ≤ 1e-9, SC-006), while the
//   normal pulse is (the check can fail).
// Assumption: `HelixSystemFlags` has the memberwise initialiser in the data-model order (differentiateWithoutColor,
// reduceMotion, reduceFlashing, colorVisionStandard).
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreParameters
import VisualCoreEffectsGraph
import VisualCoreExperience
import HarmonicHelixCore
@testable import HarmonicHelixScene

@Suite struct HarmonicHelixCluesTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The expected (shape, pattern, name) per spiral index (data-model §HelixClueSet).
    static let expectedClues: [(ClueShape, CluePattern, String)] = [
        (.circle, .solid, "circles"), (.triangle, .stripes, "triangles"), (.diamond, .dots, "diamonds"),
    ]
    /// Surface normals of the twin sweep: each axis dominant, both signs.
    static let normals: [SIMD3<Double>] = [
        SIMD3<Double>(1, 0.2, 0.1), SIMD3<Double>(0.1, 1, 0.3), SIMD3<Double>(0.2, 0.1, 1),
        SIMD3<Double>(-1, 0.3, 0.2), SIMD3<Double>(0.3, -1, 0.1), SIMD3<Double>(0.1, 0.2, -1),
    ]
    /// The view direction of the twin sweep.
    static let toViewer: SIMD3<Double> = SIMD3<Double>(0.3, -0.4, 0.87)
    /// Lattice points per axis across one clue cell.
    static let lattice: Int = 8
    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<HelixCurriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<HelixCurriculum, HelixCurriculumError> {
        do {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The level `id` of the catalog.
    static func level(_ id: String) throws -> HarmonicHelixLevel {
        let curriculum: HelixCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry.level }
        throw TestError.missing("level \(id)")
    }

    /// The exact piecewise sRGB decode of one channel.
    static func decode(_ x: Double) -> Double {
        x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
    }

    /// The resolution of a choice against a system flag: on → true, off → false, system → the flag.
    static func resolve(_ choice: Choice, _ flag: Bool) -> Bool {
        switch choice {
        case .on: return true
        case .off: return false
        case .system: return flag
        }
    }

    /// The flash-limiter proxy of a glow factor (research D8): (factor − 1) / 0.6 · 0.25.
    static func measured(_ factor: Double) -> Double {
        (factor - 1) / 0.6 * 0.25
    }

    // MARK: Clue set (FR-R03G0107-008)

    @Test func clueSetPairsDifferAndConstantsHold() throws {
        var pairs: Set<Int> = []
        for spiral in 0..<3 {
            let clue: HelixClue = try #require(HelixClueSet.clue(spiral: spiral))
            let expected: (ClueShape, CluePattern, String) = Self.expectedClues[spiral]
            #expect(clue.shape == expected.0, "spiral \(spiral) shape")
            #expect(clue.pattern == expected.1, "spiral \(spiral) pattern")
            #expect(clue.name == expected.2, "spiral \(spiral) name")
            pairs.insert(clue.shape.rawValue * 16 + clue.pattern.rawValue)
        }
        #expect(pairs.count == 3, "the three clue pairs differ")
        #expect(HelixClueSet.clue(spiral: 3) == nil)
        #expect(HelixClueSet.darkening == 0.45)
        #expect(HelixClueSet.antialias == 0.08)
        let luminances: [Double] = [0.12, 0.30, 0.55]
        for spiral in 0..<3 {
            #expect(HelixClueSet.fallbackLuminance(spiral: spiral) == luminances[spiral], "fallback \(spiral)")
        }
        for id in ["hh-001", "hh-041", "hh-061"] {
            let cell: Double = HelixClueSet.cell(for: try Self.level(id))
            #expect(cell == 2 * HarmonicHelixSceneCompiler.spiralRadius, "\(id) cell")
        }
    }

    @Test func clueCoverageMapsDiffer() throws {
        let size: Int = 32
        var maps: [[Double]] = []
        for spiral in 0..<3 {
            let clue: HelixClue = try #require(HelixClueSet.clue(spiral: spiral))
            var map: [Double] = []
            for j in 0..<size {
                for i in 0..<size {
                    let position: SIMD3<Double> = SIMD3<Double>((Double(i) + 0.5) / Double(size),
                                                                (Double(j) + 0.5) / Double(size), 0)
                    map.append(SurfaceClue.coverage(position: position, normal: SIMD3<Double>(0, 0, 1), cell: 1,
                                                    shape: clue.shape, pattern: clue.pattern,
                                                    antialias: HelixClueSet.antialias))
                }
            }
            maps.append(map)
        }
        for a in 0..<3 {
            for b in (a + 1)..<3 {
                var difference: Double = 0
                for index in 0..<maps[a].count { difference += abs(maps[a][index] - maps[b][index]) }
                #expect(difference > 10, "clues \(a) and \(b) differ in greyscale (\(difference))")
            }
        }
    }

    // MARK: CPU twin (research D2, SC-R03G0107-005)

    @Test func twinDarkensByCoverageAndEqualsTheR0306ShadingWhereUncovered() throws {
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let cell: Double = HelixClueSet.cell(for: try Self.level("hh-061"))
        let offset: SIMD3<Double> = SIMD3<Double>(0.013, 0.007, 0.011)
        var compared: Int = 0
        var uncovered: Int = 0
        var fullyCovered: Int = 0
        var maxError: Double = 0
        var nilMismatches: Int = 0
        var uncoveredMismatches: Int = 0
        for spiral in 0..<3 {
            let clue: HelixClue = try #require(HelixClueSet.clue(spiral: spiral))
            let parts: [(HelixPartClass, SIMD3<Double>)] = [
                (.spiral, HelixColorRole.spiral(spiral).linear), (.ring, HelixColorRole.ring.linear),
            ]
            for (partClass, role) in parts {
                for normal in Self.normals {
                    for k in 0..<Self.lattice {
                        for j in 0..<Self.lattice {
                            for i in 0..<Self.lattice {
                                let unit: SIMD3<Double> = SIMD3<Double>(Double(i), Double(j), Double(k))
                                let position: SIMD3<Double> = unit * (cell / Double(Self.lattice)) + offset
                                let plain: SIMD3<Double> = HelixShading.shade(
                                    partClass, role: role, normal: normal, toViewer: Self.toViewer, look: look,
                                    highlight: 1)
                                let none: SIMD3<Double> = HelixShading.shade(
                                    partClass, role: role, normal: normal, toViewer: Self.toViewer, look: look,
                                    highlight: 1, clue: nil, position: position, cell: cell)
                                if none != plain { nilMismatches += 1 }
                                let clued: SIMD3<Double> = HelixShading.shade(
                                    partClass, role: role, normal: normal, toViewer: Self.toViewer, look: look,
                                    highlight: 1, clue: clue, position: position, cell: cell)
                                let coverage: Double = SurfaceClue.coverage(
                                    position: position, normal: normal, cell: cell, shape: clue.shape,
                                    pattern: clue.pattern, antialias: HelixClueSet.antialias)
                                if coverage == 0 {
                                    uncovered += 1
                                    if clued != plain { uncoveredMismatches += 1 }
                                    continue
                                }
                                if coverage > 0.999 { fullyCovered += 1 }
                                // c is recoverable only where the clue-less shading was not clamped.
                                if plain.max() >= 1 - 1e-9 || plain.min() <= 0 { continue }
                                let factor: Double = 1 - HelixClueSet.darkening * coverage
                                for channel in 0..<3 {
                                    let linear: Double = Self.decode(plain[channel]) * factor
                                    let expected: Double = HelixShading.encode(min(max(linear, 0), 1))
                                    maxError = max(maxError, abs(clued[channel] - expected))
                                }
                                compared += 1
                            }
                        }
                    }
                }
            }
        }
        print("PROBE clue-twin compared=\(compared) uncovered=\(uncovered) covered=\(fullyCovered) max=\(maxError)")
        #expect(nilMismatches == 0, "clue nil equals the R03-G01-06 shading bit for bit")
        #expect(uncoveredMismatches == 0, "coverage 0 equals the R03-G01-06 shading bit for bit")
        #expect(compared > 100, "enough unclamped covered samples")
        #expect(uncovered > 100, "enough uncovered samples")
        #expect(fullyCovered > 0, "some samples fully covered")
        #expect(maxError <= 1e-9, "darkening is 0.45 × coverage on the linear colour")
    }

    // MARK: Comfort (data-model §HelixComfort, FR-R03G0107-010)

    @Test func comfortResolvesEveryChoiceAndFlag() {
        #expect(HelixGuideSettings.standard.tutorial == true)
        #expect(HelixGuideSettings.standard.clues == .system)
        let bools: [Bool] = [false, true]
        let choices: [Choice] = [.system, .on, .off]
        var cases: Int = 0
        for tutorial in bools {
            for clues in choices {
                var settings: HelixGuideSettings = HelixGuideSettings.standard
                settings.tutorial = tutorial
                settings.clues = clues
                for flashing in choices {
                    for motion in choices {
                        for dwc in bools {
                            for standardVision in bools {
                                for systemFlashing in bools {
                                    for systemMotion in bools {
                                        let system: HelixSystemFlags = HelixSystemFlags(
                                            differentiateWithoutColor: dwc, reduceMotion: systemMotion,
                                            reduceFlashing: systemFlashing, colorVisionStandard: standardVision)
                                        let comfort: HelixComfort = HelixComfort(
                                            settings: settings, shellReduceFlashing: flashing,
                                            shellReduceMotion: motion, system: system)
                                        Self.check(comfort, settings: settings, flashing: flashing, motion: motion,
                                                   system: (dwc, standardVision, systemFlashing, systemMotion))
                                        cases += 1
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        #expect(cases == 2 * 3 * 3 * 3 * 16)
    }

    /// Checks one comfort resolution; `system` is (differentiateWithoutColor, colorVisionStandard, reduceFlashing,
    /// reduceMotion).
    static func check(_ comfort: HelixComfort, settings: HelixGuideSettings, flashing: Choice, motion: Choice,
                      system: (Bool, Bool, Bool, Bool)) {
        let clues: Bool = resolve(settings.clues, system.0 || !system.1)
        let reduceFlashing: Bool = resolve(flashing, system.2)
        let reduceMotion: Bool = resolve(motion, system.3)
        #expect(comfort.tutorial == settings.tutorial)
        #expect(comfort.clues == clues, "clues \(settings.clues) \(system)")
        #expect(comfort.reduceFlashing == reduceFlashing, "flashing \(flashing) \(system)")
        #expect(comfort.reduceMotion == reduceMotion, "motion \(motion) \(system)")
        let camera: HelixCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera)
        #expect(comfort.spinInterpolation == !reduceMotion)
        let shake: HelixCuePresentation = reduceMotion ? HelixCuePresentation.none : .shake(0.25)
        let budget: HelixCuePresentation = reduceFlashing ? .outlinedCounter(1.0) : .pulse
        #expect(HelixCelebration.cue(.shakeDial, comfort: comfort) == shake, "shakeDial motion \(reduceMotion)")
        #expect(HelixCelebration.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(reduceFlashing)")
        #expect(HelixCelebration.cue(RejectCue.none, comfort: comfort) == HelixCuePresentation.none)
    }

    @Test func guideSettingsRoundTrip() throws {
        var settings: HelixGuideSettings = HelixGuideSettings.standard
        settings.tutorial = false
        settings.clues = .on
        let data: Data = try JSONEncoder().encode(settings)
        let back: HelixGuideSettings = try JSONDecoder().decode(HelixGuideSettings.self, from: data)
        #expect(back == settings)
        #expect(back != HelixGuideSettings.standard)
    }

    // MARK: Celebration curves (research D8)

    @Test func celebrationCurvesFollowResearchD8() {
        #expect(abs(HelixCelebration.glowFactor(t: 0, reduced: false) - 1) <= 1e-12)
        #expect(abs(HelixCelebration.glowFactor(t: 0.15, reduced: false) - 1.6) <= 1e-12)
        #expect(abs(HelixCelebration.glowFactor(t: 0.6, reduced: false) - 1) <= 1e-12)
        #expect(abs(HelixCelebration.glowFactor(t: 2, reduced: false) - 1) <= 1e-12)
        var previous: Double = HelixCelebration.glowFactor(t: 0, reduced: false)
        for index in 1...60 {
            let t: Double = Double(index) * 0.01
            let factor: Double = HelixCelebration.glowFactor(t: t, reduced: false)
            #expect(factor >= 1 - 1e-12 && factor <= 1.6 + 1e-12, "normal at \(t)")
            if t <= 0.15 + 1e-9 {
                #expect(factor >= previous - 1e-12, "rising at \(t)")
            } else {
                #expect(factor <= previous + 1e-12, "falling at \(t)")
            }
            previous = factor
        }
        let reduced: [(Double, Double)] = [(0, 1), (0.25, 1.0625), (0.5, 1.125), (1, 1.25), (1.5, 1.25), (30, 1.25)]
        for (t, expected) in reduced {
            #expect(abs(HelixCelebration.glowFactor(t: t, reduced: true) - expected) <= 1e-12, "reduced at \(t)")
        }
        let invalid: [Double] = [-0.5, -.infinity, .infinity, .nan]
        for t in invalid {
            #expect(HelixCelebration.glowFactor(t: t, reduced: true) == 1, "reduced at \(t)")
            #expect(HelixCelebration.glowFactor(t: t, reduced: false) == 1, "normal at \(t)")
        }
    }

    // MARK: Flash limiter trace (T-R03G0107-016, SC-R03G0107-006)

    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        var limiter: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var maxDifference: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(HelixCelebration.glowFactor(t: t, reduced: true))
            let step: (displayed: Double, gain: Double, bias: Double) = limiter.step(measured: measured,
                                                                                      dt: Self.frame)
            maxDifference = max(maxDifference, abs(step.displayed - measured))
            #expect(abs(step.displayed - measured) <= 1e-9, "frame \(index) clipped")
        }
        print("PROBE flash-trace reduced frames=121 maxDifference=\(maxDifference)")
        // The normal pulse rises faster than 0.3 per second, so the same limiter clips it: the check can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(HelixCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured, dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }

    @Test func reduceMotionAndFlashingSubstitutions() {
        let calm: HelixComfort = HelixComfort(
            settings: HelixGuideSettings.standard, shellReduceFlashing: .on, shellReduceMotion: .on,
            system: HelixSystemFlags(differentiateWithoutColor: false, reduceMotion: false, reduceFlashing: false,
                                     colorVisionStandard: true))
        #expect(calm.reduceFlashing && calm.reduceMotion)
        #expect(HelixCelebration.cue(.flashBudget, comfort: calm) == .outlinedCounter(1.0))
        #expect(HelixCelebration.cue(.shakeDial, comfort: calm) == HelixCuePresentation.none)
        #expect(calm.cameraTransition == .cut)
        #expect(!calm.spinInterpolation)
        let lively: HelixComfort = HelixComfort(
            settings: HelixGuideSettings.standard, shellReduceFlashing: .off, shellReduceMotion: .off,
            system: HelixSystemFlags(differentiateWithoutColor: false, reduceMotion: true, reduceFlashing: true,
                                     colorVisionStandard: true))
        #expect(!lively.reduceFlashing && !lively.reduceMotion)
        #expect(HelixCelebration.cue(.flashBudget, comfort: lively) == .pulse)
        #expect(HelixCelebration.cue(.shakeDial, comfort: lively) == .shake(0.25))
        #expect(lively.cameraTransition == .glide(0.35))
        #expect(lively.spinInterpolation)
        #expect(!lively.clues, "clues follow the system: off with standard vision and no Differentiate Without Color")
    }
}
