# Quickstart: R03-G18-05 — Wavefront Weaver look

`<export>` and `<clone>` are relative paths from the repository root to a `git archive HEAD` export and, only if needed,
an APFS clone, both outside ~/Documents. Before a build `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'`
prints nothing.

0. Model: `python3 -I -B .autonomy/private/lead-scripts/g1805/run_all.py` — two "reproduced yes" lines, no "NO", and
   `prediction digest c050673b…97ba5` (about 35 s, measured while drafting).
1. Dependency: `git grep -n -F -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" HEAD --
   docs/api/visualcore-public-api.txt` prints both lines (R03-G17-05's lift, committed in `023c1a8fc`); then plan row
   35, the shared count before this gate.
2. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverLookProbeTests` — run lengths
   per row, `PROBE codes 200 326144 0`, `PROBE lookup 24642 0`, `PROBE classes` equal to research D2.
3. Host look, twice: `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverLookTests` — equal
   `PROBE ww-look-digest c5a4dbef…74c4`; pin; then `--filter WavefrontWeaverSceneTests` (the scene pins unchanged).
4. Commit; extract `git archive HEAD` into the export; `cp -c -R External/projectm-ios/Build/ANGLEFrameworks` to the
   same place in the export.
5. Build once: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
6. Parity and safety without the write switch: `--action test --only-testing` the look, parity, safety and flat still
   suites of plan rows 18 and 19 — 20 grids ≤ 2/255, composite ≤ 2/255, uniform vectors ≤ 32, flashes ≤ 3, 0 leaks; the
   five printed flat digests equal `docs/apps/wavefront-weaver/stills/ios27/SHA256SUMS`.
7. Lit stills alone, with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell to the export's
   `docs/apps/wavefront-weaver/stills-lit/ios27`; class order and glow band on unstored 512-px draws.
8. Copy the five PNGs, write `SHA256SUMS` with `shasum -a 256`, run plan rows 21 and 22 (`maxdiff 0/255`, `SHA256SUMS:
   ok (5 stills)`; a missing ok line is a failure).
9. CI group c's committed filter alone
   (`PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver`), ≤ 459 s, else the heaviest game
   moves to a new group h; then docs, script tests a, b, c alone, converge, catalog check last.

Every iOS 26.5 run and still belongs to X-R03-G18. Device work waits for `python3 scripts/migration_ledger.py
guard-device` (ImplementationLock-100); D3 is never updated from iPadOS 26.5.
