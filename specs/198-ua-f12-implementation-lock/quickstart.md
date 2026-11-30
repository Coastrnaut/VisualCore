# Quickstart: UA-F12

No command contacts a device. Long commands are run in the background, each under its limit.

## Tooling (host, seconds)

```bash
python3 scripts/test_scripts.py
```

Expected: the new `scripts/tests/test_lock_manifest.py`, `test_verify_lock.py` and `test_ledger_lock.py` pass with
the rest, run alone.

## The lock on the real repository (free set)

```bash
python3 scripts/verify_experiences.py --lock free --plan
```

```bash
python3 scripts/verify_experiences.py --lock free --dry-run
```

```bash
python3 scripts/migration_ledger.py run-check --gate UA-F12 --name lock-prepare -- python3 scripts/verify_experiences.py --lock free --piece prepare
```

```bash
python3 scripts/migration_ledger.py run-check --gate UA-F12 --name lock-app-build -- python3 scripts/verify_experiences.py --lock free --piece app-build
```

```bash
python3 scripts/migration_ledger.py run-check --gate UA-F12 --name lock-sts-scenarios-27a -- python3 scripts/verify_experiences.py --lock free --piece r02-g25.starlight-surveyors/scenarios-27a
```

Expected: the plan lists every piece of the 50 free experiences; the dry run exits 0; `prepare` and the Starlight
Surveyors pieces (host, package-27, package-26, then `app-build` and scenarios-27a, -27b, -26a, -26b), `audits`
and `release` exit 0; run-check names are single-use, so a rerun takes a new name (`-r2`, …). The
complete free run, `--manifest` and the recording of `LOCK-FREE-50` belong to that gate.

## Evidence commands of the brief

```bash
python3 scripts/verify_experiences.py --lock free --plan
```

```bash
python3 scripts/migration_ledger.py validate
```

```bash
python3 scripts/migration_ledger.py guard-device
```

Expected: the plan prints; validation passes with 0 problems; the device guard exits 1 ("implementation-first
policy") because `ImplementationLock-100` is not recorded, which is the required behavior. Run-check refuses shell
and inline-script wrappers, so the refusal is recorded through the tracked test that runs the guard on the real
repository:

```bash
python3 scripts/migration_ledger.py run-check --gate UA-F12 --name guard-device-refuses -- python3 -m unittest discover -s scripts/tests -p test_ledger_lock.py -k test_guard_device_refuses_until_the_lock
```

## When VisualCore changes

This feature changes no VisualCore source (research R9), so `python3 scripts/check_public_api.py --update` and
`python3 scripts/check_documented_api.py` are not needed; the seven-step ProjectM reference regression still runs in
two chunks:

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
