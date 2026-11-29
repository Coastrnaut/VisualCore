// ErosionPainterExperience - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-005, 007, 008). The public face of
// the framework `ErosionPainterExperience`: the experience's id and the factory the one app's registry calls (the same
// parameter list as Mycelium Architect's). Nothing moves by itself under Reduce Motion: the water dashes, the falling
// rain, the weather and the sky drift stand still (`u_motion` 0), and the shown epoch never advances by time; Reduce
// Flashing caps the glow gain. iOS only: the Core builds on the host, this target needs the GL host. Replaces the
// namespace placeholder of T-R02G2303-002. Modelled on `MyceliumArchitectExperience` (feature 513).
#if os(iOS)
import ErosionPainterCore
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Erosion Painter as an experience of the one app.
public enum ErosionPainterExperience {
    /// The catalog id `r02-g23.erosion-painter`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: ErosionPainterExperienceCore.experienceID)

    /// The experience registered as `id`; `reduceMotion` stills the dashes, the rain, the weather and the sky drift;
    /// `reduceFlashing` caps the glow; `storage` is not used yet (progress is saved in a later feature).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<ErosionPainterPresenter> {
        ExperienceShell(id: id, presenter: ErosionPainterPresenter(reduceMotion: reduceMotion,
                                                                   reduceFlashing: reduceFlashing))
    }
}
#endif
