// CrystalQuarryExperience — feature 533 (R02-G24-03) T-R02G2403-002 placeholder (FR-R02G2403-008). SwiftPM refuses a
// library product whose target has no source file, so this file holds only the namespace of the framework
// `CrystalQuarryExperience` until T-R02G2403-005 replaces it with the experience's id and factory. iOS only: the Core
// builds on the host, this target needs the GL host.
#if os(iOS)
/// Builds Crystal Quarry as an experience of the one app (the factory arrives with T-R02G2403-005).
public enum CrystalQuarryExperience {}
#endif
