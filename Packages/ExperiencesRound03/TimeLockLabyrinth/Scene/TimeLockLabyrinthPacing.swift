// TimeLockLabyrinthPacing — feature R03-G20-06 T-R03G2006-036 (FR-R03G2006-006; SC-R03G2006-006; spec §Edge Cases;
// research D2, D3, D13; contract specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md
// §TimeLockLabyrinthScene). What the picture is made of besides its tick, the length of one step of a level, and the
// one place of the game that asks the shared `TickPacer`.
//
// The shared pacer plays steps of 16 frames and more. This game's flash rule needs more: a level's own length is 16 …
// 20 frames, and with 16 for every level some start schedules reach a fourth flash (research D2). So a length can only
// be made through `LabyrinthStepLength`, which refuses a shorter one, and it travels in the content of the pacer's
// states. No pacing rule stands here: rests, gaps and steps are the shared pacer's.
// Pure and deterministic: frame numbers only, no clock, no random source, no UIKit.
import TimeLockLabyrinthCore
import VisualCoreParameters
import VisualCoreScenes

/// The step length of one level: 0 (every change is a cut) or at least the length of the standard look.
///
/// Range: 0 or floor … , the floor being 16 … 20 frames. Cost: O(1). Deterministic.
public struct LabyrinthStepLength: Sendable, Equatable {
    /// The frames of one step. Range: see the type. Cost: O(1). Deterministic.
    public let frames: Int

    /// The length `look` gives for `variety`.
    ///
    /// Range: any checked look and variety. Cost: O(1). Deterministic.
    /// - Throws: `setting(name: "stepLength", value:)` for 1 … floor − 1, the floor being
    ///   `LabyrinthLookTable.standard.looks[0].transitionLength(variety:)`, 16 … 20.
    public init(look: LabyrinthLook, variety: LabyrinthVariety) throws(LabyrinthInputError) {
        try self.init(frames: look.transitionLength(variety: variety), variety: variety)
    }

    /// The same check for a given count of frames.
    ///
    /// Range: 0 or at least the floor of `variety`. Cost: O(1). Deterministic.
    /// - Throws: `setting(name: "stepLength", value:)` for every other count, one below 0 too.
    public init(frames: Int, variety: LabyrinthVariety) throws(LabyrinthInputError) {
        let floor: Int = LabyrinthLookTable.standard.looks[0].transitionLength(variety: variety)
        guard frames == 0 || frames >= floor else { throw .setting(name: "stepLength", value: Double(frames)) }
        self.frames = frames
    }
}

/// Everything of the picture but its tick; the content of the pacer's states.
///
/// Range: patterns of the named level. Cost: O(gates · L) to compare. Deterministic.
public struct LabyrinthPictureContent: Sendable, Equatable {
    /// The level's id, so that a new level counts as a change. Cost: O(1). Deterministic.
    public let levelID: String
    /// The patterns drawn. Cost: O(1). Deterministic.
    public let patterns: LabyrinthPatterns
    /// The highlighted selection, or nil. Cost: O(1). Deterministic.
    public let selection: LabyrinthSelection?
    /// The highlight's gain, 0 with nothing selected. Range: 0 … 1. Cost: O(1). Deterministic.
    public let gain: Double
    /// The level's step length. Cost: O(1). Deterministic.
    public let stepLength: LabyrinthStepLength

    /// Without a selection `gain` is stored as 0: nothing is drawn with it, so it must not cause a cut.
    ///
    /// Range: any values, unchecked. Cost: O(1). Deterministic.
    public init(levelID: String, patterns: LabyrinthPatterns, selection: LabyrinthSelection?, gain: Double,
                stepLength: LabyrinthStepLength) {
        self.levelID = levelID
        self.patterns = patterns
        self.selection = selection
        self.gain = selection == nil ? 0 : gain
        self.stepLength = stepLength
    }
}

/// The game's only door to the shared `TickPacer`: it takes the step length from the wanted content.
///
/// Range: any frame number, at most 60 frames a second, which the presenter keeps; one pacer lives as long as the
/// screen, also over level changes. Cost: O(1) plus a few comparisons of the content per frame. Deterministic.
public struct LabyrinthPicturePacer: Sendable, Equatable {
    /// The shared pacer.
    private var pacer: TickPacer<LabyrinthPictureContent>

    /// The content at rest or at the end of the running step; nil before the first frame. Cost: O(1). Deterministic.
    public var shown: TickState<LabyrinthPictureContent>? { pacer.shown }

    /// A pacer with the rest and the gap of `settings`, which has drawn nothing.
    ///
    /// Range: any settings; their check keeps the shared pacer's ranges. Cost: O(1). Deterministic.
    public init(settings: LabyrinthInputSettings = .standard) {
        guard let pacer = TickPacer<LabyrinthPictureContent>(turnRest: settings.turnRest, cutGap: settings.cutGap)
        else { preconditionFailure("checked settings lie inside the ranges of the shared pacer") }
        self.pacer = pacer
    }

    /// The picture of frame `frame`. With `reduceMotion` every change is a cut (step length 0). The caller passes true
    /// under Reduce Motion and as soon as the drawing reports a `fallbackReason`.
    ///
    /// Range: any frame number, once per drawn frame. Cost: see the type. Deterministic.
    public mutating func picture(at frame: Int, wanted: TickState<LabyrinthPictureContent>,
                                 reduceMotion: Bool) -> TickPicture<LabyrinthPictureContent> {
        pacer.picture(at: frame, wanted: wanted, stepLength: reduceMotion ? 0 : wanted.content.stepLength.frames)
    }
}
