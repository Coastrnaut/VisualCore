# Research: UA-F12 — ImplementationLock-100

## 0. Read-only audit of the named sources (2026-11-30)

Every name below was opened and read; the plan uses only these.

- **`scripts/verify_experiences.py`** (1,821 lines, UA-F09). `main()` parses `--only`, `--skip`, `--scenario`,
  `--runtime`, `--kind`, `--audits`, `--self-test`, `--dry-run`, `--fresh`, `--max-seconds`; it requires `--only`,
  `--audits` or `--self-test`. `Driver(root, run, clock, sleep, now, out, pid_alive, pid, max_seconds, fresh, kind)`
  takes an injected command runner (`run`) and clock, so the script tests drive it without a simulator
  (`VerifyDriverTests` in `scripts/test_scripts.py` with a fake runner). The driver holds `.autonomy/verify/lock`
  (one run at a time), keeps `.autonomy/verify/state.json` (`pending()` returns every scenario when `fresh`), builds
  the app once into `APP_DERIVED = "Build/DerivedData/verify"`, writes `docs/verification/<id>/summary-<runtime>.json`
  and validates records through `scripts/check_evidence.py`. `run_audits(root, run, out, records, files, only)` runs
  markers, raster, reducer bypass, content counts, direct GL, network and (not yet) entitlement audits. `plan(only,
  skip, scenarios, registrations)` builds the per-experience work list from `Catalog/registrations.json`.
- **`scripts/migration_ledger.py`** (713 lines). `LOCK = "ImplementationLock-100"`; gates `LOCK-FREE-50` (the 50
  free `X-` gates, UA-F10, UA-F11, UA-F12), `LOCK-PREMIUM-50` (the 50 premium `X-` gates, `LOCK-FREE-50`, UA-F08) and
  `ImplementationLock-100` (both locks, UA-F13) of kind `lock`. `cmd_seal` writes
  `.autonomy/migration/evidence/<gate>[.rN].json` with `revision` (`git rev-parse HEAD`); `cmd_record` takes the last
  evidence file and accepts any gate with a passing check — it reads no manifest. `cmd_guard_device` exits 1 unless
  `ImplementationLock-100` is pass; `validate()` reports device gates recorded before the lock and evidence files
  changed after recording; `cmd_run_check` runs a command with a timeout and writes the attestation and log.
- **`scripts/xcodebuild_package.py`**: derived data is fixed at `Build/DerivedData/<package>-<destination>`; result
  bundles go to `.autonomy/xcresults/<name>.xcresult`. **`scripts/xcodebuild_app.py`** has `--derived-data` (default
  `Build/DerivedData/app-<tag>`). **`scripts/release_check.py`**: `UI_CHUNKS` (a1 … h4), `app-build-for-testing-ios27`,
  `app-unit-ios27`, `app-ui-ios27-<chunk>`, `app-release-build`, `app-release-symbols` (`check_release_symbols.py
  --app <built> --forbid …`).
- **Shaders**: compiled and checked by the `VisualCoreRendering` package tests (`ShaderProgramTests`,
  `ShaderBundleTests`, `ShaderHashParityTests`, `SDFShaderParityTests` …) on the simulator, and each experience's own
  package tests; there is no separate offline shader tool.
- **Catalog**: `docs/catalog/experience-catalog.json` lists 300 experiences with `tier` `free` (50), `premium` (50)
  or `premium-backlog` (200); the launch scope is `free` plus `premium`. `Catalog/registrations.json` holds the
  experiences registered in the app (50 today, all free).
- **Legacy**: `Tools/python/desktop_runbook.py` `manifest_verified()` required a 25-row
  `docs/verification/full-suite-implementation.json`; the gate is superseded and never recorded.
- **Ignored paths** (`.gitignore`): `Build/`, `DerivedData/`, `.autonomy/verify/`.
- **Script tests**: per-tool tests live in `scripts/tests/test_<tool>.py`, collected by `scripts/test_scripts.py`
  (feature 196).

## Decisions

