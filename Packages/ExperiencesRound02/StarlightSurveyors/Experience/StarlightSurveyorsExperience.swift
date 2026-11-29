// StarlightSurveyorsExperience — feature 543 (R02-G25-03) T-R02G2503-002 placeholder (FR-R02G2503-008). SwiftPM refuses
// a library product whose target has no source file, so this file holds only the namespace of the framework
// `StarlightSurveyorsExperience` until T-R02G2503-005 replaces it with the experience's id and factory. iOS only: the
// Core builds on the host, this target needs the GL host.
#if os(iOS)
/// Builds Starlight Surveyors as an experience of the one app (the factory arrives with T-R02G2503-005).
public enum StarlightSurveyorsExperience {}
#endif
