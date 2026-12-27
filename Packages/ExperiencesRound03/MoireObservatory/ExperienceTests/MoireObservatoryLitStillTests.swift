// MoireObservatoryLitStillTests — feature R03-G22-05 T-R03G2205-014, -018, -032 (agent D)
// (SC-R03G2205-001, -006, -008; contracts/shaders.md §Simulator tests; spec §GL-still acceptance).
// The lit stills and what they must show:
//   - fiveStills: mo-001, 021, 041, 061 and 081 at their targets, 256 px, tier 0, beat 0, authored camera, with the
//     glow; `PROBE lit-still <id> <runtime> sha256=<hex>`. The target is reached by playing the witness, and the
//     frame after the drawn edits equals the frame of the target drawn fresh. Files are written only if
//     `VC_WRITE_STILLS` names a folder, then with `SHA256SUMS` over the five.
//   - starsAreFoundOnScreen: the visibility rule on seven scenes before the glow, with the breath at its lowest and no
//     shimmer; every cap is told apart by `MoireFootprint`, which never reads a frame. `PROBE stars <scene> …`.
//   - glowBand: the band around the target stars at 1,024 px, tiers 0 and 3; `PROBE glow-band <id> <tier> <gain>`.
//   - drawnChecks: six pictures that are looked at and not stored; `PROBE drawn <scene> sha256=<hex>`.
//   - tiersKeepEveryClue: mo-081 at tier 3 and with increased contrast.
// The rule (spec SC-001): a target star has at least 8 front pixels, any other cap 5; the mean light of a cap stands
// against the brightest pixel within 3 pixels that is neither another cap, a rod nor the backdrop; as many groups of
// light 0.30 or more, rods left out, as stars that glow. A pixel that touches a cap and is nearly as light
// belongs to that cap: the GPU snaps corners to 1/256 pixel, so its outline may differ from the
// footprint's in a few pixels.
// This file also holds the fixture of the parity and the safety suite. No clock, no random source. Simulator frames are
// never device evidence; the model's predictions stand in comments and are never asserted as pins.
#if os(iOS)
import Foundation
import MoireObservatoryCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import MoireObservatoryExperience
@testable import MoireObservatoryScene

// MARK: - Fixture of the lit suites

/// A level, part or drawing that a lit suite needs and did not find.
struct MissingMoireScene: Error {
    /// What was missing.
    let what: String
}

/// One drawn moment: a level at a setting, or at a frame of the edit from that setting to another.
@MainActor
struct MoireObservatoryShot {
    /// The end of an edit and its frame.
    struct Edit {
        let to: MoireSetting
        let frame: Int
        let length: Int
    }

    let entry: MoireObservatoryCurriculumEntry
    /// The setting at rest, or where the edit starts.
    let setting: MoireSetting
    var edit: Edit?

    var level: MoireObservatoryLevel { entry.level }
    var id: String { entry.level.id }
    var palette: MoirePalette { MoirePalette(name: entry.palette) }
    var variety: MoireVariety { MoireVariety(entry: entry) }

