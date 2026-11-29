// StarlightSurveyorsExperience — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-005, 007, 008). The
// public face of the framework `StarlightSurveyorsExperience`: the experience's id and the factory the one app's
// registry calls (the same parameter list as Crystal Quarry's). Nothing moves by itself under Reduce Motion: the
// twinkle, the sparkle, the stardust and the ray pulse stand still (`u_motion` 0) and a won commit shows the
// constellations crystallized at once (crystal fraction 1); Reduce Flashing caps the glow gain and the constellations'
// blaze. iOS only: the Core builds on the host, this target needs the GL host. Replaces the namespace placeholder of
// T-R02G2503-002. Modelled on `CrystalQuarryExperience` (feature 533, as recorded at R02-G24-03).
#if os(iOS)
import StarlightSurveyorsCore
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Starlight Surveyors as an experience of the one app.
public enum StarlightSurveyorsExperience {
    /// The catalog id `r02-g25.starlight-surveyors`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: StarlightSurveyorsExperienceCore.experienceID)

    /// The experience registered as `id`; `reduceMotion` stills the twinkle, the sparkle, the stardust and the ray
    /// pulse and shows a won commit's crystal at once; `reduceFlashing` caps the glow and the blaze; `storage` is not
    /// used yet (progress is saved in a later feature).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<StarlightSurveyorsPresenter> {
        ExperienceShell(id: id, presenter: StarlightSurveyorsPresenter(reduceMotion: reduceMotion,
                                                                       reduceFlashing: reduceFlashing))
    }
}
#endif
