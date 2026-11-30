# Contract: the lock commands (UA-F12)

```text
python3 scripts/verify_experiences.py --lock free|premium|all --plan
  exit 0; one line per piece in order: "<n> <piece> <command>"
python3 scripts/verify_experiences.py --lock <set> --dry-run
  exit 0; the plan plus what each piece would read and write; nothing runs
python3 scripts/verify_experiences.py --lock <set> --piece prepare
  exit 2 and "FAIL: lock: <reason>" when the tree is dirty (names the files), a submodule is off its pin or a runtime
  is missing; otherwise deletes Build/DerivedData/lock-<set> and .autonomy/verify/lock-<set>, records commit and tree,
  exit 0
python3 scripts/verify_experiences.py --lock <set> --piece <name>
  exit 0 on pass, 1 on fail; exit 2 "FAIL: lock: run prepare first" or "FAIL: lock: commit or tree changed since
  prepare (<old> → <new>); run prepare again"
python3 scripts/verify_experiences.py --lock <set> --next
  runs the first piece not passed; "lock <set>: all <n> pieces passed" when none is left
python3 scripts/verify_experiences.py --lock <set> --manifest
  exit 0 and writes docs/verification/<manifest>.json when every piece passed and the manifest validates;
  exit 1 and "FAIL: lock: <problem>" per problem otherwise; also writes .autonomy/logs/lock-<set>-report.md
python3 scripts/lock_manifest.py --validate <manifest> [--gate <gate>]
  exit 0 "PASS: lock manifest <gate>: <n> experiences"; exit 1 one "FAIL: <problem>" line per problem
python3 scripts/migration_ledger.py record --gate LOCK-FREE-50|LOCK-PREMIUM-50|ImplementationLock-100
  refuses (exit 1) "lock manifest <path>: <problem>" unless the manifest validates for the gate at the sealed revision
python3 scripts/migration_ledger.py validate
  adds "PROBLEM: <gate>: lock manifest no longer validates: …" and "PROBLEM: <gate>: stale: <path> changed"
python3 scripts/migration_ledger.py guard-device
  exit 1 until ImplementationLock-100 is pass and not stale
```

Every lock piece is run by the lead as `python3 scripts/migration_ledger.py run-check --gate <lock gate> --name
lock-<piece> -- python3 scripts/verify_experiences.py --lock <set> --piece <piece>`; the piece commands set
`VISUALCORE_DERIVED_ROOT=Build/DerivedData/lock-<set>` for every build they start.

Validation problems (exact prefixes, tested): `schema <n> is not supported`, `expected <n> experiences, found <m>`,
`duplicate experience <id>`, `<id> is not in the launch scope`, `<id>: tier <t>, expected <u>`, `<id>: <runtime>
<result>`, `<id>: evidence <path> missing`, `<id>: evidence <path> changed`, `audits <result>`, `release <result>`,
`<id>: purchase scenarios missing`, `<id>: pending hardware <capability> is not allowed`, `<id>: pending hardware
<capability> has no device task`, `manifest is for <gate>`, `manifest commit <c> is not the sealed revision <r>`.
