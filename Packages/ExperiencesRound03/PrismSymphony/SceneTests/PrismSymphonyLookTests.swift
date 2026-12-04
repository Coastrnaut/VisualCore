// PrismSymphonyLookTests — feature R03-G03-05 T-R03G0305-012, 016, 018, 020 and 023 (agent E) (FR-R03G0305-001 …
// 005, 007 … 009, 012; SC-R03G0305-003, 004, 006, 007; spec US1 … US5, edge cases; data-model.md; research D5 … D8;
// contracts/look.md). Checked: the colour roles' linear values (equal to `PrismSymphonyGeometryDrawing.color(_:)`);
// the CPU shading twin over a 32 × 32 grid of normal and view angles in the key light's plane (finite, 0 … 1 for every
// class, tier, beat and hue step; prism (with rim), link and unsounded-ring linear luminance ≤ 0.25 on every tier;
// tier-0 sRGB-encoded peaks voice ≥ 0.75 at the wave crest for every hue step and sounded ring ≥ 0.6 for every major
// chord; the prism rim (normal ⟂ view) brighter than the face-on centre; iridescence changing the prism colour with
// the view angle on tiers 0 … 2 and absent on tier 3; a back-facing light keeping an ambient term > 0; zero vectors
// giving no NaN; an unsounded ring ignoring its chord colour); the hue colouring of the voice tubes over the 200
// curriculum scenes (100 levels × start and target, tier 0) against sections derived here from the level and
// `PrismSceneLayout` (below); the ring states against `PrismSymphonyField.judge` over the same 200 settings and the
// chord colour against an OKLab mean computed here; every glowing tier's graph validated at 1,290 × 2,796 and
// 2,048 × 2,732 within the default quota, Reduce Flashing halving the intensity and appending the flash limit, no
// graph on tier 3, and the twin's voice gain equal to the spec formula (affine fit, below) with the per-frame bound
// voiceCore · 2π (waveAmplitude + rhythmAmplitude) ÷ beatPeriod; the look digest pinned (`PROBE look-digest <hex>`;
// fails while the constant is "RECORD"), `tier(4)` and seven invalid settings refused with their exact errors and
// "r3-g03.look"; the governor's levels are tiers and a slow trace from tier 0 reaches tier 1 at frame 30.
// Explicit types, plain loops, no randomness, no time assertion, no rendering.
//
// Luminance conventions (as Ripple Clockwork, R03-G02-05): the caps (0.25) are applied in linear light before the
// encode, so they are measured on `PrismShading.linearColor`; the emitter peaks are targets of the sRGB-encoded colour
// (what the 8-bit scene target holds), so they are measured as Rec. 709 luminance of the encoded channels of
// `PrismShading.shade`.
//
// Expected hue sections (T-R03G0305-016), derived here without `PrismHueColoring` (research D6, spec edge cases):
// the transfers δ_p = allowed[index mod n] and the hues h(v, 0) = source, h(v, k) = h(v, k − 1) + δ (mod 12) are
// recomputed from the level and the setting (and cross-checked against `PrismSymphonyField.hues`); voice v's prisms
// sit at x_1 < … < x_m = `PrismSceneLayout.centres[v][k − 1].x`; the cross-over of prism k spans
// [x_k − w_k ÷ 2, x_k + w_k ÷ 2] with w_k = min(crossOver, x_k − x_{k−1}, x_{k+1} − x_k) (the neighbours that exist),
// so two cross-overs at most touch; inside it f = (x − (x_k − w_k ÷ 2)) ÷ w_k and step = h(v, k − 1) + f · d_k with
// d_k = δ if δ ≤ 6 else δ − 12 (δ = (h(v, k) − h(v, k − 1)) mod 12, so a transfer of 6 turns forward); outside every
// cross-over step = h(v, k) with k the number of prisms left of the vertex. The vertex's x is its mesh position x.
// A voice tube carries uv.x = step ÷ 12 with the step reduced mod 12, so uv.x · 12 is compared cyclically (mod 12).
// A voice whose path crosses no prism cannot occur in a valid level (paths are 1 … 12 prisms long); its "one hue"
// rule is the section rule with m = 0, which every section interior of the sweep exercises.
//
// Gain formula (T-R03G0305-020, spec §Wave and rhythm): g(x, b) = voiceCore · (1 + waveAmplitude · sin(2π (x ÷
// waveLength − b ÷ P)) + rhythmAmplitude · sin(2π b ÷ P)). The twin's voice colour before the encode is taken to be
// affine in the gain at fixed geometry and hue (lit base + gain · emission, no cap on the voice class): per
// unsaturated channel the two coefficients are fitted at beats 0 and 30, and beats 60 and 90 (and every other beat of
// the period) must equal the fit within 1e-9; the per-frame change is then bounded by |emission| · the formula bound.
//
// API assumptions beyond contracts/look.md and data-model.md (the lead aligns names with agent D's draft; every call
// of an assumed initializer or seam goes through one helper below):
// - `PrismLook(tier:light:rimPower:rimIntensity:voiceCore:ringCore:prismRim:iridescence:filmThicknessNm:filmIndex:
//   waveLength:waveAmplitude:rhythmAmplitude:beatPeriod:crossOver:glow:) throws(PrismLookError)` (data-model order)
//   and the raw-light twin `PrismLook(tier:keyLight:keyIntensity:ambientSky:ambientGround:specularPower:
//   specularIntensity:` + the same tail `)`, as Ripple's `ClockLook`; order: tier, light (`.light`), non-finite,
//   ranges in declaration order, then the sum rule `.range(field: "waveAmplitude+rhythmAmplitude", value: sum)`.
// - `PrismLook.glow(threshold:knee:intensity:radius:quality:) throws(PrismLookError) -> GlowSetting`: the shared
//   `GlowSetting` checked against `softStartAbove: PrismLook.partLuminanceCap` with a `GlowSettingError.range(field:
//   f, value:)` mapped to `PrismLookError.range(field: "glow." + f, value:)`.
// - `PrismLookError.reasonCode` is a `String` property; `PrismPartClass` has `Int` raw values 0 … 3.
// - `PrismRingStates(level:settings:wheel:)` may throw (called with `try`; if it does not, the `try` only warns).
// - Unsounded rings: `chord[j]` is accepted as either the constant grey or the OKLab mean (data-model leaves it open);
//   the shading of an unsounded ring must not depend on the chord passed. A sounded chord is accepted unclamped or
//   clamped to 0 … 1 (the mean of three in-gamut colours may leave the gamut by rounding).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreParameters
import PrismSymphonyCore
@testable import PrismSymphonyScene

