# Native test coverage at 8a1857c4

The release coverage runner instrumented 113 implementations under
`lib/` and `agda-oxcide/` on Darwin arm64 and ran the full `@runtest`
alias with all five pinned fixtures. No instrumentation points were
skipped. The run used the pinned OxCaml compiler and Agda 2.8.0.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [9eb63e93](../2026_12_12_branch_coverage_9eb63e93/README.md) | 32,816 / 34,015 (96.48%) | 16,218 / 17,785 (91.19%) |
| 8a1857c446f0499aae7884030bc9603f70db1307 | 34,775 / 36,128 (96.25%) | 17,277 / 19,067 (90.61%) |

The suite reached 1,959 additional lines and 1,059 additional outcomes.
The number of missed lines rose by 154 and missed outcomes by 223.
Both coverage percentages fell as the measured code grew.

[Per-file counts](coverage.json) ·
[Native CI and safe Agda proofs](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48955139489)
