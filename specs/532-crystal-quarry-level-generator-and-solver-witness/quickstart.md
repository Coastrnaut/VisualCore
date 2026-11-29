# Quickstart: R02-G24-02

`swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry` — feature 531's tests unchanged; the
manifest (100 entries, 20 per band, budgets and emphases); the solver's plans minimal and equal to an independent brute
force (no visited set, no loss order) on the two levels per band with the smallest move space; work counted within
50 000; the generator deterministic with the manifest's budgets and the band profiles; witnesses byte-identical,
damaged/edited/newer refused, chunks off the seeds refused; the pinned catalog digest; progression; content and
novelty boundaries (seeds 2_532 and 2_537); each test under 10 s.

Regenerate witnesses (only after a deliberate rule change, only by the lead in the repository):
`CRYSTAL_QUARRY_WRITE_WITNESSES=1 swift test --package-path Packages/ExperiencesRound02 --no-parallel --filter
CrystalQuarryCatalogTests`.

Evidence (gate R02-G24-02): `baseline-*` as feature 531 (chunk 1 already with `CrystalQuarry`), `host` … `host-6`,
`round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`, `rendering-27`, `rendering-26`, `experiences`, `host-full`, `reference-1`,
`reference-2`, `script-tests` (alone), each through `python3 scripts/migration_ledger.py run-check --gate R02-G24-02`.
