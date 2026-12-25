# Quickstart: R03-G18-03 — Wavefront Weaver curriculum

Prerequisites: the repository at or after the R03-G18-03 implement commit; Xcode with the iOS 27.2 and 26.5 simulator
runtimes (`python3 scripts/verify_environment.py`).

1. Probe (prints each band as it finishes: attempts, acceptances, rejections, repairs, moves, solver work,
   certificates, drafts checked and seconds, beside the model's figures; checks the pair rule, the node helper and
   the first listed move on every draft):
   `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests` → every
   band accepts candidates (until 20 per band). The one-off 1,000-attempt grounding:
   `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03
   --filter WavefrontWeaverProbeTests`.
2. Write the resource (only when the compiler changed):
   `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03
   --filter WavefrontWeaverProbeTests/writeCurriculum` → `PROBE compile band <b> …` per band, the digest,
   `PROBE curriculum-model-digest equal|differ` and every digest line.
3. Verify: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` →
   100 levels, each unique with a re-checked certificate, the plain placement count, the plain breadth-first depth
   and `certify`, digest equal to the pin (while the pin reads "RECORD" the log shows `PROBE curriculum-digest
   <value>`), resource byte-equal to a fresh compile (each band in one case, one slot per band through
   `compileSlot`).
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverCoreTests
   --result-name r03g1803-core-27` (then `sim-26.5`, `r03g1803-core-26`) → pass with the same digest.
5. Earlier curricula unchanged: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   CurriculumTests`; VisualCore API unchanged: `python3 scripts/check_public_api.py`.

Contract: [curriculum.md](contracts/curriculum.md); data: [data-model.md](data-model.md); design and checks:
[plan.md](plan.md).
