// StarlightSurveyorsLights — feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-004, 007; clarification Q3;
// research R5, R6, R7, R8). The presenter's eased light levels of Starlight Surveyors (data-model.md: "glow 0.7
// playing, 1 won, 0.35 failed (stage `failed`, or `result` with a failure); won 1 once won, else 0; a shell 1 while
// `glowItems` lists its element (every drawn designated star inside the viewport, every held lens, every ray tube of a
// drawn pair, after a won commit every constellation line), else 0; a started fade finishes before turning back under
// Reduce Flashing; the first frame settles"). The glow is multiplied by the scene into the glow gain; the won level
// into `StarlightSurveyorsShaders.wonLight(won: true, limit:)`, passed as `u_won` to the instrument and glow programs,
// so the blaze of the constellation lines and held lenses, the rings' radiance and the won glow fade together; and one
// level per glow shell (`StarlightSurveyorsShellKey`: designated star, held lens, ray tube, constellation line), passed
// to `StarlightSurveyorsSceneGeometry.glow(_:tier:shells:)` as each shell's factor.
//
// A shell's target is the factor the scene draws today: 1 while ``StarlightSurveyorsSceneGeometry/glowKeys(_:)`` lists
// its element, else 0. The glow targets 0.35 only on the play's failure (stage `failed`, or `result` with a failure),
// never on the snapshot's `failure` alone, which is the report's prediction while playing: an action that would make a
// commit fail or win does not change the glow.
//
// Each level moves linearly toward its target by the frame clock's elapsed time between drawn frames (a plain Double),
// never by the presentation time (which Reduce Motion holds still), so the fades finish under Reduce Motion too. Every
// fade, from the level where it starts to the value it heads for, takes exactly the duration: 0.15 s normally and 0.45
// s under Reduce Flashing (with a fixed fade time every fade of more than half an element's range lasts 0.45 s ≥ 0.4 s,
// and a level crosses the middle of its range at most once per fade, so at most 3 times a second at 60 Hz). Normally
// the heading follows the target at once, starting a new fade from where the level is. Under Reduce Flashing a level
// that has started moving finishes the fade to the value it is heading for before it may turn back, so a target that
// flickers faster than the fade (a star taken in and out of the viewport, a lens held and released, a lock and unlock,
// a failed commit undone and redone, a level change, each every frame) cannot make a level blink. The first step (no
// snapshot seen yet) settles at once; afterwards every change fades, and a step whose elapsed time is 0, negative or
// non-finite takes the new targets but moves no level. `settle(to:)` jumps explicitly: the presenter settles on its
// first frame and on a frame whose clock does not move forward.
//
// Shells are keyed by their element, so a shell that appears starts at 0 and fades in, and a shell whose element no
// longer glows fades out toward 0 and is dropped once it rests there; a turn that reorders the drawn stars keeps each
// level on its element. The glow's range for the flash measure is 0 … 1: its midpoint 0.5 lies between the failed 0.35
// and the playing 0.7. The state and the digest never see these levels; they are presentation only and pure. No clock,
// no random source: the caller passes the elapsed time. Modelled on `CrystalQuarryLights` (feature 536).
import Foundation

/// The element a glow shell surrounds: the key of its eased level (feature 546, presentation only).
public enum StarlightSurveyorsShellKey: Sendable, Hashable {
    /// The annulus around the designated star `star` of a drawn pair of checkpoint `checkpoint` inside the viewport.
    case designatedStar(checkpoint: Int, star: Int)
    /// The band along lens `index` (its index in the level's lenses) while it is held.
    case heldLens(Int)
    /// The band along the ray tube of the drawn pair of checkpoint `checkpoint` and star `star`.
    case rayTube(checkpoint: Int, star: Int)
    /// The band along constellation line `line` (its index in `constellationLines(checkpoint:)`) of checkpoint
    /// `checkpoint`, glowing after a won commit.
    case constellationLine(checkpoint: Int, line: Int)
}

