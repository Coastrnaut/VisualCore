# Feature Specification: UA-F12 — ImplementationLock-100: independent verification of all 100 experiences

**Feature Branch**: `198-ua-f12-implementation-lock` (spec directory only; work stays on `main`)

**Created**: 2026-11-30

**Status**: Draft

**Ledger gate**: UA-F12 (migration ledger) · ID namespace FR-U12-###, SC-U12-###, T-U12-###

**Input**: User description: the UA-F12 `/speckit-specify` prompt of Auto-Creator.md section 20
(`docs/catalog/unified-app-features.json`), verbatim in the invocation, with the canonical overrides below.

Canonical overrides:
- **Feature directory and ids:** `specs/198-ua-f12-implementation-lock`; FR-U12-###, SC-U12-###, T-U12-###.
- **Names from the brief:** `scripts/verify_experiences.py --lock`, the lock manifest
  `docs/verification/implementation-lock-100.json`, `scripts/migration_ledger.py` (its `validate`, `guard-device` and
  the recording of `ImplementationLock-100`), Auto-Creator.md section 22 and ADR-0009 D-07. Other modules are not
  named here.
- **Who the users are:** the owner, who must be able to trust that "100 of 100" means one commit was rebuilt from
  nothing and every experience passed again on both simulator runtimes before any device is touched; the lead
  engineer, who runs the lock in bounded pieces (no command over 540 s) and must be told exactly which piece is
  missing or stale; and the device campaign (UA-F13), which may start only from a valid, current lock.
- **The three locks (Auto-Creator.md section 22.4):** `LOCK-FREE-50` (the 50 free experiences; depends on UA-F12
  and the 50 free `X-` gates, all of which are pass on 2026-11-30), `LOCK-PREMIUM-50` (the 50 premium experiences
  and the purchase scenarios; depends on UA-F08 and the 50 premium `X-` gates, none implemented yet) and
  `ImplementationLock-100` (both locks on one commit). This feature builds the one mechanism all three use; the
  free-half manifest can be produced and validated now, the premium and full manifests only once Rounds 3 and 4
  exist. This feature does not record any lock gate; each lock gate is recorded later by its own gate run.
- **Owner rulings that bind this feature:** tests are short (no soak; the ten-minute `endurance` scenario is not
  part of the lock run, its evidence comes from each `X-` gate); system accessibility audits wait for the device
  campaign (the lock's "audits" are the source and build audits of section 22.2, not system accessibility
  audits); no open-ended waits (every command has a limit and the lock is resumable in pieces).
- **Out of scope:** running devices; recording `LOCK-FREE-50`, `LOCK-PREMIUM-50` or `ImplementationLock-100`;
  implementing premium experiences or the purchase (UA-F08). **Device-only items:** none. **Owner-only items:** none.
- **What exists today (read-only audit of 2026-11-30):**
  - `scripts/verify_experiences.py` (UA-F09) verifies chosen experiences: `--only`, `--skip`, `--scenario`,
    `--runtime 27 26`, `--kind`, `--audits`, `--self-test`, `--dry-run`, `--fresh`, `--max-seconds`. It keeps a run
    state in `.autonomy/verify/state.json` that skips scenarios already passed at the same binary, writes
    `docs/verification/<id>/summary-<runtime>.json` and validates records with `scripts/check_evidence.py`. It has no
    `--lock` mode, no notion of a locked commit and no manifest.
  - `scripts/migration_ledger.py` defines `LOCK-FREE-50`, `LOCK-PREMIUM-50` and `ImplementationLock-100` as gates of
    kind `lock`; `record` accepts any gate from a sealed evidence file with a passing check and does not look at a
    manifest. `guard-device` and `validate` refuse device gates until `ImplementationLock-100` is pass; neither knows
    whether tracked source changed after a lock.
  - The legacy ledger's `IMPLEMENTATION-LOCK` (Tools/python/desktop_runbook.py) required a 25-row
    `docs/verification/full-suite-implementation.json`; it is superseded by `ImplementationLock-100` and never
    recorded (ledger mapping in `scripts/migration_ledger.py`).
  - `scripts/check_release_symbols.py` scans a built app for forbidden texts; `release_check.py` has UI chunks, the
    release build and symbol steps and the reference regression.

## Absorbed source requirements

