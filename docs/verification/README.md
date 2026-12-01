# Verification records

This folder holds the tracked results of verification runs. Raw material stays out of Git.

## Experience scenarios (UA-F09)

`python3 scripts/verify_experiences.py --only <id> --runtime 27 26` runs an experience's scenarios on the iOS 27.x
and iOS 26.5 simulators (Auto-Creator.md section 22). For each experience and runtime it writes one summary:

`docs/verification/<id>/summary-<runtime>.json`

```json
{
  "schema": 1,
  "experience": "<id>",
  "runtime": "27.2",
  "runtime_build": "<build>",
  "device_type": "com.apple.CoreSimulator.SimDeviceType.<type>",
  "commit": "<commit the summary was written at>",
  "results": [{"scenario": "<name>", "result": "pass|fail|not-run", "record_sha256": "<hex>", "commit": "<hex>"}],
  "bundle": {"result": "Passed", "total": 9, "passed": 9, "failed": 0}
}
```

A summary names no simulator identifier and no device name. Each `record_sha256` is the hash of the full
evidence record (schema 1, section 22.3). That hash is computed with `artifacts.record_sha256` set to null,
because a file cannot hold its own hash.

The records themselves, the frames, the logs and the exported result-bundle attachments go to
`.autonomy/verify/<run>/`. That folder is ignored by Git and checked by `python3 scripts/check_evidence.py`. Result
bundles go to `.autonomy/xcresults/`.

## Other files

`devices-observed.json`, `environment-F00.json`, `projectm-baseline.md` and `source-hashes.json` are records of
earlier features; they are kept as they are.

## The locks (UA-F12)

`LOCK-FREE-50`, `LOCK-PREMIUM-50` and `ImplementationLock-100` (Auto-Creator.md section 22.4) are recorded only from a
lock manifest that validates (`scripts/lock_manifest.py`):

| Lock gate | Set | Manifest |
|---|---|---|
| `LOCK-FREE-50` | `free` (50 free experiences) | `docs/verification/lock-free-50.json` |
| `LOCK-PREMIUM-50` | `premium` (50 premium experiences, purchase scenarios) | `docs/verification/lock-premium-50.json` |
| `ImplementationLock-100` | `all` (100 = 50 + 50, one commit) | `docs/verification/implementation-lock-100.json` |

A lock run starts from a clean tree with fresh build products (`Build/DerivedData/lock-<set>`) and its own state
(`.autonomy/verify/lock-<set>/state.json`), and is run in pieces, each under 540 s, each as a run-check of its lock
gate:

```bash
python3 scripts/verify_experiences.py --lock free --plan
python3 scripts/migration_ledger.py run-check --gate LOCK-FREE-50 --name lock-prepare -- python3 scripts/verify_experiences.py --lock free --piece prepare
python3 scripts/migration_ledger.py run-check --gate LOCK-FREE-50 --name lock-<piece> -- python3 scripts/verify_experiences.py --lock free --next
python3 scripts/verify_experiences.py --lock free --manifest
python3 scripts/lock_manifest.py --validate docs/verification/lock-free-50.json --gate LOCK-FREE-50
python3 scripts/migration_ledger.py seal --gate LOCK-FREE-50 && python3 scripts/migration_ledger.py record --gate LOCK-FREE-50
```

The manifest's commit must be the sealed revision or one of its ancestors, with the app source unchanged since;
documents, ledgers and evidence may be committed during the run and before the record. `record` refuses a manifest
that does not validate, names another gate, comes from another history or has gone stale.

**Staleness and the re-lock.** The manifest stores the tree ids of `Apps`, `Packages`, `Catalog`, `Configs`,
`project.yml` and the submodule commits. After a committed change to any of them the lock is stale:
`migration_ledger.py validate` reports `<gate>: stale: <path> changed`, and `guard-device` and every device gate are
refused. Documents, specifications, ledgers, evidence and `scripts/` do not make a lock stale. To re-lock: fix, rerun
the affected experiences, run the lock again from `prepare`, write the new manifest, seal with `--reverify` and
record with `--reverify`. Every earlier evidence revision is kept.

Only a stale ImplementationLock-100 fails `validate` and refuses the device gates. A stale partial lock
(LOCK-FREE-50, LOCK-PREMIUM-50) is printed as `NOTICE:`, because the features between the partial locks must change
`Apps` and `Packages` and ImplementationLock-100 runs every experience again (UA-F08, 2026-12-01).

The raw runs under `.autonomy/verify/` are gitignored, so they exist only on the machine that ran the lock. When
`validate` re-checks a recorded lock in another checkout (CI), it skips such evidence when it is absent; tracked
evidence (the summaries under `docs/verification/`) and every file that is present are still hashed. `record` checks
all evidence.