/// The eased light levels of Starlight Surveyors' glow, won blaze and glow shells (presentation only).
public struct StarlightSurveyorsLights: Sendable, Equatable {
    /// One linear fade: the level it started at, the value it heads for and the share of the duration done.
    struct Fade: Sendable, Equatable {
        /// The level when the fade began.
        var start: Double
        /// The value the fade heads for.
        var heading: Double
        /// The share of the duration elapsed, 0 … 1 (1: done, the level is the heading).
        var progress: Double

        /// A finished fade resting at `value`.
        static func resting(_ value: Double) -> Fade { Fade(start: value, heading: value, progress: 1) }

        /// Whether the fade has finished (within a rounding tolerance).
        var isDone: Bool { progress >= 1 - StarlightSurveyorsLights.tolerance }

        /// The current level: the heading once done, else the linear mix of start and heading, clamped to 0 … 1.
        var level: Double {
            if isDone { return heading }
            return min(max(start + (heading - start) * progress, 0), 1)
        }

        /// Whether the fade has finished at `value`.
        func rests(at value: Double) -> Bool { isDone && heading == value }
    }

    /// The light targets of one snapshot.
    struct Targets: Sendable, Equatable {
        /// The glow target.
        var glow: Double
        /// The won level target.
        var won: Double
        /// The target of every shell that glows in the snapshot (each 1); a shell not listed targets 0.
        var shells: [StarlightSurveyorsShellKey: Double]

        /// The targets of `snapshot`: the glow ``glowWon`` once won (``isWon(_:)``), ``glowFailed`` once failed
        /// (``isFailed(_:)``), ``glowPlaying`` otherwise; the won level 1 once won, else 0; the shells of
        /// ``shellTargets(_:)``.
        init(_ snapshot: StarlightSurveyorsSceneSnapshot) {
            let isWon: Bool = StarlightSurveyorsLights.isWon(snapshot)
            if isWon {
                glow = StarlightSurveyorsLights.glowWon
            } else if StarlightSurveyorsLights.isFailed(snapshot) {
                glow = StarlightSurveyorsLights.glowFailed
            } else {
                glow = StarlightSurveyorsLights.glowPlaying
            }
            won = isWon ? 1 : 0
            shells = StarlightSurveyorsLights.shellTargets(snapshot)
        }

        /// The targets of the dark lights before the first snapshot: everything 0, no shells.
        init() {
            glow = 0
            won = 0
            shells = [:]
        }

        /// The target of shell `key`: 1 when it glows, else 0.
        func target(_ key: StarlightSurveyorsShellKey) -> Double { shells[key] ?? 0 }
    }

    /// The time every fade takes normally, in seconds.
    public static let normalDuration = 0.15
    /// The time every fade takes under Reduce Flashing, in seconds.
    public static let reducedFlashDuration = 0.45
    /// The glow while the play is neither won nor failed.
    public static let glowPlaying = 0.7
    /// The glow once the play is won.
    public static let glowWon = 1.0
    /// The glow once the play has failed.
    public static let glowFailed = 0.35
    /// The rounding tolerance for a finished fade.
    static let tolerance = 1e-9

    /// Whether Reduce Flashing is on (slower fades that finish before they turn back).
    public let reducedFlash: Bool
    /// The glow, ``glowFailed`` … ``glowWon`` at rest (0 before the first snapshot).
    public private(set) var glow: Double
    /// The won level, 0 … 1.
    public private(set) var won: Double
    /// The level of every shell that glows or is still fading out, each 0 … 1 (empty before the first snapshot); the
    /// scene's shell factors (`StarlightSurveyorsSceneGeometry.glow(_:tier:shells:)`).
    public private(set) var shells: [StarlightSurveyorsShellKey: Double]

    /// The fade of the glow.
    private var glowFade: Fade
    /// The fade of the won level.
    private var wonFade: Fade
    /// The fade of every shell that glows or is fading out.
    private var shellFades: [StarlightSurveyorsShellKey: Fade]
    /// The targets of the last snapshot.
    private var targets: Targets
    /// Whether a snapshot has been seen (the first step settles).
    private var started: Bool

