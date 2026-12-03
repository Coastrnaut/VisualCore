// HarmonicHelixExperience — feature R03-G01-10 T-R03G0110-009 (agent C) (FR-R03G0110-002; research R2; contract
// specs/r03-g01-10-implementation-lock-and-device-read/contracts/api.md). The public face of the framework
// `HarmonicHelixExperience`: the experience's id and the factory the one app's registry calls (the same parameter list
// as Starlight Surveyors'). Under Reduce Motion the solve celebration is the reduced ramp and the spin stands still at
// the golden spin tick; Reduce Flashing caps the celebration glow and adds the shared flash limiter. iOS only: the Core
// and the Scene build on the host, this target needs the GL host. Modelled on `StarlightSurveyorsExperience`
// (feature 543, R02-G25-03).
#if os(iOS)
import HarmonicHelixScene
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Harmonic Helix as an experience of the one app.
public enum HarmonicHelixExperience {
    /// The catalog id text, `r03-g01.harmonic-helix` (also the engine's digest domain).
    static let rawID: String = "r03-g01.harmonic-helix"

    /// The catalog id `r03-g01.harmonic-helix`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: rawID)

    /// The experience registered as `id`; `reduceMotion` stills the spin and gives the reduced celebration ramp;
    /// `reduceFlashing` caps the celebration glow and limits flashes; `storage` is not used (the engine's snapshot
    /// carries the progress, R03-G01-08).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<HarmonicHelixPresenter> {
        ExperienceShell(id: id, presenter: HarmonicHelixPresenter(reduceMotion: reduceMotion,
                                                                  reduceFlashing: reduceFlashing))
    }
}
#endif
