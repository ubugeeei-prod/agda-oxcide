# Size defaults in sibling contexts

The pinned standard library v2.4 was checked before and after defaulting
size metavariables through their original spines.

| Checker | Accepted | Rejected | Internal errors |
| --- | ---: | ---: | ---: |
| `d1dcc1b6` | 1,071 | 113 | 3 |
| `fd308c15` | 1,074 | 113 | 0 |

The only changed rows were `Codata.Sized.Stream.Effectful`,
`Codata.Sized.Stream.Categorical`, and `Codata.Sized.Stream.Instances`.
Each previously stopped with exit 70 and `Not_found`, and each now checks.
All 777 modules accepted in the earlier
[`dd5fbe1` corpus](../2026_12_11_fixture_compatibility_dd5fbe1/README.md)
also check here.

Both checker binaries used the release profile with OxCaml 5.4.0-ox9 on
Apple M2 Max. The collector ran six processes at a time with a 30-second
deadline per source. Its JSON identifies the profile as `dev` because
that field describes the default task; these runs passed an explicit
release binary. The first run had a temporary coverage symlink next to
the build, which accounts for its dirty-tree flag; the rerun was clean.
The fixture revision and checker flags were identical.

[Baseline metadata](before.json) · [Fixed run metadata](results.json) ·
[Per-module outcomes](standard_library.json)