Archived prompt read with `python3 scripts/planning_index.py prompt --feature R02-F34 --stage specify`
(round2.md:1943); the legacy gate from `Tools/python/desktop_runbook.py`. Every unique requirement:

| Source | Requirement | Disposition | Reason |
|---|---|---|---|
| R02-F34 | 25×3 device reports | superseded | device reports belong to the device campaign and `DEVICE-RECONCILE-100` (ADR-0009 D-07, D-12); this feature contacts no device |
| R02-F34 | no pending regression | adopted | FR-U12-004, FR-U12-012: every mandatory step must pass and a single skipped test rejects the lock |
| R02-F34 | full provenance | adopted | FR-U12-006, FR-U12-007: commit, tree hash, catalog hash, tool versions, runtimes, evidence hashes |
| R02-F34 | audit summary | adopted | FR-U12-008, FR-U12-020: the lock report lists commands, exit codes, audits and known platform limits |
| R02-F34 | cross-game reconciliation | adapted | the lock reconciles all experiences of its set on one commit (FR-U12-001, FR-U12-009) instead of one round |
| R02-F34 | offline one-time purchase of USD 1.99–4.99, no IAP | superseded | one USD 1.99 non-consumable for the premium library (ADR-0009); the premium lock requires the purchase scenarios (FR-U12-010) |
| R02-F34 | no physical device before the Round 2 lock | adapted | no device before `ImplementationLock-100` (FR-U12-016) |
| R02-F34 | journeys, acceptance tests, error handling, deterministic tests, observability | adopted | User Stories 1–4, FR-U12-012 to FR-U12-015, FR-U12-020 |
| R02-F34 | schema migration | adapted | the manifest has a schema version; an unknown or newer version is refused, never migrated silently (FR-U12-014) |
| R02-F34 | accessibility, copyright/originality | adapted | the lock reruns the audits of section 22.2 and UA-F11's checks; system accessibility audits wait for devices |
| IMPLEMENTATION-LOCK | a 25-row manifest verified before the lock is sealed | superseded | the 100-entry manifest of this feature (FR-U12-009); the legacy gate is never recorded |
| IMPLEMENTATION-LOCK | result bundles checked independently (`xcresulttool` reports Passed) | adopted | FR-U12-005 |

## Clarifications

### Session 2026-11-30

Answered autonomously under the owner's standing delegation from the code (scripts/verify_experiences.py,
scripts/migration_ledger.py, the ledger's lock gates) and Auto-Creator.md section 22, safest well-supported option each
time.

- Q: How is the lock run divided and recorded so that no command exceeds 540 s? → A: the lock mode has a plan, pieces
  and a manifest step: `--lock <set> --plan` lists the pieces in order; `--lock <set> --piece <name>` runs one piece;
  `--lock <set> --next` runs the first piece not yet passed; `--lock <set> --manifest` writes the manifest once every
  piece has passed. Each piece is run as a `migration_ledger.py run-check` on the lock gate it serves (`LOCK-FREE-50`,
  `LOCK-PREMIUM-50` or `ImplementationLock-100`), so its log and attestation are the gate's evidence. Pieces: `prepare`
  (cleanliness, runtimes, fresh build products), host-test chunks, package-test chunks per runtime, the shader check,
  the UI chunks of the set, `app-build`, two pieces per experience and runtime (its scenario set, endurance excepted, in
  halves; research R2), `audits` and `release` (Release build and symbol scan). Impact: FR-U12-001, 004, 006, 020.
- Q: What does this feature itself run on the real repository, given that `LOCK-FREE-50` will run the full free half as
  its own evidence? → A: to avoid running the same hours twice (owner ruling, no duplicate runs), UA-F12 runs `--lock
  free --plan` and `--lock free --dry-run` over all pieces of the 50 free experiences, and runs for real the `prepare`
  piece, one experience's pieces on both runtimes (`r02-g25.starlight-surveyors`, the newest) and the `audits` and
  `release` pieces, under the UA-F12 gate; the complete free-half run and its manifest are `LOCK-FREE-50`'s evidence.
  The manifest writer and validator are proven on fixtures. FR-U12-019 and SC-U12-004 are worded accordingly. Impact:
  FR-U12-018, 019; SC-U12-004.