    /// The curriculum, read once for the process.
    private static let curriculum: Result<MoireObservatoryCurriculum, any Error> = Result {
        try MoireObservatoryCurriculum.load()
    }

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String) throws -> MoireObservatoryCurriculumEntry {
        try MoireObservatoryStillTests.entry(id, in: try curriculum.get())
    }

    /// Level `id` at its target.
    static func target(_ id: String) throws -> MoireObservatoryShot {
        let entry: MoireObservatoryCurriculumEntry = try entry(id)
        return MoireObservatoryShot(entry: entry, setting: entry.target)
    }

    /// Level `id` at its start.
    static func start(_ id: String) throws -> MoireObservatoryShot {
        let entry: MoireObservatoryCurriculumEntry = try entry(id)
        return MoireObservatoryShot(entry: entry, setting: entry.level.startSetting)
    }

    /// Level `id` at the setting written as `MoireSetting.line` writes it, rotation/offset per layer.
    static func at(_ id: String, _ line: String) throws -> MoireObservatoryShot {
        MoireObservatoryShot(entry: try entry(id), setting: try setting(line))
    }

    /// The setting of `line`.
    static func setting(_ line: String) throws -> MoireSetting {
        var rotations: [Int] = []
        var offsets: [Int] = []
        for pair in line.split(separator: ",") {
            let values: [Int] = pair.split(separator: "/").compactMap { Int($0) }
            guard values.count == 2 else { throw MissingMoireScene(what: "the setting \(line)") }
            rotations.append(values[0])
            offsets.append(values[1])
        }
        let setting: MoireSetting = MoireSetting(rotations: rotations, offsets: offsets)
        guard setting.line == line else { throw MissingMoireScene(what: "the setting \(line)") }
        return setting
    }

    /// The settings of `entry` from its start through its first `count` witness edits.
    static func settings(_ entry: MoireObservatoryCurriculumEntry, _ count: Int) throws -> [MoireSetting] {
        var settings: [MoireSetting] = [entry.level.startSetting]
        for move in entry.moves.prefix(count) {
            guard let next = MoireObservatorySky.applied(entry.level, settings[settings.count - 1], move) else {
                throw MissingMoireScene(what: "\(entry.level.id): the witness edit does not apply")
            }
            settings.append(next)
        }
        guard settings.count == count + 1 else { throw MissingMoireScene(what: "\(entry.level.id) edit \(count)") }
        return settings
    }

    /// Frame `frame` of `length` of the witness edit `number` (1 …) of level `id`.
    static func edit(_ id: String, _ number: Int, frame: Int, length: Int = 22) throws -> MoireObservatoryShot {
        let entry: MoireObservatoryCurriculumEntry = try entry(id)
        let settings: [MoireSetting] = try settings(entry, number)
        return MoireObservatoryShot(entry: entry, setting: settings[number - 1],
                                    edit: Edit(to: settings[number], frame: frame, length: length))
    }

    /// The setting a drawing of this moment is asked for: the end of the edit, or the setting at rest.
    var goal: MoireSetting { edit?.to ?? setting }

    /// The start or the end of the edit at rest.
    func resting(atEnd: Bool) -> MoireObservatoryShot {
        MoireObservatoryShot(entry: entry, setting: atEnd ? goal : setting)
    }

    /// The snapshot of `setting` at `tier`; nil takes the asked one.
    func snapshot(_ setting: MoireSetting? = nil, tier: Int = 0) throws -> MoireSceneSnapshot {
        try MoireObservatorySceneCompiler.compile(level, setting: setting ?? goal, tier: tier)
    }

    /// A drawn part with the state the drawing gives it at tier 0: at rest the asked setting's, in an edit the part of
    /// the upper or lower setting, or (`.single`) of the asked one.
    func part(_ kind: MoirePartKind, _ index: Int = 0, side: MoireSide = .single)
        throws -> (part: MoireScenePart, snapshot: MoireSceneSnapshot, state: MoirePartState) {
        var change: MoireChange?
        var step: MoireChangeFrame?
        var shown: MoireSetting = goal
        if let edit {
            guard let made = MoireChange(level: level, from: setting, to: edit.to),
                  let frame = made.frame(edit.frame, of: edit.length,
                                         look: try MoireObservatoryLitFixture.look()) else {
                throw MissingMoireScene(what: "\(id): no change \(setting.line) to \(edit.to.line)")
            }
            change = made
            step = frame
            if side != .single { shown = side == .lower ? made.lower : made.upper }
        }
        let snapshot: MoireSceneSnapshot = try snapshot(shown)
        guard let part = snapshot.parts.first(where: { $0.kind == kind && $0.index == index }) else {
            throw MissingMoireScene(what: "\(id) \(shown.line): no \(kind.rawValue) \(index)")
        }
        return (part, snapshot, MoirePartState(part: part, snapshot: snapshot, level: level, side: side,
                                               change: change, frame: step))
    }
}

/// The caps of one picture as the visibility rule reads them.
@MainActor
struct MoireObservatoryStarReading {
    /// One star of the scene.
    struct Star {
        let surface: MoireSurface
        /// Front pixels of the footprint that show the cap's light.
        var pixels: Int = 0
        /// The cap's mean light.
        var mean: Double = 0
        /// (cap + 0.05) ÷ (brightest pixel near it + 0.05), and the same for the rods near it; infinite without one.
        var contrast: Double = .infinity
        var beside: Double = .infinity
    }

    /// The caps by class.
    static let caps: Set<MoireSurface> = [.star, .stray, .fault]
    /// The light a glowing star reaches everywhere.
    static let groupLight: Double = 0.30
    /// The reach of a cap's surroundings in pixels: a square of 7 × 7 around each pixel.
    static let reach: Int = 3
    /// The share of a cap's mean light from which a pixel touching it is taken for its own outline.
    static let outlineShare: Double = 0.9

    var stars: [Star] = []
    /// The connected groups (8 neighbours) of light 0.30 or more, rods left out.
    var groups: Int = 0
    /// The stars that glow: targets and strays.
    var glowing: Int = 0
    /// The pixels taken for the outline of a cap.
    var outline: Int = 0

