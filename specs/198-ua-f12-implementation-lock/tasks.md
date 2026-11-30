# Tasks: UA-F12 — ImplementationLock-100: independent verification of all 100 experiences

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/lock-cli.md](contracts/lock-cli.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate UA-F12 --name <check> -- <command>`. Commit after each
task with its check record (no trailers). Tests are written before the code they prove. Agents draft only their own
files in isolated copies; the lead owns `scripts/verify_experiences.py`, `scripts/migration_ledger.py`,
`scripts/test_scripts.py`, `Auto-Creator.md`, every run and every retest, and installs agent drafts. VisualCore packages
do not change (research R9): no API-baseline or documented-API task unless a task below changes a package, in which
case T-U12-021 applies. Device-only items: none, so no {device} task. Owner-only items: none, so no {owner} task.

## Phase 1: Setup

- [X] T-U12-001 Baseline before changes: `--name baseline-scripts -- python3 scripts/test_scripts.py` (run alone) and — Verified 2026-11-30: Verified 2026-11-30: run-checks UA-F12/baseline-scripts (test_scripts.py, run alone) and baseline-ledger (migration_ledger.py validate) exit=0; research §0 audit holds at this revision
  `--name baseline-ledger -- python3 scripts/migration_ledger.py validate`; research.md §0 audit re-verified on the
  current revision.

## Phase 2: Foundational (the shared manifest module)

- [X] T-U12-002 [P] Tests first in `scripts/tests/test_lock_manifest.py` (agent A), on fixtures in a temporary folder — Verified 2026-11-30: Verified 2026-11-30: scripts/tests/test_lock_manifest.py written first, 43 tests (plan 6, validate 25, stale 8, write/read 3, main 3); run-check UA-F12/lock-manifest-tests exit=0
  (a tiny catalog with launch-scope ids and tiers, evidence files, a git repository for `source_trees`): `plan(set,
  catalog, registrations)` lists `prepare`, `host-visualcore`, `rendering-27`, `rendering-26`, per experience
  `<id>/host`, `<id>/package-27`, `<id>/package-26`, `<id>/scenarios-27`, `<id>/scenarios-26`, then `app-unit`, the
  `ui-<chunk>` pieces, `audits`, `release`, in that order, only for the set's experiences; `validate(manifest, root,
  gate=None)` returns `[]` for a valid free, premium and all fixture and each problem prefix of contracts/lock-cli.md
  for its defect ("schema <n> is not supported", "expected <n> experiences, found <m>", "duplicate experience <id>",
  "<id> is not in the launch scope", "<id>: tier <t>, expected <u>", "<id>: <runtime> <result>", "<id>: evidence
  <path> missing", "<id>: evidence <path> changed", "audits <result>", "release <result>", "<id>: purchase scenarios
  missing", "<id>: pending hardware <capability> is not allowed", "<id>: pending hardware <capability> has no device
  task", "manifest is for <gate>"); `stale(manifest, root)` returns the first changed path of `Apps`, `Packages`,
  `Catalog`, `Configs`, `project.yml` or a submodule and `None` otherwise (a change to `docs/` or `scripts/` is not
  stale); `write(manifest, path)` leaves no file when interrupted before rename; a manifest with a hardware or
  simulator identifier, a user name or an absolute home path is refused (FR-U12-022); each test under 10 s.
- [X] T-U12-003 Write `scripts/lock_manifest.py` (agent A): `SETS` (`free` → `LOCK-FREE-50`, 50 free; `premium` → — Verified 2026-11-30: Verified 2026-11-30: scripts/lock_manifest.py (SETS, MANIFEST_PATHS, plan, source_state, build, validate, stale, write atomic, read, --validate CLI; standard library only); its 43 tests pass (run-check UA-F12/lock-manifest-tests exit=0)
  `LOCK-PREMIUM-50`, 50 premium; `all` → `ImplementationLock-100`, 100 = 50 + 50), `MANIFEST_PATHS`, `plan`,
  `build(...)`, `validate`, `stale`, `write` (temp file + `os.replace`, sorted keys, two-space indent, LF), allowed
  pending-hardware capabilities `microphone-input-quality`, `haptics`, `frame-pacing-thermal`, `ipad-multi-window`,
  `display-layout`; CLI `--validate <manifest> [--gate <gate>]` (exit 0 "PASS: lock manifest <gate>: <n>
  experiences", exit 1 one "FAIL: <problem>" per problem); `///`-style module and function docstrings; imports
  neither the driver nor the ledger tool. Its tests pass.

## Phase 3: User Story 1 — One commit is rebuilt from nothing and everything passes again (P1) 🎯

- [X] T-U12-004 [P] [US1] Tests first in `scripts/tests/test_verify_lock.py` (agent B) with the injected runner of — Verified 2026-11-30: Verified 2026-11-30: scripts/tests/test_verify_lock.py written first, 24 tests (plan, prepare refusals before any build, freshness, piece order and commit/tree change, --next, skipped and zero tests, VISUALCORE_DERIVED_ROOT on every command, held run lock, manifest and report); test_lock_manifest shares one module object; run-check UA-F12/verify-lock-tests exit=0 (80 lock tests)
  `VerifyDriverTests`: `--lock free --plan` prints every piece; `--piece prepare` refuses a dirty tree naming the
  files, a submodule off its pin and a missing runtime (exit 2, "FAIL: lock: …") before building, and otherwise
  deletes `Build/DerivedData/lock-free` and `.autonomy/verify/lock-free`, recording commit and tree; a piece before
  `prepare` and a piece after the commit or tree changed exit 2 with the contract's messages; `--next` runs the first
  unpassed piece and reports "lock free: all <n> pieces passed" at the end; a scenario piece passes `--fresh` and
  never reads `.autonomy/verify/state.json`; a test piece with skipped tests or zero executed tests fails; every
  piece's commands carry `VISUALCORE_DERIVED_ROOT=Build/DerivedData/lock-free`; a second run while the run lock is
  held is refused naming the holder; each test under 10 s.
- [X] T-U12-005 [US1] Implement the lock mode in `scripts/verify_experiences.py` (agent B draft, lead installs): — Verified 2026-11-30: Verified 2026-11-30: verify_experiences.py --lock free|premium|all with --plan, --piece, --next, --manifest, --dry-run (Lock class, state per set, release argv on the lock root); xcodebuild_package.py and xcodebuild_app.py derive from VISUALCORE_DERIVED_ROOT (default unchanged); lock tests 80 OK; VerifyDriverTests, AppTestRunnerTests, ExperienceModuleTests 65 OK
  `--lock free|premium|all` with `--plan`, `--piece <name>`, `--next`, `--manifest`, `--dry-run`; state in
  `.autonomy/verify/lock-<set>/state.json` (temp file + rename); `APP_DERIVED` from `VISUALCORE_DERIVED_ROOT`; and in
  `scripts/xcodebuild_package.py` and `scripts/xcodebuild_app.py` the derived-data root from
  `VISUALCORE_DERIVED_ROOT` (default `Build/DerivedData`, existing behavior unchanged). Its tests and the existing
  `VerifyDriverTests` pass.
- [X] T-U12-006 [US1] Integration acceptance (lead): `--name lock-plan -- python3 scripts/verify_experiences.py --lock — Verified 2026-11-30: Verified 2026-11-30: run-checks UA-F12/lock-plan-r4 (365 pieces of the 50 free experiences), lock-dry-run-r4, lock-prepare-r4 (clean tree, runtimes 27.2 and 26.5) exit=0; earlier attempts lock-prepare-r2 refused a dirty tree, as required (SC-U12-001)
  free --plan` (every piece of the 50 free experiences listed), `--name lock-dry-run -- python3
  scripts/verify_experiences.py --lock free --dry-run`, `--name lock-prepare -- python3 scripts/verify_experiences.py
  --lock free --piece prepare` on a clean tree (SC-U12-001, SC-U12-002, SC-U12-004).
- [X] T-U12-007 [US1] Real pieces of one experience (lead, one at a time, each under 540 s): `--name lock-sts-host`, — Verified 2026-11-30: Verified 2026-11-30: at one prepared commit, run-checks lock-sts-host-r4, lock-sts-package-27-r4, lock-sts-package-26-r4, lock-app-build-r4, lock-sts-scenarios-27a/27b/26a/26b-r4 exit=0, each under 540 s (app build 77 s, halves 342 s at most); the first attempts recorded a 590 s timeout of a whole-set piece (hence the split) and xcodebuild exit 64 on a reused bundle path (fixed)
  `lock-sts-package-27`, `lock-sts-package-26`, then `lock-app-build` (`--piece app-build`) and
  `lock-sts-scenarios-27a`, `-27b`, `-26a`, `-26b` running `--lock free --piece r02-g25.starlight-surveyors/<piece>`
  (research R2: the scenario set runs in halves after one app build) (SC-U12-003, SC-U12-004).

## Phase 4: User Story 2 — The manifest says exactly what was proven (P1)

- [X] T-U12-008 [US2] Manifest writing in `scripts/verify_experiences.py` (`--manifest`: only when every piece of the — Verified 2026-11-30: Verified 2026-11-30: --manifest writes only when every piece passed at the locked commit and tree, builds through lock_manifest.build, validates before writing, and writes .autonomy/logs/lock-<set>-report.md (commands, exit codes, seconds, tools, audits, limits); NextAndManifestTests in scripts/tests/test_verify_lock.py (written first) pass; run-check UA-F12/verify-lock-tests exit=0
  set passed at the locked commit and tree; builds through `lock_manifest.build`, validates before writing, writes
  `.autonomy/logs/lock-<set>-report.md` with each piece's command, exit code and seconds, the Xcode and SDK builds,
  the commit, the audits and the known limits); tests first in `scripts/tests/test_verify_lock.py`: a fixture run
  with every piece passed writes a manifest that validates, one with a failed or missing piece writes none and names
  it (FR-U12-008, FR-U12-020; SC-U12-004).
- [X] T-U12-009 [US2] Integration acceptance (lead): `--name lock-audits` and `--name lock-release` running `--lock — Verified 2026-11-30: Verified 2026-11-30: run-checks UA-F12/lock-audits and lock-release (Release build and symbol scan on the lock's own derived data) exit=0 at the prepared commit; script-tests-us2 (81 lock tests: manifest validation per defect, fixture manifest written and validated) exit=0
  free --piece audits` and `--piece release`; the fixture manifest tests of T-U12-002 and T-U12-008 pass in
  `--name script-tests-us2 -- python3 -m unittest discover -s scripts/tests -p "test_*lock*.py"` (SC-U12-005).

## Phase 5: User Story 3 — Only a valid, current manifest can record a lock (P1)

- [X] T-U12-010 [P] [US3] Tests first in `scripts/tests/test_ledger_lock.py` (agent C) on a fixture ledger and — Verified 2026-11-30: Verified 2026-11-30: scripts/tests/test_ledger_lock.py written first (12 tests; 17 failures in 11 tests against the unchanged ledger tool); refusals per lock gate (no, invalid, other-gate manifest, other commit) and acceptance; non-lock record unchanged; run-check UA-F12/ledger-lock-tests exit=0
  repository: `record` of `LOCK-FREE-50`, `LOCK-PREMIUM-50` and `ImplementationLock-100` is refused with no manifest,
  an invalid manifest, a manifest for another gate and a manifest whose commit is not the sealed revision ("lock
  manifest <path>: <problem>"), and accepted with a valid one; `record` of non-lock gates is unchanged (SC-U12-006).
- [X] T-U12-011 [US3] Implement in `scripts/migration_ledger.py` (agent C draft, lead installs): `cmd_record` for kind — Verified 2026-11-30: Verified 2026-11-30: scripts/migration_ledger.py record of lock gates validates the manifest (lock_manifest.validate plus the sealed-revision rule), validate() re-validates recorded locks; ledger-lock-tests 12 OK and MigrationLedgerTests 21 OK
  `lock` loads `lock_manifest.MANIFEST_PATHS[gate]`, calls `lock_manifest.validate(manifest, root, gate)` and requires
  `manifest["commit"] == evidence["revision"]`; `validate()` re-validates every recorded lock gate's manifest. Its
  tests and the existing ledger tests pass.
- [X] T-U12-012 [US3] Integration acceptance (lead): `--name ledger-validate -- python3 scripts/migration_ledger.py — Verified 2026-11-30: Verified 2026-11-30: run-check UA-F12/ledger-validate exit=0 (PASS: migration ledger, 0 problems; no lock recorded)
  validate` (0 problems on the real ledger, no lock recorded).

## Phase 6: User Story 4 — A change after the lock invalidates it until it is redone (P2)

- [X] T-U12-013 [P] [US4] Tests first in `scripts/tests/test_ledger_lock.py` (agent C): with a recorded fixture lock, — Verified 2026-11-30: Verified 2026-11-30: staleness tests in scripts/tests/test_ledger_lock.py (Packages change stale, docs and scripts not; guard-device refuses a stale lock naming the path; re-lock with seal and record --reverify passes and keeps the first revision; device gates refused without a lock); run-check UA-F12/ledger-lock-tests exit=0
  a committed change under `Packages/` makes `guard-device` exit 1 naming the stale lock and the path, and `validate`
  report "PROBLEM: <gate>: stale: <path> changed"; a change under `docs/` or `scripts/` does not; the re-lock (new
  manifest, seal, `record --reverify`) makes the guard pass and keeps the earlier evidence revision; with no recorded
  `ImplementationLock-100` every device-row and device-campaign gate is still refused (SC-U12-007).
- [X] T-U12-014 [US4] Implement staleness in `scripts/migration_ledger.py`: `cmd_guard_device` refuses a stale lock; — Verified 2026-11-30: Verified 2026-11-30: migration_ledger.py guard-device and validate() refuse and report a stale ImplementationLock-100 (and require_open refuses device gates while it is stale or unreadable, FR-U12-016); ledger-lock-tests 12 OK
  `validate()` reports it (agent C draft, lead installs). Its tests pass.
- [X] T-U12-015 [US4] Integration acceptance (lead): `--name guard-device-refuses -- sh -c '! python3 — Verified 2026-11-30: Verified 2026-11-30: run-check UA-F12/guard-device-refuses exit=0 (tracked test RealRepositoryDeviceGuardTests runs guard-device on the real repository: exit 1, implementation-first policy, while ImplementationLock-100 is pending; shell and inline-script wrappers are refused by run-check); re-lock procedure in docs/verification/README.md
  scripts/migration_ledger.py guard-device'` (exits 1 today: no lock recorded); the re-lock procedure written in
  `docs/verification/README.md` (FR-U12-017).

## Phase 7: Regression, documentation and close

- [X] T-U12-016 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py` (the three new test — Verified 2026-11-30: Verified 2026-11-30: run-check UA-F12/script-tests-r2 exit=0 (965 tests, run alone; the three lock test files collected); the first run failed GovernanceTests (lock_manifest not in the standard-library tool list), fixed by adding lock_manifest to TOOLS
  files collected; no run-check or tick meanwhile) (SC-U12-005, SC-U12-006, SC-U12-007, SC-U12-008).
- [X] T-U12-017 Docs: Auto-Creator.md sections 22.4 and 22.5 "As built by UA-F12" (in place, the lock commands, — Verified 2026-11-30: Verified 2026-11-30: Auto-Creator.md sections 22.4 and 22.5 as built by UA-F12 (lock commands, pieces, derived root, manifests, ledger rule, staleness, re-lock), docs/verification/README.md (the locks and the re-lock), docs/automatedtesting.md (lock run row and lessons); run-checks UA-F12/docs (validate_autocreator) and docs-dossiers (validate_docs) exit=0
  manifests, staleness paths and the re-lock), `docs/verification/README.md`, `docs/automatedtesting.md`; `--name
  docs -- python3 scripts/validate_autocreator.py` and `python3 scripts/validate_docs.py`.
- [X] T-U12-018 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-30: Verified 2026-11-30: run-checks UA-F12/rendering-27, rendering-26, experiences, host-full, app-unit all exit=0 (the derived-data change of the build wrappers breaks nothing)
  host-full`, `--name app-unit` (the derived-data change touches the build wrappers).
- [X] T-U12-019 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-11-30: Verified 2026-11-30: run-check UA-F12/reference-1 exit=0
- [X] T-U12-020 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-11-30: Verified 2026-11-30: run-check UA-F12/reference-2 exit=0
- [X] T-U12-021 Only if a VisualCore package changed: `python3 scripts/check_public_api.py --update`, `python3 — Verified 2026-11-30: Verified 2026-11-30: git diff 6fcc4e55c..HEAD -- Packages shows no package source change, so no API-baseline or documented-API update applies
  scripts/check_documented_api.py`; otherwise record that `git diff` shows no package source change.
- [X] T-U12-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-30: Verified 2026-11-30: /speckit-converge round 1 appended T-U12-023 (quickstart and plan as built), implemented; round 2 converged, nothing appended; README updated (lock tooling, 12 unified-app features, device testing waits for a valid lock manifest); seal and record follow; the record push waits on the owner's decision about the pre-push finding in commit 97ac573f0
  README updated (the lock tooling); after the record push, check its CI run with `gh run list`.

## Dependencies and parallel work

001 → 002 → 003 → {004 → 005 → 006 → 007 (US1), 008 → 009 (US2), 010 → 011 → 012 (US3), 013 → 014 → 015 (US4)} →
016 … 022. US2 needs US1's driver; US3 and US4 need only the module (003). Parallel drafts: agent A (002, 003),
agent B (004, 005, 008), agent C (010, 011, 013, 014), each in its own isolated copy and files; the lead installs in
order, runs every test and piece, one xcodebuild at a time. MVP: US1 + US2 + US3.

Coverage: FR-U12-001 → 004, 005; 002 → 004, 006; 003 → 004, 006; 004 → 002, 007, 009; 005 → 004; 006 → 004, 007;
007 → 004; 008 → 002, 008; 009 → 002, 010; 010 → 002; 011 → 002; 012 → 010, 011; 013 → 011; 014 → 002; 015 → 013,
014; 016 → 013, 015; 017 → 013, 015; 018 → 002, 004, 010, 013; 019 → 006, 007, 009; 020 → 008; 021 → 018 … 021;
022 → 002 (FR-U12-022, the identifier rule; FR-U12-018 … 021 above).

## Phase 8: Convergence

Appended by `/speckit-converge` (T-U12-022, round 1, 2026-11-30).

- [X] T-U12-023 Bring `quickstart.md` and the plan's Commands paragraph to the as-built pieces (`app-build`, — Verified 2026-11-30: Verified 2026-11-30: quickstart.md and plan.md Commands name the as-built pieces (app-build, scenarios halves) and the tracked guard evidence (RealRepositoryDeviceGuardTests); run-check UA-F12/docs-r2 exit=0
  `<id>/scenarios-27a`, `-27b`, `-26a`, `-26b`) and to the tracked guard evidence (`RealRepositoryDeviceGuardTests`
  in `scripts/tests/test_ledger_lock.py`, since run-check refuses shell and inline-script wrappers) per plan:
  Commands, FR-U12-016 (partial); `--name docs-r2 -- python3 scripts/validate_docs.py`
