# Data model: R03-G03-02

| Entity | Fields | Rules |
|---|---|---|
| ProductSearchOutcome (shared) | work, finished, solutionCount, refutation? | work ≤ budget; counts saturate at 2⁶²; refutation nil past the keep limit or when unfinished |
| ProductRefutation (shared) | domainSizes, entries | sizes ≥ 1, ≤ 64 variables; entries in odometer order; ≤ 65,536 entries kept by Prism |
| RefutationEntry (shared) | deadEnd(prefix, constraint) or solution(values) | prefix shorter than the variable count; solution of full length |
| FingerprintChain (shared) | the text bytes | each appended fingerprint plus LF; digest = SHA-256 hex |
| PrismWitness | target, turns, turnCount, fewestSets, solvingSettings, isUnique, work, contrast?, certificate? | turns = distance(start, target); isUnique ⇔ solvingSettings = 1 |
| PrismContrast | move, block | the move does not solve; block as the commit gives |
| PrismSolverResult | solved, trivial, unsolvable(work, certificate?), undecided(work) | no verdict past the budget |
| PrismSolverError | budget(Int), start(String) | reason code `r3-g03.solver` |