    /// Dark lights (every level 0, no shells) with the fade time for `reducedFlash`; the first ``settle(to:)`` or
    /// ``step(toward:elapsed:)`` settles them to its snapshot.
    public init(reducedFlash: Bool) {
        self.reducedFlash = reducedFlash
        glow = 0
        won = 0
        shells = [:]
        glowFade = Fade.resting(0)
        wonFade = Fade.resting(0)
        shellFades = [:]
        targets = Targets()
        started = false
    }

    /// Whether `snapshot` shows a won play: stage `won`, or stage `result` without a failure
    /// (`StarlightSurveyorsSceneSnapshot.isWon`).
    static func isWon(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Bool { snapshot.isWon }

    /// Whether `snapshot` shows a failed play: stage `failed`, or stage `result` with a failure (the result after a
    /// failed commit). The report's predicted failure that the snapshot carries while the level is under way does not
    /// count: only the commit ends a level.
    static func isFailed(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Bool {
        snapshot.stage == .failed || (snapshot.stage == .result && snapshot.failure != nil)
    }

    /// The shells that glow in `snapshot`, each at 1 — exactly the shells the glow mesh draws today
    /// (``StarlightSurveyorsSceneGeometry/glowKeys(_:)``).
    static func shellTargets(_ snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsShellKey: Double] {
        var result: [StarlightSurveyorsShellKey: Double] = [:]
        for key in StarlightSurveyorsSceneGeometry.glowKeys(snapshot) { result[key] = 1 }
        return result
    }

    /// The time every fade takes with the current setting, in seconds.
    var duration: Double { reducedFlash ? Self.reducedFlashDuration : Self.normalDuration }

    /// Whether every level rests at the target of the last snapshot with no fade under way (no shell still fading out).
    public var isSettled: Bool {
        guard glowFade.rests(at: targets.glow), wonFade.rests(at: targets.won),
              shellFades.count == targets.shells.count else { return false }
        for (key, fade) in shellFades where !fade.rests(at: targets.target(key)) { return false }
        return true
    }

    /// Moves every level toward its target for `snapshot` by `elapsed` seconds of its fade (each fade lasts
    /// ``normalDuration`` or ``reducedFlashDuration``). `elapsed` is the frame clock's time since the last drawn frame
    /// as a plain Double, not the presentation time; a negative or non-finite `elapsed` counts as 0, so such a frame
    /// takes the new targets but moves no level. Under Reduce Flashing a level mid-fade keeps heading for the value it
    /// started toward. A shell new to the snapshot starts at 0; a shell that no longer glows fades toward 0 and is
    /// dropped once it rests there. The first snapshot settles instead; later ones fade.
    public mutating func step(toward snapshot: StarlightSurveyorsSceneSnapshot, elapsed: Double) {
        guard started else {
            settle(to: snapshot)
            return
        }
        let time: Double = elapsed.isFinite ? max(elapsed, 0) : 0
        let share: Double = time / duration
        targets = Targets(snapshot)
        glowFade = advance(glowFade, target: targets.glow, share: share)
        wonFade = advance(wonFade, target: targets.won, share: share)
        var keys: Set<StarlightSurveyorsShellKey> = Set(shellFades.keys)
        for key in targets.shells.keys { keys.insert(key) }
        var fades: [StarlightSurveyorsShellKey: Fade] = [:]
        for key in keys {
            let current: Fade = shellFades[key] ?? Fade.resting(0)
            let next: Fade = advance(current, target: targets.target(key), share: share)
            if targets.shells[key] == nil && next.rests(at: 0) { continue }
            fades[key] = next
        }
        shellFades = fades
        publish()
    }

    /// Jumps every level to its target for `snapshot` (shells that no longer glow are dropped): used for the first
    /// frame, so the scene does not fade in from dark.
    public mutating func settle(to snapshot: StarlightSurveyorsSceneSnapshot) {
        targets = Targets(snapshot)
        glowFade = Fade.resting(targets.glow)
        wonFade = Fade.resting(targets.won)
        var fades: [StarlightSurveyorsShellKey: Fade] = [:]
        for (key, value) in targets.shells { fades[key] = Fade.resting(value) }
        shellFades = fades
        started = true
        publish()
    }

    /// Copies the fades' current levels into the public levels.
    private mutating func publish() {
        glow = glowFade.level
        won = wonFade.level
        var levels: [StarlightSurveyorsShellKey: Double] = [:]
        for (key, fade) in shellFades { levels[key] = fade.level }
        shells = levels
    }

    /// One level's fade toward `target`: normally a changed target starts a new fade from the current level; under
    /// Reduce Flashing only a finished fade may take a new heading. The fade then advances by `share` of its duration.
    private func advance(_ fade: Fade, target: Double, share: Double) -> Fade {
        var next: Fade = fade
        if next.heading != target && (!reducedFlash || next.isDone) {
            let level: Double = fade.level
            next = level == target ? Fade.resting(target) : Fade(start: level, heading: target, progress: 0)
        }
        if next.isDone { return Fade.resting(next.heading) }
        next.progress = min(next.progress + share, 1)
        return next.isDone ? Fade.resting(next.heading) : next
    }

    /// The largest number of times any one element crosses half its range (0.5) within a one-second window.
    ///
    /// `samples` holds one vector of levels per frame, taken every `1 / frameRate` seconds, each element normalised to
    /// 0 … 1 over its own range. A crossing is a strict pass through 0.5: the level's side (below or above 0.5)
    /// changes, a level of exactly 0.5 keeping the side it came from. For each element the crossings are counted in
    /// every window of `frameRate` (rounded, at least 1) consecutive steps — the whole run when it is shorter — and the
    /// largest count over elements and windows is returned. Fewer than two samples give 0; only the elements present in
    /// every sample are measured.
    public static func maxHalfRangeCrossingsPerSecond(_ samples: [[Double]], frameRate: Double) -> Double {
        guard samples.count >= 2 else { return 0 }
        let window: Int = frameRate.isFinite ? max(Int(frameRate.rounded()), 1) : 1
        var width: Int = samples[0].count
        for sample in samples { width = min(width, sample.count) }
        var best: Int = 0
        for element in 0..<width {
            var flags: [Int] = []
            flags.reserveCapacity(samples.count - 1)
            var side: Int = samples[0][element] > 0.5 ? 1 : (samples[0][element] < 0.5 ? -1 : 0)
            for frame in 1..<samples.count {
                let value: Double = samples[frame][element]
                let now: Int = value > 0.5 ? 1 : (value < 0.5 ? -1 : side)
                flags.append(side != 0 && now != side ? 1 : 0)
                if now != 0 { side = now }
            }
            var count: Int = 0
            for index in 0..<flags.count {
                count += flags[index]
                if index >= window { count -= flags[index - window] }
                best = max(best, count)
            }
        }
        return Double(best)
    }

    /// The shortest time, in seconds, that any element takes for a complete one-way change of more than half its range.
    ///
    /// `samples` are normalised as for ``maxHalfRangeCrossingsPerSecond(_:frameRate:)``. Each element's samples are
    /// split into fades: maximal runs of consecutive frame steps that all move the level the same way (a step of no
    /// change ends a run). A fade whose total change exceeds 0.5 counts, and its time is its number of steps divided by
    /// `frameRate`. A fade still moving at the last sample is unfinished and is skipped. Returns `.infinity` when no
    /// element makes such a change (or the frame rate is not positive and finite); only the elements present in every
    /// sample are measured.
    public static func shortestHalfRangeChange(_ samples: [[Double]], frameRate: Double) -> Double {
        guard samples.count >= 2, frameRate.isFinite, frameRate > 0 else { return .infinity }
        var width: Int = samples[0].count
        for sample in samples { width = min(width, sample.count) }
        var shortest: Double = .infinity
        for element in 0..<width {
            var direction: Int = 0
            var start: Double = samples[0][element]
            var steps: Int = 0
            for frame in 1..<samples.count {
                let before: Double = samples[frame - 1][element]
                let after: Double = samples[frame][element]
                let sign: Int = after > before ? 1 : (after < before ? -1 : 0)
                if sign != direction {
                    if direction != 0 && abs(before - start) > 0.5 {
                        shortest = min(shortest, Double(steps) / frameRate)
                    }
                    direction = sign
                    start = before
                    steps = 0
                }
                if sign != 0 { steps += 1 }
            }
        }
        return shortest
    }
}
