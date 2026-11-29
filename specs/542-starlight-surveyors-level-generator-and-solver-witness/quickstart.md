# Quickstart: R02-G25-02

`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` — feature 541's tests unchanged; the
manifest (100 entries, 20 per band, budgets, emphases, concepts and keep-outs); the solver's plans minimal, work counted
within 486,031, plans replayed through the play; the independent check on the two levels with the least solver work per
band (`PuzzleValidator.certify` valid with shortest p + checkpoints in bands 1–2, at most 34,770 positions; the
enumeration of every p − 1 turns and zooms, at most 8⁶ = 262,144, finding no win in bands 3–5, one test per band); the
generator deterministic with the manifest's budgets, the band profiles and the emphasis rules; witnesses
byte-identical, damaged/edited/newer refused; the pinned catalog digest; progression; content and novelty boundaries
(seeds 2_542 and 2_547); each test under 10 s (the first catalog test also pays the cached build once).

Regenerate witnesses (only after a deliberate rule change, only by the lead in the repository):
`STARLIGHT_SURVEYORS_WRITE_WITNESSES=1 swift test --package-path Packages/ExperiencesRound02 --no-parallel --filter
StarlightSurveyorsCatalogTests`.

Evidence (gate R02-G25-02), each through `python3 scripts/migration_ledger.py run-check --gate R02-G25-02 --name
<check> -- <command>`: `baseline-host`, `baseline-timing`, `baseline-round02-1`
(`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`, `-3c`, `-3e`, `-3f` as
feature 541; `host` … `host-6` (`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`);
`witnesses-write` (the regeneration command above, once); `round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`; `rendering-27`,
`rendering-26`, `experiences`, `host-full`, `reference-1`, `reference-2`; `script-tests` (alone).