- **R1 — Where the lock lives.** Decision: a lock mode in `verify_experiences.py` (`--lock free|premium|all` with
  `--plan`, `--piece`, `--next`, `--manifest`, `--dry-run`) plus a new shared module `scripts/lock_manifest.py` (pure
  functions: the piece plan, the manifest schema, writing, validation, staleness). Rationale: the brief names the
  driver; the validation must be shared by the driver and the ledger tool (clarification Q5). Alternatives: a new
  driver script (rejected: the brief names `verify_experiences.py --lock`); validation inside the ledger only
  (rejected: the driver could write manifests the ledger refuses).
- **R2 — Pieces.** Decision, in order: `prepare`; `host-visualcore`; `rendering-27`, `rendering-26` (the
  `VisualCoreRendering` package tests, which compile and check every shared shader); `app-build` (the one Debug app
  build into the lock's derived data); per experience `<id>/host` (its package's host tests filtered to its targets),
  `<id>/package-27`, `<id>/package-26` (its Core and Experience test targets on the simulator), `<id>/scenarios-27a`,
  `<id>/scenarios-27b`, `<id>/scenarios-26a`, `<id>/scenarios-26b` (its scenario set without endurance, `--fresh`, in
  two halves per runtime: `a` the first ceil(n/2) in manifest order, `b` the rest); `app-unit`; one `ui-<chunk>` per UI
  chunk; `audits`; `release`. Each piece is one command under 540 s; a piece too long for that is split, never given a
  higher limit (measured during implement on 2026-11-30: one runtime's whole Starlight Surveyors set with a cold app
  build took 590 s and timed out, with a warm build 538.8 s; hence `app-build` and the halves). Rationale: FR-U12-004,
  FR-U12-006; mirrors the `X-` gates.
- **R3 — Freshness.** Decision: an environment variable `VISUALCORE_DERIVED_ROOT` (default `Build/DerivedData`)
  read by `xcodebuild_package.py`, `xcodebuild_app.py` (default of `--derived-data`) and `verify_experiences.py`
  (`APP_DERIVED`); the lock sets it to `Build/DerivedData/lock-<set>`. `prepare` deletes that folder and
  `.autonomy/verify/lock-<set>/`, records commit and tree in `.autonomy/verify/lock-<set>/state.json`, and checks
  cleanliness, submodule pins and both runtimes. Rationale: X-gate caches stay untouched; nothing earlier is reused.
- **R4 — Staleness.** Decision: the manifest stores `source_trees` (`git rev-parse HEAD:<path>` for `Apps`,
  `Packages`, `Catalog`, `Configs`, `project.yml`) and `submodules` (`git submodule status` commits of
  `External/projectm-ios`, `Vendor/angle`); stale when any differs at HEAD (clarification Q4).
- **R5 — Recording.** Decision: `cmd_record` for a gate of kind `lock` loads the manifest named for the gate
  (`lock-free-50.json`, `lock-premium-50.json`, `implementation-lock-100.json`), calls
  `lock_manifest.validate(manifest, root, gate)` and requires `manifest.commit == evidence.revision`; `validate()`
  re-validates every recorded lock and reports staleness; `cmd_guard_device` also refuses a stale lock.
- **R6 — Real run in this feature.** Decision (clarification Q2): plan and dry run of the free set; real `prepare`,
  `r02-g25.starlight-surveyors` pieces (host, package-27, package-26, scenarios-27, scenarios-26), `audits` and
  `release`, as run-checks of UA-F12. The full free run is `LOCK-FREE-50`'s evidence.
- **R7 — Purchase scenarios.** Decision: a premium entry must carry `purchase` results (`locked-without-entitlement`,
  `opens-with-entitlement`) pass on both runtimes; the scenario names come from UA-F08 and are fixtures until then.
- **R8 — Pending hardware.** Decision: allowed capabilities `microphone-input-quality`, `haptics`,
  `frame-pacing-thermal`, `ipad-multi-window`, `display-layout`, each with a `device_task` id; anything else fails.
- **R9 — No Swift change.** Decision: no VisualCore or app source changes; no API baseline update; the reference
  regression still runs in two chunks as the gate's no-breakage proof.
