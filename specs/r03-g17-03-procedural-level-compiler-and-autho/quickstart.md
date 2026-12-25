# Quickstart: R03-G17-03 — Photon Orchard curriculum

Prerequisites: the repository at or after the R03-G17-03 implement commits; Xcode with the iOS 27.2 and 26.5
simulator runtimes (`python3 scripts/verify_environment.py`).

1. The lift: `timeout 540 swift test --package-path Packages/VisualCore` → `LatticeSymmetryTests` pass on the 14 box
   sizes; `python3 scripts/check_public_api.py` → PASS (the baseline holds the 7 `LatticeSymmetry` lines).
2. Probe (prints per-band attempts, rejections, repairs, moves, solver work, certificates, trace-level builds, key
   time and seconds; checks walk = trace on every draft):
   `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardProbeTests` → every band
   accepts candidates.
3. Write the resource (only when the compiler changed):
   `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03
   --filter PhotonOrchardProbeTests/writeCurriculum`.
4. Verify: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests` → 100
   levels, each unique with a re-checked certificate, brute force and `certify`, digest equal to the pin (while the
   pin reads "RECORD" the log shows `PROBE curriculum-digest <value>`), resource byte-equal to a fresh compile (each
   band in one case, one slot per band through `compileSlot`).
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardCoreTests
   --result-name r03g1703-core-27` (then `sim-26.5`, `r03g1703-core-26`) → pass with the same digest.
6. Earlier curricula unchanged: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   CurriculumTests`.

Contract: [curriculum.md](contracts/curriculum.md); data: [data-model.md](data-model.md); design and checks:
[plan.md](plan.md).