- Q: Where do the run's state and build products live, and what does "fresh" mean? → A: the lock keeps its own state in
  `.autonomy/verify/lock-<set>/state.json` (ignored), keyed by the locked commit and tree, and its own build products in
  `Build/DerivedData/lock-<set>`, both deleted by `prepare`; scenario pieces run with UA-F09's `--fresh`, so the X-gate
  state in `.autonomy/verify/state.json` is neither read nor changed. A piece result counts only when its commit and
  tree equal the run's. Impact: FR-U12-003, 006, 007.
- Q: Which paths make a recorded lock stale? → A: the manifest records the tree ids (`git rev-parse HEAD:<path>`) of
  `Apps`, `Packages`, `Catalog`, `Configs`, `project.yml` and the submodule commits of `External/projectm-ios` and
  `Vendor/angle`; a lock is stale when any of them differs at HEAD, and validation names the first differing path.
  Documents, specifications, ledgers, evidence, verification summaries and `scripts/` (tooling, not app source) do not
  make it stale. Impact: FR-U12-015, 016; SC-U12-007.
- Q: Is `ImplementationLock-100` built from the two half manifests or from one run, and where does the validation rule
  live? → A: from one `all` run at one commit (section 22.4: "100 of 100 on one locked commit"); the half manifests are
  not combined. Manifests are `docs/verification/lock-free-50.json`, `docs/verification/lock-premium-50.json` and
  `docs/verification/implementation-lock-100.json`, schema 1. The validation rule lives in one shared module that both
  the driver (before writing) and the ledger tool (at `record` and in `validate`) call, so the two can never disagree.
  Impact: FR-U12-008, 009, 012, 013.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One commit is rebuilt from nothing and everything passes again (Priority: P1) 🎯

The lead starts the lock for a set of experiences (the 50 free ones, the 50 premium ones or all 100). The run
refuses to start unless the working tree is clean, then discards every earlier build product and every earlier
verification result, rebuilds, and reruns host tests, package tests, shader compilation, the interface flows and
every scenario of every experience of the set on the iOS 27.x and iOS 26.5 simulators. Nothing from an earlier run
counts.

**Why this priority**: the lock is the only claim that the whole library works at one point in time; everything
after it (devices, release) depends on it.

**Independent Test**: on a fixture repository with two experiences, start the lock with a dirty tree (refused),
then with a clean tree: every step runs, no earlier result is reused, and the run ends with all steps pass.

**Acceptance Scenarios**:

1. **Given** a working tree with an uncommitted change or an untracked source file, **When** the lock is started,
   **Then** it refuses before building anything and names the files.
2. **Given** a clean tree, **When** the lock starts, **Then** it records the commit and tree it locks, removes the
   lock's build products and earlier verification state, and every step of the set runs fresh.
3. **Given** a lock in progress, **When** one piece is run, **Then** that piece finishes within 540 s or stops and
   names where it stopped, and the next invocation resumes at the first piece not yet passed at the same commit.
4. **Given** a piece whose test bundle reports a skipped mandatory test, **When** the piece is judged, **Then** it
   fails and the lock cannot complete.

---

### User Story 2 - The manifest says exactly what was proven (Priority: P1)

When every piece of the set has passed, the run writes the lock manifest: which commit and tree, the catalog's
hash, the tool versions, the simulator runtimes, and for every experience its tier, the results per runtime, the
hashes of its evidence files and any capability left for hardware.

**Why this priority**: without the manifest the ledger has nothing to check and a reviewer nothing to read.

**Independent Test**: the fixture run writes a manifest; recomputing each named evidence file's hash gives the
recorded hash, and changing one evidence byte makes validation fail naming that file.

**Acceptance Scenarios**:

1. **Given** a completed free-half run, **When** the manifest is written, **Then** it holds the commit, the tree
   hash, the catalog hash, the Xcode, Swift and SDK builds, both runtimes and 50 entries, one per free experience.
2. **Given** a manifest, **When** any evidence file it names is changed or removed, **Then** validation fails
   naming the experience and the file.
3. **Given** an experience with a capability only hardware can prove (for example microphone input quality),
   **When** it is listed as pending hardware verification with the device task that will verify it, **Then** the
   manifest validates; **When** the listed capability is core gameplay, rendering correctness, persistence or
   purchase behavior, **Then** validation fails naming it.

