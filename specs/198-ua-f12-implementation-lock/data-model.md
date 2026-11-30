# Data model: UA-F12

## Lock manifest (schema 1)

`docs/verification/lock-free-50.json`, `docs/verification/lock-premium-50.json`,
`docs/verification/implementation-lock-100.json`; sorted keys, two-space indent, LF.

| Field | Type | Rule |
|---|---|---|
| `schema` | int | exactly 1; any other value is refused (no migration) |
| `set` | `free` / `premium` / `all` | matches the file name and the gate |
| `gate` | string | `LOCK-FREE-50`, `LOCK-PREMIUM-50` or `ImplementationLock-100` |
| `commit` | 40 hex | the locked commit; equals the gate evidence's `revision` at record |
| `tree` | 40 hex | `git rev-parse HEAD^{tree}` at the run's start |
| `source_trees` | {path: 40 hex} | `Apps`, `Packages`, `Catalog`, `Configs`, `project.yml` |
| `submodules` | {path: 40 hex} | `External/projectm-ios`, `Vendor/angle` |
| `catalog_sha256` | 64 hex | SHA-256 of `Catalog/experiences.json` |
| `tools` | object | `xcode`, `swift`, `sdk`, `host_os` |
| `runtimes` | list | `{version, build}` for 27.x and 26.5 |
| `pieces` | list | `{name, command, exit_code, seconds, attestation, attestation_sha256}` for every piece |
| `audits` | `pass` / `fail` | the `audits` piece |
| `release` | `pass` / `fail` | the `release` piece |
| `experiences` | list | one entry per experience of the set, sorted by id |
| `limits` | list of strings | known platform limits stated in the report |

## Experience entry

| Field | Rule |
|---|---|
| `id`, `code`, `tier` | in the catalog's launch scope with that tier; unique |
| `results` | keyed by the runtime versions of `runtimes` (for example `{"27.2": "pass", "26.5": "pass"}`): host, package and scenario pieces |
| `evidence` | list of `{path, sha256}`: the scenario summaries and records the pieces wrote; every file exists with that hash |
| `purchase` | premium only: `{"locked-without-entitlement": "pass", "opens-with-entitlement": "pass"}` per runtime |
| `pending_hardware` | list of `{capability, device_task}`; capability in the allowed list (research R8) |

## Validation (one function, shared)

Counts by set (all 100 = 50 free + 50 premium; free 50; premium 50); no duplicate; every id in launch scope with
its tier; every result pass; every evidence hash matches; `audits` and `release` pass; premium entries carry passing
purchase results; pending-hardware entries allowed and tasked; schema 1. The ledger adds: the manifest's `gate`
equals the gate being recorded and `commit` equals the sealed evidence's `revision`. Staleness: any
`source_trees`/`submodules` value differs at HEAD.

## Lock run state (ignored)

`.autonomy/verify/lock-<set>/state.json`: `{commit, tree, set, started, pieces: {name: {result, at, attestation}}}`.
A piece counts only when the state's commit and tree equal HEAD's; otherwise the run is invalid and restarts at
`prepare`.

## Transitions

`prepare` → pieces (any order the plan allows, each pass or fail) → `--manifest` (only when every piece passed) →
gate `run-check`s sealed → `record` (validated) → stale on a source change → re-lock (`prepare` again, record with
`--reverify`; earlier revisions kept).
