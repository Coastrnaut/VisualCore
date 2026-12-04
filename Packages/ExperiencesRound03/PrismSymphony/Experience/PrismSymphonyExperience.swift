// PrismSymphonyExperience — feature R03-G03-10 T-R03G0310-010 (agent F) (FR-R03G0310-002; research R7; contract
// specs/r03-g03-10-implementation-lock-and-device-read/contracts/api.md). The public face of the framework
// `PrismSymphonyExperience`: the experience's id and the factory the one app's registry calls (the same parameter
// list as Ripple Clockwork's). Under Reduce Motion the solve celebration is the reduced ramp and the beat holds at 0;
// Reduce Flashing caps the celebration glow and selects the glow graph with the shared flash limiter. iOS only: the
// Core and the Scene build on the host, this target needs the GL host. Modelled on `RippleClockworkExperience`
// (R03-G02-10).
#if os(iOS)
import PrismSymphonyScene
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Prism Symphony as an experience of the one app.
public enum PrismSymphonyExperience {
    /// The catalog id text, `r03-g03.prism-symphony` (also the engine's digest domain).
    static let rawID: String = "r03-g03.prism-symphony"

    /// The catalog id `r03-g03.prism-symphony`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: rawID)

    /// The experience registered as `id`; `reduceMotion` gives the reduced celebration ramp and holds the beat;
    /// `reduceFlashing` caps the celebration glow and limits flashes; `storage` is not used (the engine's snapshot
    /// carries the progress and the kept solutions, R03-G03-08).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<PrismSymphonyPresenter> {
        ExperienceShell(id: id, presenter: PrismSymphonyPresenter(reduceMotion: reduceMotion,
                                                                  reduceFlashing: reduceFlashing))
    }
}
#endif