---

### User Story 3 - Only a valid, current manifest can record a lock (Priority: P1)

The ledger tool records a lock gate only from a manifest that validates for that gate: the right set and count of
experiences, every entry pass, the purchase scenarios pass where the set includes premium experiences, the audits
pass, and the manifest's commit is the commit the evidence was sealed at.

**Why this priority**: the gate is the device guard's key; a lock recorded from a partial or forged manifest would
open the devices too early.

**Independent Test**: on a fixture ledger, recording `ImplementationLock-100` from a 99-entry manifest, from one
with a failed entry, from one at another commit, and with no manifest are each refused with a named reason; a
complete fixture manifest is accepted.

**Acceptance Scenarios**:

1. **Given** a manifest with 100 entries, 50 free and 50 premium, all pass, purchase scenarios pass and audits pass
   at the sealed commit, **When** `ImplementationLock-100` is recorded, **Then** it is accepted.
2. **Given** a manifest with fewer or more entries, a duplicate, a tier count other than 50/50, a failed entry,
   missing purchase scenarios or a failed audit, **When** the lock gate is recorded, **Then** it is refused naming
   the first problem of each kind.
3. **Given** `LOCK-FREE-50`, **When** it is recorded, **Then** the same rules apply to the free-half manifest: 50
   free entries, no premium entry, all pass, audits pass.

---

### User Story 4 - A change after the lock invalidates it until it is redone (Priority: P2)

After a lock is recorded, any change of tracked app or framework source makes the lock stale. The device guard
refuses while the lock is stale, the ledger's validation reports it, and the documented re-lock procedure (rerun
the lock, record a new revision with `--reverify`) restores it.

**Why this priority**: the lock is a statement about one commit; it must not silently cover later code.

**Independent Test**: on a fixture repository with a recorded lock, commit a change to a source file: the guard
refuses and validation names the lock as stale; rerun the lock and record with `--reverify`: the guard passes.

**Acceptance Scenarios**:

1. **Given** a recorded lock and no tracked source change since, **When** the device guard runs, **Then** it
   passes.
2. **Given** a recorded lock and a later change to tracked source (not documents, ledgers or evidence), **When**
   the device guard runs, **Then** it refuses naming the lock as stale and the first changed path.
3. **Given** a stale lock, **When** the re-lock procedure is followed, **Then** a new manifest and evidence
   revision are recorded, earlier revisions are kept, and the guard passes again.
4. **Given** no recorded `ImplementationLock-100`, **When** any device-row or device-campaign gate is attempted,
   **Then** it is refused (as today).

### Edge Cases

- **Dirty or partial checkout:** uncommitted, untracked source or a submodule not at its pinned commit refuses the
  start; a missing simulator runtime (27.x or 26.5) refuses the start naming it.
- **Interrupted run:** a piece killed at its limit, a simulator that crashed or a host that slept leaves the piece
  not passed; the next invocation reruns it; a piece is never counted from a partial result.
- **The commit moves during a run:** a new commit or a tree change between pieces invalidates every passed piece of
  the run; the run says so and starts over from the fresh build.
- **Memory pressure or a crashed app:** a scenario whose app exits without a record fails as in UA-F09; the lock
  cannot complete until it passes.
- **Corrupted or newer manifest:** unreadable JSON, a missing field, a schema version other than the one this tool
  writes, or an unknown experience id is refused with a named reason, never migrated or ignored.
- **Evidence changed after the manifest:** any hash mismatch fails validation; regenerating the manifest from new
  evidence requires a new run.
- **Set mismatch:** a free-half manifest offered for `ImplementationLock-100`, or a manifest naming an experience
  that is not in the catalog's launch scope, is refused.
- **Skipped or zero tests:** a test bundle with skipped mandatory tests or zero executed tests fails its piece.
- **Two runs at once:** a second lock or verification run while one holds the driver's run lock is refused naming
  the holder; a stale run lock of a dead process is removed, as in UA-F09.
- **Hardware list abuse:** a pending-hardware entry without a device task, or naming a forbidden capability, fails.
- **Release build contents:** automation symbols, ProjectM symbols, private API use or signing material in Git fail
  the lock's release step.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-U12-001**: The verification driver MUST offer a lock mode for a named set (`free`, `premium` or `all`) that
  verifies every experience of that set and nothing else.
