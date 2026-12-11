# Record update CLI control

The baseline is `62e61cfbc01e4e58a8380086acd6f8b9edb9cf9e`. The candidate is
`62a7ef6289677c40cb3209fc4cadcc38aa9ca9f9`.
Both executables were built with the pinned OxCaml 5.4.0 compiler and Dune's
default native profile on an Apple M5 Pro running macOS 26.4.1 arm64.
The standard library fixture is `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

From the fixture workspace, both executables ran the same accepted check:

```text
agx check --diagnostics compact --color never \
  --include .x/fixtures/git/standard_library/src \
  .x/fixtures/git/standard_library/src/Data/List/Membership/Setoid/Properties.agda
```

Both reported 451 definitions, with exit 0 and no diagnostics. All stdout
bytes matched SHA-256
`c00717445cb393cb0d34d6a3eb5e5442e8174eaccf314066576775b62783dd5e`.
After one warmup per executable, `/usr/bin/time -l` measured eight alternating
pairs. The [raw samples](control.csv) include host scheduling variation.

| Metric | Baseline median | Candidate median | Median paired change |
| --- | ---: | ---: | ---: |
| Wall time | 1.595 s | 1.520 s | −0.060 s |
| User CPU time | 1.215 s | 1.205 s | −0.005 s |
| Peak RSS | 179,945,472 B | 179,855,360 B | −32,768 B |
| Instructions retired | 8,967,086,605 | 8,966,113,150 | −196,295 |

Wall time varied from 1.37 s to 3.10 s across the runs. The paired CPU,
instruction, and RSS differences are small on this control. The newly
accepted `Text.Regex.Base` is covered by the fixture conformance check.