@Suite struct PrismSymphonyLookTests {
    typealias LookError = PrismLookError
    typealias Level = PrismSymphonyLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias Entry = PrismCurriculumEntry

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g03.look"
    /// The pinned digest of `PrismLookTable.standard` (T-R03G0305-024 pins it after two agreeing host runs).
    static let pinnedDigest: String = "68acff7e177c11dd84a56ed43ddebe184d7f9c50e61e0fcb5931e58f691c4da5"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 32
    /// Every part class.
    static let classes: [PrismPartClass] = [.voice, .prism, .ring, .link]
    /// The luminance cap of prisms, links and unsounded rings.
    static let partCap: Double = 0.25
    /// The hue colouring tolerance of SC-R03G0305-003, in hue steps.
    static let stepTolerance: Double = 1e-9
    /// The chord colour tolerance of T-R03G0305-018.
    static let chordTolerance: Double = 1e-12
    /// The catalog indices of the still levels ps-001, ps-021, ps-041, ps-061 and ps-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The beats of the formula check.
    static let formulaBeats: [Int] = [0, 30, 60, 90]
    /// The wave and rhythm amplitudes of tiers 0 … 3 (data-model.md).
    static let waveAmplitudes: [Double] = [0.35, 0.35, 0.30, 0]
    static let rhythmAmplitudes: [Double] = [0.15, 0.15, 0.10, 0.10]
    /// The glow intensities, radii and qualities of tiers 0 … 2 (data-model.md).
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]

    // MARK: Helpers — colour

    /// The linear role colour a part class is shaded with (voices use voice A's role; their hue comes from uv.x).
    static func role(of partClass: PrismPartClass) -> SIMD3<Double> {
        switch partClass {
        case .voice: return PrismColorRole.voiceA.linear
        case .prism: return PrismColorRole.prism.linear
        case .ring: return PrismColorRole.ring.linear
        case .link: return PrismColorRole.link.linear
        }
    }

    /// The twin's sRGB colour of one class (the only call of `PrismShading.shade`).
    static func shade(_ partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook,
                      uvx: Double = 0, x: Double = 0, beat: Int = 0, sounded: Bool = false,
                      chord: SIMD3<Double> = SIMD3<Double>(0, 0, 0)) -> SIMD3<Double> {
        PrismShading.shade(partClass, role: role(of: partClass), normal: normal, toViewer: toViewer, look: look,
                           uvx: uvx, x: x, beat: beat, sounded: sounded, chord: chord)
    }

    /// The twin's linear colour of one class before the encode (the only call of `PrismShading.linearColor`).
    static func linear(_ partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook,
                       uvx: Double = 0, x: Double = 0, beat: Int = 0, sounded: Bool = false,
                       chord: SIMD3<Double> = SIMD3<Double>(0, 0, 0)) -> SIMD3<Double> {
        PrismShading.linearColor(partClass, role: role(of: partClass), normal: normal, toViewer: toViewer, look: look,
                                 uvx: uvx, x: x, beat: beat, sounded: sounded, chord: chord)
    }

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
    }

    /// Rec. 709 luminance of the sRGB-encoded channels themselves (the peak measure).
    static func encodedLuminance(_ encoded: SIMD3<Double>) -> Double {
        0.2126 * encoded.x + 0.7152 * encoded.y + 0.0722 * encoded.z
    }

    /// True when every channel is finite and within 0 … 1.
    static func inUnitRange(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite && c.x >= 0 && c.x <= 1 && c.y >= 0 && c.y <= 1
            && c.z >= 0 && c.z <= 1
    }

    /// True when every channel is finite.
    static func isFinite(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite
    }

    /// The largest absolute channel difference of two colours.
    static func maxDifference(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        max(abs(a.x - b.x), max(abs(a.y - b.y), abs(a.z - b.z)))
    }

    /// The unit vector of `v`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let length: Double = (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot()
        return v / length
    }

    /// The cross product a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        normalized(cross(l, SIMD3<Double>(0, 1, 0)))
    }

    /// The direction at angle `angle` from `l` towards `p`.
    static func inPlane(_ l: SIMD3<Double>, _ p: SIMD3<Double>, angle: Double) -> SIMD3<Double> {
        l * cos(angle) + p * sin(angle)
    }

    /// The angle of grid index `i`: π/2 · i / 31.
    static func gridAngle(_ i: Int) -> Double {
        Double.pi / 2 * Double(i) / Double(gridSize - 1)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws -> PrismLook {
        try PrismLookTable.standard.tier(tier)
    }

    /// The hue-wheel colour of a (fractional) step on the shared Z₁₂ wheel.
    static func wheel(_ step: Double) -> SIMD3<Double> {
        HueWheel.z12.linear(step: step)
    }

    /// The OKLab mean of the wheel colours of `steps`, back in linear light (computed independently of the scene).
    static func chordMean(_ steps: [Int]) -> SIMD3<Double> {
        var sum: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        for step in steps {
            sum += PerceptualColor.oklab(fromLinear: wheel(Double(step)))
        }
        return PerceptualColor.linear(fromOklab: sum / Double(steps.count))
    }

    /// `c` with every channel clamped to 0 … 1.
    static func clamped(_ c: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(min(max(c.x, 0), 1), min(max(c.y, 0), 1), min(max(c.z, 0), 1))
    }

    /// The spec's gain formula, computed independently (spec §Wave and rhythm).
    static func gainFormula(_ look: PrismLook, x: Double, beat: Int) -> Double {
        let period: Double = Double(look.beatPeriod)
        let b: Double = Double(beat)
        let wave: Double = look.waveAmplitude * sin(2 * Double.pi * (x / look.waveLength - b / period))
        let rhythm: Double = look.rhythmAmplitude * sin(2 * Double.pi * b / period)
        return look.voiceCore * (1 + wave + rhythm)
    }

    /// The spec's per-frame gain bound: voiceCore · 2π (waveAmplitude + rhythmAmplitude) ÷ beatPeriod.
    static func gainBound(_ look: PrismLook) -> Double {
        look.voiceCore * 2 * Double.pi * (look.waveAmplitude + look.rhythmAmplitude) / Double(look.beatPeriod)
    }

    // MARK: Helpers — refusals

    /// The tier-0 glow of data-model.md with optional changes (the only call of the glow helper).
    static func makeGlow(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                         quality: Int = 0) throws(LookError) -> GlowSetting {
        try PrismLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                               quality: quality)
    }

    /// The tier-0 look of data-model.md from raw light values with fields changed (the only call of that initializer).
    static func makeLook(tier: Int = 0, keyIntensity: Double = 0.9, rimPower: Double = 2.5,
                         waveAmplitude: Double = 0.35, rhythmAmplitude: Double = 0.15, beatPeriod: Int = 120,
                         crossOver: Double = 0.3, glow: GlowSetting?) throws(LookError) -> PrismLook {
        try PrismLook(tier: tier, keyLight: normalized(SIMD3<Double>(0.35, -0.45, 0.82)), keyIntensity: keyIntensity,
                      ambientSky: SIMD3<Double>(0.10, 0.11, 0.14), ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                      specularPower: 48, specularIntensity: 0.35, rimPower: rimPower, rimIntensity: 0.6,
                      voiceCore: 0.9, ringCore: 0.7, prismRim: 0.25, iridescence: true, filmThicknessNm: 420,
                      filmIndex: 1.45, waveLength: 2.4, waveAmplitude: waveAmplitude,
                      rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod, crossOver: crossOver, glow: glow)
    }

    /// `look` with only `iridescence` changed (the only call of the `light:` initializer).
    static func copy(_ look: PrismLook, iridescence: Bool) throws(LookError) -> PrismLook {
        try PrismLook(tier: look.tier, light: look.light, rimPower: look.rimPower, rimIntensity: look.rimIntensity,
                      voiceCore: look.voiceCore, ringCore: look.ringCore, prismRim: look.prismRim,
                      iridescence: iridescence, filmThicknessNm: look.filmThicknessNm, filmIndex: look.filmIndex,
                      waveLength: look.waveLength, waveAmplitude: look.waveAmplitude,
                      rhythmAmplitude: look.rhythmAmplitude, beatPeriod: look.beatPeriod, crossOver: look.crossOver,
                      glow: look.glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, keyIntensity: Double = 0.9, rimPower: Double = 2.5,
                            waveAmplitude: Double = 0.35, rhythmAmplitude: Double = 0.15, beatPeriod: Int = 120,
                            crossOver: Double = 0.3) -> LookError? {
        do {
            let glow: GlowSetting = try makeGlow()
            _ = try makeLook(tier: tier, keyIntensity: keyIntensity, rimPower: rimPower, waveAmplitude: waveAmplitude,
                             rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod, crossOver: crossOver,
                             glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `glow` with the given changes, or nil when it succeeds.
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0) -> LookError? {
        do {
            _ = try makeGlow(threshold: threshold, knee: knee, intensity: intensity)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `PrismLookTable.standard.tier(_:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try PrismLookTable.standard.tier(tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog, hues and layout

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> PrismCurriculum {
        try loaded.get()
    }

    /// The hue table of `settings`, recomputed here: per voice, h(v, 0) = source and h(v, k) = h(v, k − 1) + δ of
    /// the k-th prism of the path (mod 12), δ_p = allowed[index mod n] (the start for a missing index).
    static func hueTable(_ level: Level, _ settings: PrismSettings) -> [[Int]] {
        var transfers: [Int] = []
        for prism in 0..<level.prisms.count {
            let allowed: [Int] = level.prisms[prism].allowed
            let raw: Int = prism < settings.indices.count ? settings.indices[prism] : level.prisms[prism].start
            let n: Int = allowed.count
            transfers.append(allowed[((raw % n) + n) % n])
        }
        var rows: [[Int]] = []
        for voice in level.voices {
            var hue: Int = ((voice.source % 12) + 12) % 12
            var row: [Int] = [hue]
            for prism in voice.path {
                hue = (hue + transfers[prism]) % 12
                row.append(hue)
            }
            rows.append(row)
        }
        return rows
    }

    /// The short-way step count of a hue change δ (mod 12): δ when δ ≤ 6 (a transfer of 6 turns forward), else
    /// δ − 12.
    static func shortWay(from a: Int, to b: Int) -> Int {
        let delta: Int = (((b - a) % 12) + 12) % 12
        return delta <= 6 ? delta : delta - 12
    }

    /// The cyclic distance of two steps on the 12-step wheel, 0 … 6.
    static func cyclicDistance(_ a: Double, _ b: Double) -> Double {
        var d: Double = (a - b).truncatingRemainder(dividingBy: 12)
        if d < 0 { d += 12 }
        return min(d, 12 - d)
    }

    /// One cross-over of a voice: prism k (1-based) at `centre` with width `width`, from hue `from` by `turn` steps.
    struct CrossOver: Sendable {
        let k: Int
        let lower: Double
        let upper: Double
        let from: Int
        let turn: Int
    }

    /// The cross-overs of a voice whose prisms sit at `xs` (path order) with hues `hues` (path length + 1 entries).
    static func crossOvers(xs: [Double], hues: [Int], crossOver: Double) -> [CrossOver] {
        var result: [CrossOver] = []
        for index in 0..<xs.count {
            var width: Double = crossOver
            if index > 0 { width = min(width, xs[index] - xs[index - 1]) }
            if index + 1 < xs.count { width = min(width, xs[index + 1] - xs[index]) }
            result.append(CrossOver(k: index + 1, lower: xs[index] - width / 2, upper: xs[index] + width / 2,
                                    from: hues[index], turn: shortWay(from: hues[index], to: hues[index + 1])))
        }
        return result
    }

    /// The expected step of a vertex at `x` and the index of the cross-over holding it (nil in a section).
    static func expectedStep(x: Double, xs: [Double], hues: [Int],
                             overs: [CrossOver]) -> (step: Double, over: Int?) {
        for (index, over) in overs.enumerated() where x >= over.lower && x <= over.upper {
            let f: Double = (x - over.lower) / (over.upper - over.lower)
            return (Double(over.from) + f * Double(over.turn), index)
        }
        var section: Int = 0
        for centre in xs where centre < x { section += 1 }
        return (Double(hues[section]), nil)
    }

    // MARK: Helpers — the 200-scene colouring sweep

    /// What the colouring of one scene showed, without its meshes.
    struct ColouringRecord: Sendable {
        /// "<id> <start|target>".
        let label: String
        /// The compile or colouring error, or nil.
        let failure: String?
        /// The first problems found (at most 8), empty when the scene is correct.
        let problems: [String]
        /// Vertices checked inside sections and inside cross-overs; cross-overs checked.
        let sectionVertices: Int
        let crossOverVertices: Int
        let crossOvers: Int
    }

    /// The 200 colourings (catalog order; start then target; tier 0), checked once per process in parallel.
    static let colouring: [ColouringRecord] = buildColouring()

    /// The cross-over length of the standard tier-0 look (0.3 when the table does not load; another test fails then).
    static let standardCrossOver: Double = (try? PrismLookTable.standard.tier(0))?.crossOver ?? 0.3

    /// Compiles and colours the 200 scenes, one job per level (one `PrismSceneCache` for its two settings).
    static func buildColouring() -> [ColouringRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let entries: [Entry] = curriculum.entries
        let box: ColouringBox = ColouringBox(count: entries.count * 2)
        let crossOver: Double = standardCrossOver
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let level: Level = entries[index].level
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            let layout: PrismSceneLayout = PrismSceneLayout(level: level)
            let target: PrismSettings = entries[index].target
            let settings: [(String, PrismSettings)] = [("start", level.startSettings), ("target", target)]
            for (offset, setting) in settings.enumerated() {
                let label: String = "\(level.id) \(setting.0)"
                let record: ColouringRecord
                do {
                    let snapshot: Snapshot = try cache.snapshot(settings: setting.1, tier: 0)
                    record = checkColouring(level, settings: setting.1, snapshot: snapshot, layout: layout,
                                            crossOver: crossOver, label: label)
                } catch {
                    record = ColouringRecord(label: label, failure: "compile: \(error)", problems: [],
                                             sectionVertices: 0, crossOverVertices: 0, crossOvers: 0)
                }
                box.set(index * 2 + offset, record)
            }
        }
        return box.all()
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class ColouringBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [ColouringRecord?]
        init(count: Int) { slots = [ColouringRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: ColouringRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [ColouringRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [ColouringRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// Colours one snapshot and checks every voice vertex against the independently derived sections and cross-overs,
    /// the cross-overs' monotone short-way turn, their disjointness and the untouched streams.
    static func checkColouring(_ level: Level, settings: PrismSettings, snapshot: Snapshot, layout: PrismSceneLayout,
                               crossOver: Double, label: String) -> ColouringRecord {
        let coloured: [Int: Mesh]
        do {
            coloured = try PrismHueColoring.voices(level: level, settings: settings, snapshot: snapshot,
                                                   crossOver: crossOver)
        } catch {
            return ColouringRecord(label: label, failure: "colouring: \(error)", problems: [], sectionVertices: 0,
                                   crossOverVertices: 0, crossOvers: 0)
        }
        var problems: [String] = []
        func note(_ text: String) { if problems.count < 8 { problems.append("\(label): \(text)") } }
        let hues: [[Int]] = hueTable(level, settings)
        let field: [[HueStep]] = PrismSymphonyField.hues(level, settings)
        var sectionVertices: Int = 0
        var crossOverVertices: Int = 0
        var crossOverCount: Int = 0
        if coloured.count != level.voices.count { note("\(coloured.count) coloured voices") }
        for voice in 0..<level.voices.count {
            var fieldRow: [Int] = []
            for step in field[voice] { fieldRow.append(step.rawValue) }
            if fieldRow != hues[voice] { note("voice \(voice): recomputed hues \(hues[voice]) ≠ field \(fieldRow)") }
            var source: Mesh? = nil
            for part in snapshot.parts where part.kind == .voice && part.index == voice { source = part.mesh }
            guard let original = source else {
                note("voice \(voice): no voice part")
                continue
            }
            guard let mesh = coloured[voice] else {
                note("voice \(voice): not coloured")
                continue
            }
            // Untouched streams: positions, normals, indices and uv.y.
            if mesh.positions != original.positions { note("voice \(voice): positions changed") }
            if mesh.normals != original.normals { note("voice \(voice): normals changed") }
            if mesh.indices != original.indices { note("voice \(voice): indices changed") }
            if mesh.uvs.count != original.uvs.count || mesh.uvs.count != mesh.positions.count {
                note("voice \(voice): \(mesh.uvs.count) uvs for \(mesh.positions.count) positions")
                continue
            }
            var xs: [Double] = []
            for centre in layout.centres[voice] { xs.append(centre.x) }
            let overs: [CrossOver] = crossOvers(xs: xs, hues: hues[voice], crossOver: crossOver)
            crossOverCount += overs.count
            for index in 0..<overs.count {
                if overs[index].lower >= overs[index].upper { note("voice \(voice) k \(index + 1): empty cross-over") }
                if index > 0, overs[index - 1].upper > overs[index].lower + 1e-12 {
                    note("voice \(voice) k \(index + 1): cross-overs overlap")
                }
                if abs(overs[index].turn) > 6 { note("voice \(voice) k \(index + 1): turn \(overs[index].turn)") }
            }
            // Per cross-over, the (x, unwrapped offset) samples for the monotone check.
            var samples: [[(x: Double, offset: Double)]] = Array(repeating: [], count: overs.count)
            for vertex in 0..<mesh.positions.count {
                if mesh.uvs[vertex].y != original.uvs[vertex].y {
                    note("voice \(voice) vertex \(vertex): uv.y changed")
                }
                let u: Double = mesh.uvs[vertex].x
                if !(u.isFinite && u >= 0 && u <= 1) { note("voice \(voice) vertex \(vertex): uv.x \(u)") }
                let x: Double = mesh.positions[vertex].x
                let step: Double = u * 12
                let expected: (step: Double, over: Int?) = expectedStep(x: x, xs: xs, hues: hues[voice],
                                                                         overs: overs)
                let error: Double = cyclicDistance(step, expected.step)
                if error > stepTolerance {
                    note("voice \(voice) vertex \(vertex) x \(x): step \(step), expected \(expected.step)")
                }
                if let over = expected.over {
                    crossOverVertices += 1
                    let turn: Double = Double(overs[over].turn)
                    // The offset from the cross-over's first hue, unwrapped around the middle of its turn.
                    let raw: Double = step - Double(overs[over].from) - turn / 2
                    var offset: Double = raw.truncatingRemainder(dividingBy: 12)
                    if offset < -6 { offset += 12 }
                    if offset >= 6 { offset -= 12 }
                    offset += turn / 2
                    samples[over].append((x: x, offset: offset))
                } else {
                    sectionVertices += 1
                }
            }
            for index in 0..<overs.count {
                let turn: Double = Double(overs[index].turn)
                let sorted: [(x: Double, offset: Double)] = samples[index].sorted { (a, b) -> Bool in a.x < b.x }
                var previous: Double? = nil
                for sample in sorted {
                    if abs(sample.offset) > 6 + stepTolerance {
                        note("voice \(voice) k \(index + 1): offset \(sample.offset) beyond the short way")
                    }
                    if sample.offset < min(0, turn) - stepTolerance || sample.offset > max(0, turn) + stepTolerance {
                        note("voice \(voice) k \(index + 1): offset \(sample.offset) outside 0 … \(turn)")
                    }
                    if let last = previous {
                        let rise: Double = sample.offset - last
                        if turn > 0, rise < -stepTolerance { note("voice \(voice) k \(index + 1): not monotone") }
                        if turn < 0, rise > stepTolerance { note("voice \(voice) k \(index + 1): not monotone") }
                    }
                    previous = sample.offset
                }
            }
        }
        return ColouringRecord(label: label, failure: nil, problems: problems, sectionVertices: sectionVertices,
                               crossOverVertices: crossOverVertices, crossOvers: crossOverCount)
    }

    // MARK: Colour roles and classes

    @Test func colorRolesHaveTheirLinearValues() {
        // Equal to PrismSymphonyGeometryDrawing.color(_:) (R03-G03-04); the parity tests compare the two on iOS.
        #expect(PrismColorRole.voiceA.linear == SIMD3<Double>(1.00, 0.35, 0.35))
        #expect(PrismColorRole.voiceB.linear == SIMD3<Double>(0.35, 1.00, 0.45))
        #expect(PrismColorRole.voiceC.linear == SIMD3<Double>(0.40, 0.55, 1.00))
        #expect(PrismColorRole.prism.linear == SIMD3<Double>(0.80, 0.90, 1.00))
        #expect(PrismColorRole.ring.linear == SIMD3<Double>(1.00, 0.85, 0.30))
        #expect(PrismColorRole.link.linear == SIMD3<Double>(0.55, 0.55, 0.65))
    }

    @Test func partClassesFollowTheirKinds() {
        #expect(PrismPartClass(kind: .voice) == .voice)
        #expect(PrismPartClass(kind: .prism) == .prism)
        #expect(PrismPartClass(kind: .ring) == .ring)
        #expect(PrismPartClass(kind: .links) == .link)
        #expect(PrismPartClass.voice.rawValue == 0)
        #expect(PrismPartClass.prism.rawValue == 1)
        #expect(PrismPartClass.ring.rawValue == 2)
        #expect(PrismPartClass.link.rawValue == 3)
    }

    // MARK: T-R03G0305-012 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let pairs: [(SIMD3<Double>, SIMD3<Double>)] = [(zero, unit), (unit, zero), (zero, zero)]
        let chord: SIMD3<Double> = Self.chordMean([0, 4, 7])
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            for partClass in Self.classes {
                for (normal, viewer) in pairs {
                    for sounded in [false, true] {
                        let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                          uvx: 0.25, x: 1.2, beat: 30, sounded: sounded, chord: chord)
                        let l: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           uvx: 0.25, x: 1.2, beat: 30, sounded: sounded,
                                                           chord: chord)
                        #expect(Self.inUnitRange(c), "tier \(tier) \(partClass) n=\(normal) v=\(viewer): \(c)")
                        #expect(Self.isFinite(l), "tier \(tier) \(partClass) linear n=\(normal) v=\(viewer): \(l)")
                    }
                }
            }
        }
    }

    @Test func everyOutputLiesInUnitRangeAndCappedClassesStayAtOrBelowTheCap() throws {
        let n: Int = Self.gridSize
        let chord: SIMD3<Double> = Self.chordMean([0, 4, 7])
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let period: Int = look.beatPeriod
            let beats: [Int] = [0, period / 4, period / 2, 3 * period / 4]
            let crest: Double = look.waveLength * 0.5
            var outOfRange: Int = 0
            var prismHigh: Double = 0
            var linkHigh: Double = 0
            var ghostHigh: Double = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                    for beat in beats {
                        // The voice over every hue step at the crest x.
                        for step in 0..<12 {
                            let c: SIMD3<Double> = Self.shade(.voice, normal: normal, toViewer: viewer, look: look,
                                                              uvx: Double(step) / 12, x: crest, beat: beat)
                            if !Self.inUnitRange(c) { outOfRange += 1 }
                        }
                        let sounded: SIMD3<Double> = Self.shade(.ring, normal: normal, toViewer: viewer, look: look,
                                                                beat: beat, sounded: true, chord: chord)
                        if !Self.inUnitRange(sounded) { outOfRange += 1 }
                        let classes: [PrismPartClass] = [.prism, .link, .ring]
                        for partClass in classes {
                            let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                              x: crest, beat: beat, sounded: false, chord: chord)
                            if !Self.inUnitRange(c) { outOfRange += 1 }
                            let linearColor: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                         look: look, x: crest, beat: beat,
                                                                         sounded: false, chord: chord)
                            let y: Double = Self.luminance(linearColor)
                            switch partClass {
                            case .prism: prismHigh = max(prismHigh, y)
                            case .link: linkHigh = max(linkHigh, y)
                            default: ghostHigh = max(ghostHigh, y)
                            }
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every output lies in 0 … 1")
            #expect(prismHigh <= Self.partCap + 1e-9, "tier \(tier) prism (with rim): linear luminance \(prismHigh)")
            #expect(linkHigh <= Self.partCap + 1e-9, "tier \(tier) link: linear luminance \(linkHigh)")
            #expect(ghostHigh <= Self.partCap + 1e-9, "tier \(tier) unsounded ring: linear luminance \(ghostHigh)")
        }
    }

    @Test func emitterPeaksReachTheGlowAtTierZero() throws {
        let n: Int = Self.gridSize
        let look: PrismLook = try Self.look(0)
        let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
        let p: SIMD3<Double> = Self.perpendicular(to: l)
        // The crest: sin(2π (x ÷ λ − b ÷ P)) = sin(2π b ÷ P) = 1 at b = P ÷ 4 and x = λ ÷ 2.
        let crestBeat: Int = look.beatPeriod / 4
        let crestX: Double = look.waveLength * 0.5
        var weakestVoice: Double = .infinity
        for step in 0..<12 {
            var peak: Double = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                    let c: SIMD3<Double> = Self.shade(.voice, normal: normal, toViewer: viewer, look: look,
                                                      uvx: Double(step) / 12, x: crestX, beat: crestBeat)
                    peak = max(peak, Self.encodedLuminance(c))
                }
            }
            print("PROBE look-peak voice step \(step) \(peak)")
            weakestVoice = min(weakestVoice, peak)
        }
        #expect(weakestVoice >= 0.75, "voice peak at the crest \(weakestVoice) ≥ 0.75 on every hue step (sRGB-encoded)")
        var weakestRing: Double = .infinity
        for root in 0..<12 {
            let chord: SIMD3<Double> = Self.chordMean([root, (root + 4) % 12, (root + 7) % 12])
            var peak: Double = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                    for beat in [0, crestBeat] {
                        let c: SIMD3<Double> = Self.shade(.ring, normal: normal, toViewer: viewer, look: look,
                                                          beat: beat, sounded: true, chord: chord)
                        peak = max(peak, Self.encodedLuminance(c))
                    }
                }
            }
            weakestRing = min(weakestRing, peak)
        }
        print("PROBE look-peak ring \(weakestRing)")
        #expect(weakestRing >= 0.6, "sounded ring peak \(weakestRing) ≥ 0.6 for every major chord (sRGB-encoded)")
        #expect(weakestRing > 0.275 && weakestVoice > 0.275, "both emitters reach the knee's soft start")
    }

    @Test func prismRimIsBrighterThanItsFaceOnCentre() throws {
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            // The rim normal ⟂ the view and ⟂ the light (no diffuse on either sample), facing up rather than down.
            var rimNormal: SIMD3<Double> = Self.normalized(Self.cross(l, viewer))
            if rimNormal.z < 0 { rimNormal = -rimNormal }
            let rim: SIMD3<Double> = Self.linear(.prism, normal: rimNormal, toViewer: viewer, look: look)
            let face: SIMD3<Double> = Self.linear(.prism, normal: viewer, toViewer: viewer, look: look)
            #expect(Self.luminance(rim) > Self.luminance(face),
                    "tier \(tier): rim \(Self.luminance(rim)) > face-on \(Self.luminance(face))")
        }
    }

    @Test func iridescenceTurnsThePrismWithTheViewOnTiersZeroToTwoOnly() throws {
        let n: Int = Self.gridSize
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            #expect(look.iridescence == (tier < 3), "tier \(tier): iridescence on tiers 0 … 2")
            let off: PrismLook = try Self.copy(look, iridescence: false)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(n / 2))
            var lowest: Double = .infinity
            var highest: Double = 0
            for j in 0..<n {
                let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                let with: SIMD3<Double> = Self.linear(.prism, normal: normal, toViewer: viewer, look: look)
                let without: SIMD3<Double> = Self.linear(.prism, normal: normal, toViewer: viewer, look: off)
                let difference: Double = Self.maxDifference(with, without)
                lowest = min(lowest, difference)
                highest = max(highest, difference)
            }
            if tier < 3 {
                #expect(highest > 1e-4, "tier \(tier): iridescence changes the prism colour (\(highest))")
                #expect(highest - lowest > 1e-4, "tier \(tier): the change varies with the view angle")
            } else {
                #expect(highest <= 1e-12, "tier 3: no iridescence (\(highest))")
            }
        }
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        let chord: SIMD3<Double> = Self.chordMean([0, 4, 7])
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.classes {
                for sounded in [false, true] {
                    let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                      uvx: 0.5, sounded: sounded, chord: chord)
                    let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                               look: look, uvx: 0.5, sounded: sounded, chord: chord))
                    #expect(Self.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                    #expect(y > 0, "tier \(tier) \(partClass) sounded \(sounded): the ambient term remains")
                }
            }
        }
    }

    @Test func unsoundedRingIgnoresTheChordColour() throws {
        let look: PrismLook = try Self.look(0)
        let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
        let p: SIMD3<Double> = Self.perpendicular(to: l)
        let a: SIMD3<Double> = Self.chordMean([0, 4, 7])
        let b: SIMD3<Double> = Self.chordMean([5, 9, 0])
        for i in 0..<Self.gridSize {
            let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
            let first: SIMD3<Double> = Self.shade(.ring, normal: normal, toViewer: p, look: look, sounded: false,
                                                  chord: a)
            let second: SIMD3<Double> = Self.shade(.ring, normal: normal, toViewer: p, look: look, sounded: false,
                                                   chord: b)
            #expect(first == second, "angle \(i): an unsounded ring is the grey ghost whatever the chord")
        }
    }

    // MARK: T-R03G0305-016 — hue colouring of the voices

    @Test func voiceHuesFollowTheFieldOverTheCurriculum() throws {
        _ = try Self.catalog()
        let records: [ColouringRecord] = Self.colouring
        #expect(records.count == 200, "100 levels × start and target")
        var sections: Int = 0
        var crossOverVertices: Int = 0
        var crossOvers: Int = 0
        var failed: Int = 0
        for record in records {
            if let failure = record.failure {
                failed += 1
                Issue.record("\(record.label): \(failure)")
                continue
            }
            for problem in record.problems { Issue.record("\(problem)") }
            sections += record.sectionVertices
            crossOverVertices += record.crossOverVertices
            crossOvers += record.crossOvers
        }
        print("PROBE hue-sweep scenes \(records.count) section-vertices \(sections) crossover-vertices "
              + "\(crossOverVertices) crossovers \(crossOvers)")
        #expect(failed == 0)
        #expect(sections > 0 && crossOverVertices > 0, "both kinds of vertex were checked")
    }

    @Test func widestCrossOverStillMatchesOnTheStillLevels() throws {
        // crossOver 0.6 is the range's top; the layout's prism gaps (≥ 0.8) keep it unshortened, never overlapping.
        let curriculum: PrismCurriculum = try Self.catalog()
        for index in Self.stillIndices {
            let entry: Entry = curriculum.entries[index]
            let snapshot: Snapshot = try PrismSymphonySceneCompiler.compile(entry.level, settings: entry.target,
                                                                            tier: 0)
            let record: ColouringRecord = Self.checkColouring(entry.level, settings: entry.target, snapshot: snapshot,
                                                              layout: PrismSceneLayout(level: entry.level),
                                                              crossOver: 0.6, label: "\(entry.level.id) 0.6")
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            for problem in record.problems { Issue.record("\(problem)") }
            #expect(record.crossOverVertices > 0)
        }
    }

    @Test func snapshotWithoutVoicesIsRefused() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        let entry: Entry = curriculum.entries[0]
        let snapshot: Snapshot = try PrismSymphonySceneCompiler.compile(entry.level, settings: entry.target, tier: 0)
        var parts: [PrismScenePart] = []
        for part in snapshot.parts where part.kind != .voice { parts.append(part) }
        let stripped: Snapshot = Snapshot(levelFingerprint: snapshot.levelFingerprint, settings: snapshot.settings,
                                          tier: snapshot.tier, detailTier: snapshot.detailTier, parts: parts,
                                          vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                                          boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
        var refusal: LookError? = nil
        do {
            _ = try PrismHueColoring.voices(level: entry.level, settings: entry.target, snapshot: stripped,
                                            crossOver: Self.standardCrossOver)
        } catch {
            refusal = error
        }
        var isColouring: Bool = false
        if case .coloring? = refusal { isColouring = true }
        #expect(isColouring, "a snapshot without a voice part: got \(String(describing: refusal))")
        #expect(refusal?.reasonCode == Self.reasonCode)
    }

    // MARK: T-R03G0305-018 — the chord rings

    @Test func ringStatesFollowTheJudgementOverTheCurriculum() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var scenes: Int = 0
        var unsoundedAtStart: Int = 0
        var soundedChords: Int = 0
        var worstChord: Double = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let settings: [(String, PrismSettings)] = [("start", level.startSettings), ("target", entry.target)]
            for setting in settings {
                scenes += 1
                let label: String = "\(level.id) \(setting.0)"
                let states: PrismRingStates = try PrismRingStates(level: level, settings: setting.1,
                                                                  wheel: HueWheel.z12)
                let judgement: PrismJudgement = PrismSymphonyField.judge(level, setting.1)
                let hues: [[Int]] = Self.hueTable(level, setting.1)
                #expect(states.sounded.count == level.junctions.count, "\(label): one state per junction")
                #expect(states.chord.count == level.junctions.count, "\(label): one colour per junction")
                if states.sounded.count != level.junctions.count || states.chord.count != level.junctions.count {
                    continue
                }
                for j in 0..<level.junctions.count {
                    let sounded: Bool = !judgement.junctionRoots[j].isEmpty
                    #expect(states.sounded[j] == sounded, "\(label) ring \(j): sounded \(states.sounded[j])")
                    if setting.0 == "target" {
                        #expect(states.sounded[j], "\(label) ring \(j): every ring sounds at the target")
                    } else if !states.sounded[j] {
                        unsoundedAtStart += 1
                    }
                    var steps: [Int] = []
                    for voice in 0..<PrismSymphonyLevel.voiceCount {
                        steps.append(hues[voice][level.junctions[j].at[voice]])
                    }
                    let mean: SIMD3<Double> = Self.chordMean(steps)
                    let chord: SIMD3<Double> = states.chord[j]
                    let toMean: Double = min(Self.maxDifference(chord, mean),
                                             Self.maxDifference(chord, Self.clamped(mean)))
                    if sounded {
                        soundedChords += 1
                        worstChord = max(worstChord, toMean)
                        #expect(toMean <= Self.chordTolerance, "\(label) ring \(j): chord \(chord) ≠ mean \(mean)")
                    } else {
                        let toGrey: Double = Self.maxDifference(chord, PrismLook.unsoundedGrey)
                        #expect(toGrey == 0 || toMean <= Self.chordTolerance,
                                "\(label) ring \(j): unsounded colour \(chord) is neither the grey nor the mean")
                    }
                }
            }
        }
        print("PROBE ring-states scenes \(scenes) unsounded-at-start \(unsoundedAtStart) sounded \(soundedChords) "
              + "chord-error \(worstChord)")
        #expect(scenes == 200)
        #expect(unsoundedAtStart > 0, "some start setting leaves a ring unsounded")
        #expect(PrismLook.unsoundedGrey == SIMD3<Double>(0.18, 0.18, 0.20))
    }

    // MARK: T-R03G0305-020 — glow, wave and rhythm

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let sizes: [(width: Int, height: Int)] = [(width: 1_290, height: 2_796), (width: 2_048, height: 2_732)]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            for size in sizes {
                _ = try EffectGraphValidator.validate(graph, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
                _ = try EffectGraphValidator.validate(reduced, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
            }
            #expect(graph.passes.count == 1, "tier \(tier): one pass")
            let pass: EffectPassDescription = try #require(graph.passes.first)
            #expect(pass.type == "emissive")
            #expect(pass.id == GlowSetting.passID)
            #expect(Array(pass.inputs.values) == [effectSceneSource], "tier \(tier): the pass reads the scene")
            #expect(pass.output == GlowSetting.output)
            #expect(graph.output == pass.output)
            #expect(pass.params["threshold"] == [0.55])
            #expect(pass.params["knee"] == [0.5])
            #expect(pass.params["intensity"] == [Self.glowIntensities[tier]])
            #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
            #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
            #expect((pass.params["exposure"] ?? [0]) == [0], "tier \(tier): exposure 0")
            #expect((pass.params["tonemap"] ?? [0]) == [0], "tier \(tier): tone map 0")
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            let glow: EffectPassDescription = try #require(reduced.passes.first)
            #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(glow.params["intensity"]?.first)
            #expect(half == full * 0.5, "tier \(tier): Reduce Flashing halves the intensity")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
            #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
            #expect(limit.id == GlowSetting.flashLimitPassID)
            #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
            #expect(reduced.output == limit.output, "tier \(tier): the limit's output is the graph's")
            #expect(reduced.output == GlowSetting.flashLimitOutput)
        }
    }

    @Test func tierThreeHasNoGlow() throws {
        let look: PrismLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.iridescence == false)
        #expect(look.waveAmplitude == 0, "tier 3: no travelling wave")
        #expect(PrismLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(PrismLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
    }

    @Test func gainFormulaStaysWithinItsPerFrameBound() throws {
        // Pure arithmetic of the spec statement, on every tier and a spread of x (the twin is checked below).
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let bound: Double = Self.gainBound(look)
            var worst: Double = 0
            for xi in 0..<16 {
                let x: Double = Double(xi) * 0.37
                for beat in 0..<look.beatPeriod {
                    let a: Double = Self.gainFormula(look, x: x, beat: beat)
                    let b: Double = Self.gainFormula(look, x: x, beat: (beat + 1) % look.beatPeriod)
                    worst = max(worst, abs(b - a))
                }
            }
            #expect(worst <= bound + 1e-12, "tier \(tier): per-frame gain change \(worst) ≤ \(bound)")
        }
    }

    @Test func twinVoiceGainEqualsTheFormulaAndItsBound() throws {
        let xs: [Double] = [0.3, 1.1, 2.9]
        var fitted: Int = 0
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let period: Int = look.beatPeriod
            let bound: Double = Self.gainBound(look)
            for x in xs {
                for step in 0..<12 {
                    let uvx: Double = Double(step) / 12
                    var colours: [SIMD3<Double>] = []
                    var gains: [Double] = []
                    for beat in 0..<period {
                        colours.append(Self.linear(.voice, normal: p, toViewer: p, look: look, uvx: uvx, x: x,
                                                   beat: beat))
                        gains.append(Self.gainFormula(look, x: x, beat: beat))
                    }
                    let g0: Double = gains[0]
                    let g30: Double = gains[30]
                    guard abs(g0 - g30) > 1e-6 else { continue }
                    for channel in 0..<3 {
                        var unsaturated: Bool = true
                        for colour in colours where !(colour[channel] > 1e-9 && colour[channel] < 1 - 1e-9) {
                            unsaturated = false
                        }
                        if !unsaturated { continue }
                        fitted += 1
                        let emission: Double = (colours[0][channel] - colours[30][channel]) / (g0 - g30)
                        let base: Double = colours[0][channel] - g0 * emission
                        for beat in Self.formulaBeats {
                            let predicted: Double = base + gains[beat] * emission
                            #expect(abs(colours[beat][channel] - predicted) <= 1e-9,
                                    "tier \(tier) x \(x) step \(step) ch \(channel) beat \(beat): formula")
                        }
                        var worstResidual: Double = 0
                        var worstChange: Double = 0
                        for beat in 0..<period {
                            let predicted: Double = base + gains[beat] * emission
                            worstResidual = max(worstResidual, abs(colours[beat][channel] - predicted))
                            let next: Double = colours[(beat + 1) % period][channel]
                            worstChange = max(worstChange, abs(next - colours[beat][channel]))
                        }
                        #expect(worstResidual <= 1e-9,
                                "tier \(tier) x \(x) step \(step) ch \(channel): the period follows the formula")
                        #expect(worstChange <= abs(emission) * bound + 1e-12,
                                "tier \(tier) x \(x) step \(step) ch \(channel): per-frame change \(worstChange)")
                    }
                }
            }
            if tier == 3 {
                // No travelling wave: at a fixed beat the voice colour does not depend on x.
                for beat in Self.formulaBeats {
                    let a: SIMD3<Double> = Self.linear(.voice, normal: p, toViewer: p, look: look, uvx: 0.25,
                                                       x: 0.3, beat: beat)
                    let b: SIMD3<Double> = Self.linear(.voice, normal: p, toViewer: p, look: look, uvx: 0.25,
                                                       x: 1.7, beat: beat)
                    #expect(Self.maxDifference(a, b) <= 1e-12, "tier 3 beat \(beat): no wave along x")
                }
            }
        }
        print("PROBE look-gain fitted-channels \(fitted)")
        #expect(fitted > 0, "at least one unsaturated channel was fitted")
    }

    // MARK: T-R03G0305-023 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = PrismLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == PrismLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        #expect(digest.allSatisfy { (c: Character) -> Bool in hex.contains(c) }, "lowercase hex")
        if Self.pinnedDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func encodingHasItsHeaderConstantsAndOneLinePerTier() {
        let text: String = String(decoding: PrismLookTable.standard.encoded(), as: UTF8.self)
        #expect(text.hasPrefix("ps-look 1\n"))
        #expect(text.hasSuffix("\n"), "every line ends with LF")
        let lines: [Substring] = text.split(separator: "\n", omittingEmptySubsequences: false)
        #expect(lines.count == 7, "header, constants, four tiers and the final empty piece")
        #expect(!text.contains("\r"), "LF only")
    }

    @Test func standardTableHoldsTheDataModelValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.light.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.rimPower == 2.5)
            #expect(look.rimIntensity == 0.6)
            // The cores are tuned by T-R03G0305-013 so the peaks hold; only their range is fixed here.
            #expect(look.voiceCore >= 0 && look.voiceCore <= 4, "tier \(tier): voiceCore 0 … 4")
            #expect(look.ringCore >= 0 && look.ringCore <= 4, "tier \(tier): ringCore 0 … 4")
            #expect(look.prismRim == 0.25)
            #expect(look.iridescence == (tier < 3))
            #expect(look.filmThicknessNm == 420)
            #expect(look.filmIndex == 1.45)
            #expect(look.waveLength == 2.4)
            #expect(look.waveAmplitude == Self.waveAmplitudes[tier])
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier])
            #expect(look.beatPeriod == 120)
            #expect(look.crossOver == 0.3)
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == 0.55)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(glow.softStart > PrismLook.partLuminanceCap, "tier \(tier): soft start above the cap")
            } else {
                #expect(look.glow == nil)
            }
        }
        #expect(PrismLook.partLuminanceCap == 0.25)
        #expect(PrismLook.unsoundedGrey == SIMD3<Double>(0.18, 0.18, 0.20))
        #expect(PrismLook.wheel == HueWheel.z12)
        #expect(Self.lookRefusal() == nil, "the helper's tier-0 values are valid")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() {
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "tier(4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "tier(-1) is refused")
        // 1. NaN key intensity (the shared light refuses it).
        let nanKey: LookError? = Self.lookRefusal(keyIntensity: .nan)
        var isNaNKey: Bool = false
        if case .light(.keyIntensity(let value))? = nanKey { isNaNKey = value.isNaN }
        #expect(isNaNKey, "NaN key intensity: got \(String(describing: nanKey))")
        #expect(nanKey?.reasonCode == Self.reasonCode)
        // 2. Rim power 17.
        let rim: LookError? = Self.lookRefusal(rimPower: 17)
        #expect(rim == .range(field: "rimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)
        // 3. Glow intensity 1.6 (above `GlowSetting.intensityCap`), mapped to "glow.intensity".
        let glowCap: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(glowCap == .range(field: "glow.intensity", value: 1.6))
        #expect(glowCap?.reasonCode == Self.reasonCode)
        // 4. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the part cap.
        let knee: LookError? = Self.glowRefusal(threshold: 0.5, knee: 0.5)
        #expect(knee == .range(field: "glow.softStart", value: 0.25), "soft start at the cap")
        #expect(knee?.reasonCode == Self.reasonCode)
        #expect(Self.glowRefusal() == nil, "the tier values pass (0.275 > 0.25)")
        // 5. Beat period 59.
        let beat: LookError? = Self.lookRefusal(beatPeriod: 59)
        #expect(beat == .range(field: "beatPeriod", value: 59))
        #expect(beat?.reasonCode == Self.reasonCode)
        // 6. Wave + rhythm 0.85 (> 0.8): rhythm 0.35 is also above its own range (0 … 0.3), so the error is the sum
        //    rule when it is checked before the ranges, else the rhythm range (both exact).
        let sum: LookError? = Self.lookRefusal(waveAmplitude: 0.5, rhythmAmplitude: 0.35)
        let sumRule: LookError = .range(field: "waveAmplitude+rhythmAmplitude", value: 0.5 + 0.35)
        let rhythmRange: LookError = .range(field: "rhythmAmplitude", value: 0.35)
        #expect(sum == sumRule || sum == rhythmRange, "wave + rhythm 0.85: got \(String(describing: sum))")
        #expect(sum?.reasonCode == Self.reasonCode)
        // 7. Cross-over 0.05.
        let crossOver: LookError? = Self.lookRefusal(crossOver: 0.05)
        #expect(crossOver == .range(field: "crossOver", value: 0.05))
        #expect(crossOver?.reasonCode == Self.reasonCode)
        // The look initializer checks the tier first.
        #expect(Self.lookRefusal(tier: 4) == .tier(4), "PrismLook tier 4 is refused")
    }

    @Test func sharedGlowSettingReportsTheUnprefixedFields() {
        var intensity: GlowSettingError? = nil
        do {
            _ = try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.6, radius: 8, quality: 0,
                                softStartAbove: PrismLook.partLuminanceCap)
        } catch {
            intensity = error
        }
        #expect(intensity == .range(field: "intensity", value: 1.6))
        var softStart: GlowSettingError? = nil
        do {
            _ = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                softStartAbove: PrismLook.partLuminanceCap)
        } catch {
            softStart = error
        }
        #expect(softStart == .range(field: "softStart", value: 0.25))
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: PrismLookTable = PrismLookTable.standard
        var governor: FrameTimeGovernor = try table.governor(level: 0, budget: 1.0 / 60.0)
        #expect(governor.levelCount == 4)
        var changedAt: [Int] = []
        for frame in 1...40 {
            let before: Int = governor.level
            let after: Int = governor.step(delta: 0.02)
            if after != before { changedAt.append(frame) }
            #expect((try? table.tier(after)) != nil, "level \(after) is a tier")
        }
        #expect(changedAt == [30], "a slow trace from tier 0 steps down once, at frame 30")
        #expect(governor.level == 1)
        var slow: FrameTimeGovernor = try table.governor(level: 3, budget: 1.0 / 60.0)
        for _ in 0..<200 { slow.step(delta: 0.02) }
        #expect(slow.level == 3, "tier 3 is the floor")
        #expect(throws: FrameTimeGovernorError.level(4)) { _ = try table.governor(level: 4, budget: 1.0 / 60.0) }
    }

    // MARK: R03-G03-06 — selection highlight (T-R03G0306-006, research D5, SC-R03G0306-007)

    /// The hue angle of a linear colour in degrees 0 ..< 360 (HSV), or nil for a grey.
    static func hueDegrees(_ c: SIMD3<Double>) -> Double? {
        let peak: Double = max(c.x, c.y, c.z)
        let low: Double = min(c.x, c.y, c.z)
        let chroma: Double = peak - low
        guard chroma > 1e-9 else { return nil }
        var h: Double
        if peak == c.x {
            h = (c.y - c.z) / chroma
        } else if peak == c.y {
            h = (c.z - c.x) / chroma + 2
        } else {
            h = (c.x - c.y) / chroma + 4
        }
        h *= 60
        return h < 0 ? h + 360 : h
    }

    /// The smaller angle between two hues in degrees.
    static func hueGap(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    /// Unit normals of a fixed 8 × 8 grid over the hemisphere facing +z (the viewer side).
    static func facingNormals() -> [SIMD3<Double>] {
        var normals: [SIMD3<Double>] = []
        for i in 0..<8 {
            for j in 0..<8 {
                let x: Double = (Double(i) + 0.5) / 8 * 1.6 - 0.8
                let y: Double = (Double(j) + 0.5) / 8 * 1.6 - 0.8
                let z: Double = (1 - min(x * x + y * y, 0.96)).squareRoot()
                let n: SIMD3<Double> = SIMD3<Double>(x, y, z)
                normals.append(n / (n * n).sum().squareRoot())
            }
        }
        return normals
    }

    @Test func highlightLiftsSelectedGlassAndRingWithinTheirHueAndCap() throws {
        let toViewer: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let chord: SIMD3<Double> = PrismLook.wheel.linear(step: 4)
        for tier in 0..<4 {
            let look: PrismLook = try Self.look(tier)
            var risePrism: Double = 0
            var riseRing: Double = 0
            var hueGapPrism: Double = 0
            var hueGapRing: Double = 0
            let normals: [SIMD3<Double>] = Self.facingNormals()
            let rolePrism: SIMD3<Double> = Self.role(of: .prism)
            for n in normals {
                for gain in [0.0, 0.5, 1.0] {
                    let plain: SIMD3<Double> = PrismShading.linearColor(
                        .prism, role: rolePrism, normal: n, toViewer: toViewer, look: look, uvx: 0, x: 0, beat: 0,
                        sounded: false, chord: chord)
                    let lit: SIMD3<Double> = PrismShading.linearColor(
                        .prism, role: rolePrism, normal: n, toViewer: toViewer, look: look, uvx: 0, x: 0, beat: 0,
                        sounded: false, chord: chord, highlight: gain)
                    #expect(Self.luminance(lit) <= PrismLook.highlightLuminanceCap + 1e-12, "prism cap 0.40")
                    if gain == 0 { #expect(lit == plain, "highlight 0 is bit-equal") }
                    if gain == 0.5 {
                        risePrism += Self.luminance(lit) - Self.luminance(plain)
                        if let a = Self.hueDegrees(lit - plain), let b = Self.hueDegrees(rolePrism) {
                            hueGapPrism += Self.hueGap(a, b)
                        }
                    }
                    let ringPlain: SIMD3<Double> = PrismShading.linearColor(
                        .ring, role: Self.role(of: .ring), normal: n, toViewer: toViewer, look: look, uvx: 0, x: 0,
                        beat: 0, sounded: true, chord: chord)
                    let ringLit: SIMD3<Double> = PrismShading.linearColor(
                        .ring, role: Self.role(of: .ring), normal: n, toViewer: toViewer, look: look, uvx: 0, x: 0,
                        beat: 0, sounded: true, chord: chord, highlight: gain)
                    if gain == 0 { #expect(ringLit == ringPlain, "ring highlight 0 is bit-equal") }
                    if gain == 0.5 {
                        riseRing += Self.luminance(ringLit) - Self.luminance(ringPlain)
                        if let a = Self.hueDegrees(ringLit), let b = Self.hueDegrees(chord) {
                            hueGapRing += Self.hueGap(a, b)
                        }
                    }
                    let grey: SIMD3<Double> = PrismShading.linearColor(
                        .ring, role: Self.role(of: .ring), normal: n, toViewer: toViewer, look: look, uvx: 0, x: 0,
                        beat: 0, sounded: false, chord: chord, highlight: gain)
                    #expect(Self.luminance(grey) <= PrismLook.highlightLuminanceCap + 1e-12, "unsounded cap 0.40")
                    for partClass in [PrismPartClass.voice, .link] {
                        let a: SIMD3<Double> = Self.linear(partClass, normal: n, toViewer: toViewer, look: look)
                        let b: SIMD3<Double> = PrismShading.linearColor(
                            partClass, role: Self.role(of: partClass), normal: n, toViewer: toViewer, look: look,
                            uvx: 0, x: 0, beat: 0, sounded: false, chord: SIMD3<Double>(0, 0, 0), highlight: gain)
                        #expect(a == b, "voices and links take no highlight")
                    }
                }
            }
            let count: Double = Double(normals.count)
            print("PROBE highlight tier=\(tier) prismRise=\(risePrism / count) ringRise=\(riseRing / count) "
                  + "prismHue=\(hueGapPrism / count) ringHue=\(hueGapRing / count)")
            #expect(risePrism / count > 0.01, "the selected glass is brighter")
            #expect(riseRing / count > 0.01, "the selected ring is brighter")
            #expect(hueGapPrism / count <= 15, "the glass lift keeps the role hue")
            #expect(hueGapRing / count <= 15, "the ring keeps its chord hue")
        }
    }
}