- **FR-U12-002**: The lock MUST refuse to start unless the working tree is clean (no uncommitted change, no
  untracked file outside ignored paths), every submodule is at its pinned commit and both simulator runtimes
  (27.x, 26.5) are available; the refusal MUST name the cause.
- **FR-U12-003**: The lock MUST record the commit and tree it locks at its start and MUST discard its build
  products and earlier verification results, so that no earlier result is reused.
- **FR-U12-004**: The lock MUST rerun, for its set: the host tests, the package tests on both runtimes, the shader
  compilation check, the interface flows, every scenario of every experience's manifest on both runtimes (the
  `endurance` scenario excepted, per the owner's short-test ruling), the source and build audits, and the Release
  build symbol scan (no automation symbols, no ProjectM symbols, no private API use, no signing material in Git).
- **FR-U12-005**: A test piece MUST count only from its result bundle, checked independently: result passed, no
  failed test, no skipped mandatory test and more than zero tests executed.
- **FR-U12-006**: The lock MUST be resumable in pieces, each finishing within 540 s or stopping and naming where it
  stopped; a later invocation MUST resume at the first piece not passed at the same commit and tree.
- **FR-U12-007**: A change of the app source (FR-U12-015's paths) between pieces MUST invalidate every passed piece of
  the run; commits that change only documents, specifications, ledgers or evidence keep it (amended 2026-12-01 during
  LOCK-FREE-50: the first rule, any commit, froze every commit for a day).
- **FR-U12-008**: When every piece of the set has passed, the lock MUST write its manifest
  (`docs/verification/lock-free-50.json`, `lock-premium-50.json` or `implementation-lock-100.json`)
  holding: schema version, set, lock gate, commit, tree hash, catalog hash, tool versions (Xcode, Swift, SDK, host
  OS), simulator runtimes with builds, the release audit's result, and per experience: id, code, tier, results per
  runtime, the hashes of its evidence files, its purchase-scenario results (premium) and its pending-hardware list.
- **FR-U12-009**: A manifest MUST validate only when: its schema version is known; its set's count holds (all: 100
  entries, 50 free and 50 premium; free: 50 free; premium: 50 premium), with no duplicate and every id in the
  catalog's launch scope with the right tier; every entry is pass on both runtimes; every named evidence file exists
  with its recorded hash; the audits passed; and, for a set with premium experiences, the purchase scenarios pass.
- **FR-U12-010**: Premium entries MUST carry passing purchase scenarios (locked without entitlement, opened with
  it); a premium entry without them MUST fail validation.
- **FR-U12-011**: A pending-hardware entry MUST name a capability from the allowed list (microphone input quality,
  haptics, real frame pacing and thermal behavior, multi-window resizing on iPad, display-specific layout) and the
  device task that will verify it; any other capability, including core gameplay, rendering correctness,
  persistence or purchase behavior, MUST fail validation.
- **FR-U12-012**: The migration ledger tool MUST record a lock gate (`LOCK-FREE-50`, `LOCK-PREMIUM-50`,
  `ImplementationLock-100`) only from a manifest that validates for that gate, whose commit is the sealed revision or
  one of its ancestors and whose app source is unchanged at the record (amended 2026-12-01); otherwise it MUST refuse
  naming the problem. No other tool may record a lock gate.
- **FR-U12-013**: The ledger's validation MUST report a recorded lock gate whose manifest no longer validates.
- **FR-U12-014**: A manifest that is unreadable, has a missing field or an unknown or newer schema version MUST be
  refused with a named reason, never migrated or partly read.
- **FR-U12-015**: After a lock is recorded, a change of tracked app or framework source (anything but documents,
  specifications, ledgers, evidence and verification summaries) MUST make the lock stale; the ledger's validation
  MUST report it and name the first changed path.
- **FR-U12-016**: The device guard MUST refuse every device-row and device-campaign gate until
  `ImplementationLock-100` is pass and not stale.
- **FR-U12-017**: The re-lock procedure (fix, rerun the affected experiences, rerun the lock, record a new revision
  with `--reverify`) MUST be documented and covered by a test; earlier revisions MUST be kept.
- **FR-U12-018**: The lock tooling MUST be proven by tests on fixtures (a small repository, ledger and manifests)
  that run on the host in seconds and never start a simulator or a device.