    /// Reads `image`, a frame before the glow, against its footprint.
    init(_ image: StillImage, _ footprint: MoireFootprint) {
        typealias Fixture = MoireObservatoryLitFixture
        let width: Int = footprint.width
        let height: Int = footprint.height
        var own: [Int: [Int]] = [:]
        var light: [Double] = [Double](repeating: 0, count: width * height)
        for (p, sample) in footprint.samples.enumerated() {
            light[p] = Fixture.luminance(image, p)
            if sample.shape >= 0, Self.caps.contains(footprint.shapes[sample.shape].surface) {
                own[sample.shape, default: []].append(p)
            }
        }
        for (number, shape) in footprint.shapes.enumerated() where Self.caps.contains(shape.surface) {
            let pixels: [Int] = own[number] ?? []
            var star: Star = Star(surface: shape.surface)
            if shape.surface != .fault { glowing += 1 }
            guard !pixels.isEmpty else {
                stars.append(star)
                continue
            }
            var sum: Double = 0
            var most: Double = 0
            for p in pixels {
                sum += light[p]
                most = max(most, light[p])
            }
            star.mean = sum / Double(pixels.count)
            star.pixels = pixels.filter { light[$0] >= most / 2 }.count
            var near: [Int: Bool] = [:]
            for p in pixels {
                let x: Int = p % width
                let y: Int = p / width
                for dy in -Self.reach...Self.reach where y + dy >= 0 && y + dy < height {
                    for dx in -Self.reach...Self.reach where x + dx >= 0 && x + dx < width {
                        let q: Int = p + dy * width + dx
                        near[q] = (near[q] ?? false) || (abs(dx) <= 1 && abs(dy) <= 1)
                    }
                }
            }
            for (q, touches) in near {
                let shown: Int = footprint.samples[q].shape
                guard shown >= 0 else { continue }
                let surface: MoireSurface = footprint.shapes[shown].surface
                guard !Self.caps.contains(surface) else { continue }
                if touches, light[q] >= Self.outlineShare * star.mean {
                    outline += 1
                    continue
                }
                let ratio: Double = (star.mean + 0.05) / (light[q] + 0.05)
                if surface == .rod {
                    star.beside = min(star.beside, ratio)
                } else {
                    star.contrast = min(star.contrast, ratio)
                }
            }
            stars.append(star)
        }
        groups = Self.groups(image, footprint)
    }

    /// The bright groups of `image`; a rod and the pixels around it count only where a cap shows.
    static func groups(_ image: StillImage, _ footprint: MoireFootprint) -> Int {
        let caps: ProjectedCoverage = footprint.mask(Self.caps)
        let rods: ProjectedCoverage = footprint.mask([.rod]).dilated(radius: 1)
        var bright: [Bool] = [Bool](repeating: false, count: caps.cells.count)
        for p in 0..<bright.count where caps.cells[p] || !rods.cells[p] {
            bright[p] = MoireObservatoryLitFixture.luminance(image, p) >= groupLight
        }
        let size: Int = footprint.width
        var count: Int = 0
        for first in 0..<bright.count where bright[first] {
            count += 1
            var open: [Int] = [first]
            bright[first] = false
            while let p = open.popLast() {
                let x: Int = p % size
                let y: Int = p / size
                for ny in max(0, y - 1)...min(size - 1, y + 1) {
                    for nx in max(0, x - 1)...min(size - 1, x + 1) where bright[ny * size + nx] {
                        bright[ny * size + nx] = false
                        open.append(ny * size + nx)
                    }
                }
            }
        }
        return count
    }
}

/// The drawings and measurements that the lit suites share.
@MainActor
enum MoireObservatoryLitFixture {
    /// A final render: the effect scene and the lit drawing inside it.
    typealias Made = (scene: EffectScene, drawing: MoireObservatoryLitDrawing)

    /// The levels drawn as stills, the first of each band.
    static let stills: [String] = MoireObservatoryStillTests.stills.map { $0.id }
    /// The edge of a still and the edge at which the glow is judged, pixels.
    static let size: Int = 256
    static let measureSize: Int = 1_024
    /// The glow band's width and the distance of the far backdrop, pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16

    /// The standard look of `tier`.
    static func look(_ tier: Int = 0) throws -> MoireLook { try MoireLookTable.standard.look(tier: tier) }

