// CrystalQuarryExperience — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-005, 007, 008). The public face of
// the framework `CrystalQuarryExperience`: the experience's id and the factory the one app's registry calls (the same
// parameter list as Erosion Painter's). Nothing moves by itself under Reduce Motion: the dashes, the sparkle and the
// dust stand still (`u_motion` 0) and a commit shows the lifted pieces risen at once (lift fraction 1); Reduce
// Flashing caps the glow gain and the gems' blaze. iOS only: the Core builds on the host, this target needs the GL
// host. Replaces the namespace placeholder of T-R02G2403-002. Modelled on `ErosionPainterExperience` (feature 523, as
// recorded at R02-G23-03).
#if os(iOS)
import CrystalQuarryCore
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Crystal Quarry as an experience of the one app.
public enum CrystalQuarryExperience {
    /// The catalog id `r02-g24.crystal-quarry`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: CrystalQuarryExperienceCore.experienceID)

    /// The experience registered as `id`; `reduceMotion` stills the dashes, the sparkle and the dust and shows a
    /// commit's lift at once; `reduceFlashing` caps the glow and the blaze; `storage` is not used yet (progress is
    /// saved in a later feature).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<CrystalQuarryPresenter> {
        ExperienceShell(id: id, presenter: CrystalQuarryPresenter(reduceMotion: reduceMotion,
                                                                  reduceFlashing: reduceFlashing))
    }
}
#endif