- **FR-U12-019**: The free-half lock MUST be exercised on the real repository today: its plan and a dry run over all
  pieces of the 50 free experiences, and real runs of `prepare`, one experience's pieces on both runtimes, `audits` and
  `release`; the complete free-half run, its manifest and the recording of `LOCK-FREE-50` are that gate's own evidence
  (clarification Q2).
- **FR-U12-020**: Every lock run MUST write a report listing each piece's real command, exit code and duration, the
  Xcode and SDK builds, the commit, the audit results and the known platform limits.
- **FR-U12-021**: The lock MUST contact no device, add no app code and leave the experiences unchanged.
- **FR-U12-022**: The manifest and the lock report MUST carry no hardware or simulator identifier (UDID, ECID, serial),
  no user name, no absolute home path and no secret; paths are repository-relative, so the pre-push scan passes on them.

### Key Entities

- **Lock set**: `free`, `premium` or `all`, with its lock gate and expected tier counts.
- **Lock run**: the commit and tree locked, its pieces and their results, its report.
- **Piece**: one bounded step (a host-test chunk, a package-test chunk, the shader check, a UI chunk, one
  experience's scenarios on one runtime, the audits, the release scan) with its command, limit, result and evidence.
- **Lock manifest**: the versioned record of a completed run (FR-U12-008).
- **Pending-hardware entry**: an allowed capability and the device task that will verify it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-U12-001**: Starting the lock with an uncommitted or untracked source file is refused 100% of the time, before
  anything is built, naming the file.
- **SC-U12-002**: In a fresh lock run, 0 earlier results are reused: every piece of the set runs and records a new
  result at the locked commit.
- **SC-U12-003**: Every lock piece finishes or stops within 540 s; an interrupted run resumes with 0 passed pieces
  rerun and 0 unfinished pieces counted.
- **SC-U12-004**: On the real repository the free-half plan lists every piece of the 50 free experiences, its dry run
  passes, and the real `prepare`, one-experience (both runtimes), `audits` and `release` pieces pass; on fixtures a
  completed run writes a manifest that validates.
- **SC-U12-005**: For each of the defects named in FR-U12-009 to FR-U12-011 and FR-U12-014 (wrong count, duplicate,
  wrong tier, failed entry, missing or changed evidence, failed audit, missing purchase scenarios, forbidden or
  untasked hardware entry, corrupted or newer manifest), a fixture test shows validation failing with that reason
  (at least 12 tests).
- **SC-U12-006**: Recording a lock gate succeeds only with a valid manifest at the sealed commit: fixture tests show
  4 or more refusals (no manifest, invalid manifest, wrong set, other commit) and 1 acceptance per lock gate.
- **SC-U12-007**: After a tracked source change the device guard refuses and validation names the stale lock in
  100% of fixture cases; after the re-lock it passes, with every earlier revision still present.
- **SC-U12-008**: All lock-tooling tests run on the host in under 10 s each, with no simulator or device started.
- **SC-U12-009**: No device is contacted; the existing tests and the reference regression (7 of 7) pass.

## Assumptions

- The lock pieces reuse UA-F09's verification of one experience, the package and app test tools with their limits,
  and the release checks; the lock adds the orchestration, the freshness rule, the manifest and the ledger rule.
- A full free-half run takes hours of wall-clock time on this machine; it is run in pieces in the background, each
  bounded, and never as one command.
- The catalog's launch scope (50 free, 50 premium) and each experience's tier come from the catalog and the ledger
  as they stand; Rounds 3 and 4 are not implemented, so the premium and full manifests are exercised only on
  fixtures until then.
- "Tracked app or framework source" means files under `Apps/`, `Packages/`, `Catalog/`, `project.yml`, the shaders
  and the build scripts the app build uses; documents, specifications, ledgers, evidence and verification
  summaries do not invalidate a lock.
- The purchase scenarios are defined by UA-F08; until it exists the premium rule is tested on fixtures.

## Excluded Scope

- Any device install, launch, test or listing; recording any lock gate.
- Premium experiences, the purchase itself (UA-F08) and the device campaign (UA-F13).
- System accessibility audits (device campaign) and the ten-minute endurance scenario inside the lock run.
- New app code, rendering, layout or saved-state changes.