    /// `look` with another tier number or shimmer, through the checked `init`.
    static func changed(_ look: MoireLook, tier: Int? = nil, shimmer: Double? = nil) throws -> MoireLook {
        try MoireLook(
            tier: tier ?? look.tier, light: look.light, levels: look.levels, highLevels: look.highLevels,
            boardAlbedo: look.boardAlbedo, barAlpha: look.barAlpha, linePixels: look.linePixels,
            lineLimit: look.lineLimit, fadeFloor: look.fadeFloor, capShare: look.capShare, capLimit: look.capLimit,
            toothInner: look.toothInner, fringeVeil: look.fringeVeil, fringePower: look.fringePower,
            windowInner: look.windowInner, windowOuter: look.windowOuter,
            shimmerAmplitude: shimmer ?? look.shimmerAmplitude, rhythmAmplitude: look.rhythmAmplitude,
            beatPeriod: look.beatPeriod, changeFrames: look.changeFrames, starOut: look.starOut, starIn: look.starIn,
            palettes: look.palettes, backdrops: look.backdrops, glow: look.glow)
    }

    /// The beat at which the stars breathe lowest: three quarters of the period.
    static func lowBeat(_ look: MoireLook, _ variety: MoireVariety) -> Int {
        Int((0.75 * Double(look.beatPeriod(variety: variety))).rounded())
    }

    /// The lit drawing of `shot` without a glow, beat 0, authored camera.
    static func drawing(_ shot: MoireObservatoryShot, look: MoireLook,
                        variety: MoireVariety? = nil) throws -> MoireObservatoryLitDrawing {
        let drawing: MoireObservatoryLitDrawing = try MoireObservatoryLitDrawing(
            level: shot.level, setting: shot.setting, look: look, palette: shot.palette,
            variety: variety ?? shot.variety)
        show(shot, drawing)
        return drawing
    }

    /// The effect scene of `shot` with the look's glow, beat 0, authored camera, and its drawing.
    static func finalScene(_ shot: MoireObservatoryShot, look: MoireLook, reduceFlashing: Bool = false) throws -> Made {
        let scene: EffectScene = try MoireObservatoryLitDrawing.effectScene(
            level: shot.level, setting: shot.setting, look: look, palette: shot.palette, variety: shot.variety,
            reduceFlashing: reduceFlashing)
        guard let drawing = MoireObservatoryLitDrawing.litDrawing(of: scene) else {
            throw MissingMoireScene(what: "\(shot.id): the effect scene holds no lit drawing")
        }
        show(shot, drawing)
        return (scene, drawing)
    }

    /// Asks `drawing` for the edit frame of `shot`; nothing at rest.
    static func show(_ shot: MoireObservatoryShot, _ drawing: MoireObservatoryLitDrawing) {
        guard let edit = shot.edit else { return }
        drawing.setChange(from: shot.setting, to: edit.to, frame: edit.frame, length: edit.length)
    }

    /// One `size` × `size` frame of `host`.
    static func frame(_ host: RenderHost, size: Int = size) throws -> StillImage {
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        try #require(image.width == size && image.height == size, "\(image.width) × \(image.height), wanted \(size)")
        return image
    }

    /// Checks that `drawing` drew lit, with every part coded and no refused setting.
    static func expectLit(_ drawing: MoireObservatoryLitDrawing, _ label: String) {
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.gpuParts > 0, "\(label): lit renderers are held")
    }

    /// Destroys `host` and checks that no GPU object leaked.
    static func finish(_ host: RenderHost, _ label: String) {
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
    }

    /// Checks a finished effect scene and destroys its host.
    static func close(_ made: Made, _ host: RenderHost, _ label: String) {
        expectLit(made.drawing, label)
        #expect(made.scene.lastError == nil, "\(label): \(String(describing: made.scene.lastError))")
        finish(host, label)
    }

    /// One frame of `shot` before the glow, on its own host.
    static func plain(_ shot: MoireObservatoryShot, look: MoireLook, beat: Int = 0, contrast: Bool = false,
                      variety: MoireVariety? = nil, size: Int = size) throws -> StillImage {
        let drawing: MoireObservatoryLitDrawing = try drawing(shot, look: look, variety: variety)
        drawing.setBeat(beat)
        drawing.setIncreasedContrast(contrast)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try frame(host, size: size)
        expectLit(drawing, shot.id)
        finish(host, shot.id)
        return image
    }

    /// One frame of `shot` with the look's glow, on its own host.
    static func final(_ shot: MoireObservatoryShot, look: MoireLook, reduceFlashing: Bool = false,
                      size: Int = size) throws -> StillImage {
        let made: Made = try finalScene(shot, look: look, reduceFlashing: reduceFlashing)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let image: StillImage = try frame(host, size: size)
        #expect(made.scene.bypassEffects == (look.glow == nil), "\(shot.id): the glow runs when the tier has one")
        close(made, host, shot.id)
        return image
    }

    /// The CPU footprint of `shot` at rest under its authored camera; `isNearStars` limits it to boxes around
    /// the stars.
    static func footprint(_ shot: MoireObservatoryShot, look: MoireLook, size: Int = size,
                          isNearStars: Bool = false) throws -> MoireFootprint {
        let snapshot: MoireSceneSnapshot = try shot.snapshot(tier: look.tier)
        let view: MoireView = MoireView(snapshot: snapshot, width: size, height: size)
        return try MoireFootprint(snapshot: snapshot, level: shot.level, look: look, view: view,
                                  boxes: isNearStars ? boxes(shot.level, snapshot, view) : nil)
    }

    /// The pixels around each compiled star, mast and cap, `farRadius` wider on every side.
    static func boxes(_ level: MoireObservatoryLevel, _ snapshot: MoireSceneSnapshot,
                      _ view: MoireView) -> [(x: ClosedRange<Int>, y: ClosedRange<Int>)] {
        let matrix: Mat4 = view.camera.viewProjection(aspect: Double(view.width) / Double(view.height))
        var spans: [Int: (low: SIMD2<Double>, high: SIMD2<Double>)] = [:]
        for part in snapshot.parts where part.kind == .stars {
            for p in part.mesh.positions {
                let column: Int = Int((p.x + Double(level.width - 1) / 2).rounded())
                let row: Int = Int((p.y + Double(level.height - 1) / 2).rounded())
                let clip: Vec4 = matrix * Vec4(p, 1)
                let at: SIMD2<Double> = SIMD2<Double>((clip.x / clip.w * 0.5 + 0.5) * Double(view.width),
                                                      (0.5 - clip.y / clip.w * 0.5) * Double(view.height))
                let old: (low: SIMD2<Double>, high: SIMD2<Double>) = spans[row * level.width + column] ?? (at, at)
                spans[row * level.width + column] = (
                    SIMD2<Double>(min(old.low.x, at.x), min(old.low.y, at.y)),
                    SIMD2<Double>(max(old.high.x, at.x), max(old.high.y, at.y)))
            }
        }
        return spans.keys.sorted().compactMap { key in
            guard let span = spans[key] else { return nil }
            return (x: (Int(span.low.x) - farRadius)...(Int(span.high.x) + farRadius),
                    y: (Int(span.low.y) - farRadius)...(Int(span.high.y) + farRadius))
        }
    }

    /// The linear luminance of the pixel at index `p`.
    static func luminance(_ image: StillImage, _ p: Int) -> Double {
        FlashCounter.linearLuminance(rgba: image.rgba, offset: p * 4)
    }

    /// The largest linear luminance of `image` over `mask`; 0 without a pixel.
    static func most(_ image: StillImage, _ mask: ProjectedCoverage) -> Double {
        var most: Double = 0
        for p in 0..<mask.cells.count where mask.cells[p] { most = max(most, luminance(image, p)) }
        return most
    }

    /// The glow band of `glowing` against `plain` around the target stars of `footprint`, stars and verdict left out.
    static func band(_ glowing: StillImage, _ plain: StillImage, _ footprint: MoireFootprint) -> GlowBandStatistic {
        let parts: Set<MoireSurface> = [.mast, .star, .stray, .fault, .rod, .hoop, .redHoop]
        return ProjectedCoverage.glowBand(
            source: footprint.mask([.star]), parts: footprint.mask(parts), bandRadius: bandRadius,
            farRadius: farRadius, glowing: { (p: Int) -> Double in luminance(glowing, p) },
            plain: { (p: Int) -> Double in luminance(plain, p) })
    }

    /// The largest difference of any channel of two images of one size.
    static func largestDifference(_ a: StillImage, _ b: StillImage) -> Int {
        guard a.rgba.count == b.rgba.count else { return 255 }
        var most: Int = 0
        for i in 0..<a.rgba.count { most = max(most, abs(Int(a.rgba[i]) - Int(b.rgba[i]))) }
        return most
    }

    /// `value` with `digits` decimals.
    static func text(_ value: Double, _ digits: Int = 4) -> String { String(format: "%.\(digits)f", value) }
}

// MARK: - The still suite

/// The lit stills and what can be read in them (see the file header).
///
/// Cost: about 45 frames of 256 × 256 and 20 of 1,024 × 1,024, one host at a time. Deterministic on one runtime.
@Suite(.serialized) @MainActor struct MoireObservatoryLitStillTests {
    typealias Fixture = MoireObservatoryLitFixture
    typealias Shot = MoireObservatoryShot
    typealias Reading = MoireObservatoryStarReading

    /// The least contrast of a target star, a stray and a forbidden star with their surroundings.
    struct Bounds {
        let star: Double
        let stray: Double
        let fault: Double
        static let normal: Bounds = Bounds(star: 3.0, stray: 1.8, fault: 1.4)
        static let high: Bounds = Bounds(star: 4.5, stray: 3.0, fault: 1.8)
    }

    /// The least front pixels of a target star and of any other one at 256 px.
    static let starPixels: Int = 8
    static let otherPixels: Int = 5
    /// The least contrast of a target star and of a stray beside a rod.
    static let starBesideRod: Double = 2.2
    static let strayBesideRod: Double = 1.3
    /// The most pixels of a scene that may be taken for the outline of a cap.
    static let mostOutline: Int = 8
    /// The least band gain at tier 0 and the largest at tier 3.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The light that no pixel of a forbidden star reaches.
    static let faultLimit: Double = 0.27

    /// Checks `reading` against the visibility rule and prints it.
    static func expectFound(_ reading: Reading, _ bounds: Bounds, stars: Int, _ label: String) {
        var least: [MoireSurface: (pixels: Int, contrast: Double, rod: Double)] = [:]
        for star in reading.stars {
            let old: (pixels: Int, contrast: Double, rod: Double) = least[star.surface] ?? (.max, .infinity, .infinity)
            least[star.surface] = (min(old.pixels, star.pixels), min(old.contrast, star.contrast),
                                   min(old.rod, star.beside))
        }
        for (surface, found) in least.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            print("PROBE stars \(label) \(surface) pixels \(found.pixels) contrast \(Fixture.text(found.contrast, 3)) "
                  + "rod \(Fixture.text(found.rod, 3))")
            let isStar: Bool = surface == .star
            let bound: Double = isStar ? bounds.star : (surface == .stray ? bounds.stray : bounds.fault)
            #expect(found.pixels >= (isStar ? starPixels : otherPixels), "\(label): \(surface) \(found.pixels) px")
            #expect(found.contrast >= bound, "\(label): \(surface) contrast \(found.contrast)")
            if surface != .fault {
                #expect(found.rod >= (isStar ? starBesideRod : strayBesideRod), "\(label): \(surface) by a rod")
            }
        }
        print("PROBE star-groups \(label) \(reading.groups) of \(reading.glowing) outline \(reading.outline)")
        #expect(reading.stars.count == stars, "\(label): \(reading.stars.count) caps of \(stars) stars")
        #expect(reading.groups == reading.glowing, "\(label): \(reading.groups) bright groups")
        #expect(reading.outline <= mostOutline, "\(label): \(reading.outline) pixels beside a cap are as light as it")
    }

    /// The reading of `shot` at rest with `look`, its shimmer taken out, at the lowest breath.
    static func reading(_ shot: Shot, look: MoireLook, contrast: Bool = false) throws -> Reading {
        let even: MoireLook = try Fixture.changed(look, shimmer: 0)
        let image: StillImage = try Fixture.plain(shot, look: even, beat: Fixture.lowBeat(even, shot.variety),
                                                  contrast: contrast)
        return Reading(image, try Fixture.footprint(shot, look: even))
    }

    /// The target of `entry` as a fresh play reaches it with the witness, which must solve the level.
    static func played(_ entry: MoireObservatoryCurriculumEntry) -> MoireSetting {
        let witness: MoireWitness = MoireWitness(
            target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
            solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
            contradictsFlag: false)
        let id: String = entry.level.id
        var play: MoireObservatoryPlay = MoireObservatoryPlay(level: entry.level)
        let actions: [MoireObservatoryAction] = MoireObservatoryReplay.actions(for: witness, in: entry.level)
        #expect(actions.count == entry.moves.count + 1, "\(id): the witness's edits and the commit")
        for action in actions {
            if case .failure(let refusal) = play.apply(action) { Issue.record("\(id): refused \(refusal.reason)") }
        }
        #expect(play.outcome == .solved, "\(id): the replay solves the level")
        #expect(play.setting == entry.target, "\(id): the replay reaches the target")
        return play.setting
    }

    // MARK: Tests

    /// The five stills, each also as the last frame of its drawn witness.
    @Test func fiveStills() throws {
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        let look: MoireLook = try Fixture.look()
        var sums: String = ""
        var hexes: Set<String> = []
        for id in Fixture.stills {
            let entry: MoireObservatoryCurriculumEntry = try Shot.entry(id)
            let shot: Shot = Shot(entry: entry, setting: Self.played(entry))
            let image: StillImage = try Fixture.final(shot, look: look)
            #expect(StillProbe.litPixels(image) > 0, "\(id): an empty picture")

            // The same picture at the end of the drawn edits, with a middle frame of each drawn on the way.
            let settings: [MoireSetting] = try Shot.settings(entry, entry.moves.count)
            let length: Int = look.changeLength(variety: shot.variety)
            let made: Fixture.Made = try Fixture.finalScene(try Shot.start(id), look: look)
            let host: RenderHost = try RenderHost(scene: made.scene)
            var last: StillImage = try Fixture.frame(host)
            for number in 1..<settings.count {
                for frame in [length / 2, length] {
                    made.drawing.setChange(from: settings[number - 1], to: settings[number], frame: frame)
                    last = try Fixture.frame(host)
                }
            }
            Fixture.close(made, host, "\(id) replayed")
            #expect(last == image, "\(id): the drawn edits end in another picture")

            let hex: String = try StillProbe.record(image, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
            sums += "\(hex)  \(id).png\n"
            hexes.insert(hex)
        }
        #expect(hexes.count == Fixture.stills.count, "five different pictures")
        guard let folder else { return }
        let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
        try Data(sums.utf8).write(to: directory.appendingPathComponent("SHA256SUMS"))
    }

    /// The visibility rule on the five targets, the densest target and a start with strays.
    @Test func starsAreFoundOnScreen() throws {
        let look: MoireLook = try Fixture.look()
        var shots: [(name: String, shot: Shot)] = []
        for id in Fixture.stills + ["mo-082"] { shots.append((name: id, shot: try Shot.target(id))) }
        shots.append((name: "mo-004-start", shot: try Shot.start("mo-004")))
        var seen: Set<MoireSurface> = []
        for (name, shot) in shots {
            let reading: Reading = try Self.reading(shot, look: look)
            for star in reading.stars { seen.insert(star.surface) }
            Self.expectFound(reading, .normal, stars: MoireObservatorySky.stars(shot.level, shot.setting).count, name)
        }
        #expect(seen.contains(.star) && seen.contains(.stray), "target stars and strays were read")
    }

    /// The light the glow adds around the target stars (0.0498, 0.0473, 0.0463, 0.0457 and 0.0364 predicted).
    @Test func glowBand() throws {
        for id in Fixture.stills {
            let shot: Shot = try Shot.target(id)
            for tier in [0, 3] {
                let look: MoireLook = try Fixture.look(tier)
                let plain: StillImage = try Fixture.plain(shot, look: look, size: Fixture.measureSize)
                let glowing: StillImage = try Fixture.final(shot, look: look, size: Fixture.measureSize)
                let footprint: MoireFootprint = try Fixture.footprint(shot, look: look, size: Fixture.measureSize,
                                                                      isNearStars: true)
                let band: GlowBandStatistic = Fixture.band(glowing, plain, footprint)
                print("PROBE glow-band \(id) \(tier) \(Fixture.text(band.gain, 5)) \(band.band)")
                #expect(band.band > 0, "\(id): the band holds no pixel")
                if tier == 0 {
                    #expect(band.gain >= Self.bandGain, "\(id): band gain \(band.gain)")
                } else {
                    #expect(abs(band.gain) < Self.bandUnchanged, "\(id): tier 3 has no glow, gain \(band.gain)")
                }
            }
        }
    }

    /// Draws, prints and, with the write switch, stores the picture `name` of `shot` with the glow.
    @discardableResult
    static func drawn(_ name: String, _ shot: Shot) throws -> StillImage {
        let image: StillImage = try Fixture.final(shot, look: try Fixture.look())
        #expect(StillProbe.litPixels(image) > 0, "\(name): an empty picture")
        let hex: String = try StillProbe.record(image, id: name, folder: RegressionFixtures.stillsFolder)
        print(StillProbe.line(probe: "drawn", id: name, sha256: hex))
        return image
    }

    /// Checks that the pixels of `surface` are seen in `shot` and red.
    static func expectRed(_ surface: MoireSurface, _ shot: Shot, look: MoireLook, _ label: String) throws {
        let image: StillImage = try Fixture.plain(shot, look: look)
        let mask: ProjectedCoverage = try Fixture.footprint(shot, look: look).mask([surface])
        let found: (mean: SIMD3<Double>, pixels: Int) = mask.meanColour(rgba: image.rgba,
                                                                       decode: FlashCounter.decodeTable)
        print("PROBE red \(label) \(surface) \(found.pixels) \(Fixture.text(found.mean.x)) "
              + "\(Fixture.text(found.mean.y)) \(Fixture.text(found.mean.z))")
        #expect(found.pixels > 0, "\(label): no pixel shows the \(surface)")
        #expect(found.mean.x > 2 * found.mean.y && found.mean.x > 2 * found.mean.z, "\(label): the \(surface) is red")
    }

    /// The six pictures that are looked at: seven stars on ember, one step off, a forbidden star, too many strays, and
    /// two frames of edits.
    @Test func drawnChecks() throws {
        let look: MoireLook = try Fixture.look()
        let seven: Shot = try Shot.target("mo-066")
        let solved: StillImage = try Self.drawn("mo-066-target", seven)
        let reading: Reading = try Self.reading(seven, look: look)
        print("PROBE star-groups mo-066-target \(reading.groups) of \(reading.glowing)")
        #expect(reading.stars.count == 7 && reading.groups == 7, "seven bright groups and no more: \(reading.groups)")

        // The same sky with the first free layer turned by one step.
        let free: Int = try #require((0..<seven.level.layerCount).first { !seven.level.locked.contains($0) })
        let edit: MoireDialEdit = MoireDialEdit(layer: free, dial: .rotation,
                                                value: (seven.setting.rotations[free] + 1) % 8)
        let off: Shot = Shot(entry: seven.entry, setting: try #require(
            MoireObservatorySky.applied(seven.level, seven.setting, edit), "the step is a legal edit"))
        #expect(MoireObservatorySky.stars(off.level, off.setting)
                != MoireObservatorySky.stars(off.level, seven.setting), "the step changes the sky")
        #expect(try Self.drawn("mo-066-one-off", off) != solved, "one step changes the picture")

        // A forbidden star: a dim red cube below the glow's soft start, and a red hoop.
        let fault: Shot = try Shot.at("mo-061", "0/0,0/0,6/2")
        try Self.drawn("mo-061-forbidden", fault)
        let plain: StillImage = try Fixture.plain(fault, look: look)
        let cube: ProjectedCoverage = try Fixture.footprint(fault, look: look).mask([.fault])
        let light: Double = Fixture.most(plain, cube)
        print("PROBE forbidden-light mo-061 \(Fixture.text(light)) \(cube.count)")
        #expect(cube.count >= Self.otherPixels, "the forbidden star shows \(cube.count) px")
        #expect(light < Self.faultLimit, "the forbidden star reaches \(light)")
        let start: Double = try #require(look.glow, "tier 0 has a glow").softStart
        #expect(light < start, "a forbidden star does not glow: \(light) against \(start)")
        try Self.expectRed(.fault, fault, look: look, "mo-061")
        try Self.expectRed(.redHoop, fault, look: look, "mo-061")

        let many: Shot = try Shot.at("mo-019", "2/1,0/0")
        try Self.drawn("mo-019-too-many", many)
        try Self.expectRed(.diamond, many, look: look, "mo-019")

        for (name, shot) in [(name: "mo-010-edit-2-at-11", shot: try Shot.edit("mo-010", 2, frame: 11)),
                             (name: "mo-001-edit-1-at-15", shot: try Shot.edit("mo-001", 1, frame: 15))] {
            let image: StillImage = try Self.drawn(name, shot)
            for atEnd in [false, true] {
                #expect(try Fixture.final(shot.resting(atEnd: atEnd), look: look) != image, "\(name): a moving frame")
            }
        }
    }

    /// The rule at the weakest tier, and with increased contrast its higher bounds, no fringe and a black backdrop.
    @Test func tiersKeepEveryClue() throws {
        let shot: Shot = try Shot.target("mo-081")
        let count: Int = MoireObservatorySky.stars(shot.level, shot.setting).count
        for contrast in [false, true] {
            for tier in contrast ? [0, 3] : [3] {
                let reading: Reading = try Self.reading(shot, look: try Fixture.look(tier), contrast: contrast)
                Self.expectFound(reading, contrast ? .high : .normal, stars: count,
                                 "mo-081-tier-\(tier)\(contrast ? "-high" : "")")
            }
        }
        // Another fringe share changes the board, and nothing with increased contrast.
        let look: MoireLook = try Fixture.look()
        let own: MoireVariety = shot.variety
        let other: MoireVariety = try MoireVariety(fringeGlow: own.fringeGlow < 1 ? 1.2 : 0.8, shimmer: own.shimmer,
                                                   driftPace: own.driftPace)
        for contrast in [false, true] {
            let first: StillImage = try Fixture.plain(shot, look: look, contrast: contrast)
            let second: StillImage = try Fixture.plain(shot, look: look, contrast: contrast, variety: other)
            #expect((first == second) == contrast, "contrast \(contrast): the fringe is drawn only without it")
            guard contrast else { continue }
            var empty: [Bool] = []
            for sample in try Fixture.footprint(shot, look: look).samples { empty.append(sample.shape == -1) }
            let backdrop: ProjectedCoverage = ProjectedCoverage(size: Fixture.size, cells: empty).eroded(radius: 1)
            #expect(backdrop.count > 0, "some backdrop is seen")
            #expect(Fixture.most(first, backdrop) == 0, "the backdrop is black")
        }
    }
}
#endif
