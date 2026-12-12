# agda-oxide (agx)

![agda-oxide, an Agda toolchain in OxCaml, with an engraving of Euclid](.x/assets/readme_hero.jpg)

An Agda toolchain in OxCaml: checking, formatting, linting, a language server,
and native compilation, built on one lossless syntax tree and shared in-memory
state. Agda specifications of the implementation sit beside the code.

[Open the Playground](https://ubugeeei-prod.github.io/agda-oxide/playground/)

The goal is checking that feels immediate without weakening Agda's guarantees.
Compatibility with real Agda packages comes first. Optimization is measured.

## Status

`agx check` covers a substantial core of Agda:
- implicit arguments and universe polymorphism
- indexed families and dependent pattern matching
- `with` and `rewrite`
- records with eta
- modules and imports
- generalization
- instance search
- positivity, coverage, and termination checking

`agx check --safe` applies Agda's safe-mode rules to every module checked in
the invocation, including imports.

The checker also supports parts of cubical Agda, reflection, sized types,
coinduction, `Prop`, rewriting, and erasure. The
[feature matrix](.x/fixtures/owned/features/README.md) records the cases that
agree with pinned Agda. The [roadmap](agda-oxide/roadmap.md) tracks remaining
language support and proof obligations.

The [JIT](agda-oxide/jit/README.md) executes closed Boolean and natural-number
programs with `agx run` and specializes unary Boolean entries with `--arg`. The [AOT compiler](agda-oxide/aot/README.md) builds
the closed scalar subset with Cranelift. A
[browser playground](apps/wasm_editor/README.md) runs the language server in
WebAssembly.

## Measured progress

### Language coverage

<!-- feature-matrix:start -->
The [feature suite](.x/fixtures/owned/features/README.md) agrees with Agda 2.8.0
on **976 / 1067 cases (91.47%)** across 50 chapters.
agx accepts 552 of 606 positive cases and rejects 424 of 461 negative cases.
There are 89 unsupported cases, 0 exhausted, 2 other mismatches,
0 known wrong acceptances and 0 unrecorded cases.
<!-- feature-matrix:end -->

The [upstream regression suite](.x/decisions/0794_index_domains_and_forcing.md#checks)
also passed all 216 selected successes and 388 selected rejections.

### Pinned package coverage

The [agda2hs rerun at `7753ec97`](.x/bench/history/2026_12_12_branch_coverage_7753ec97/README.md#agda2hs)
accepted **70 / 103** modules, retaining all 46 accepted at `f584101b`.
All checks finished. Agda 2.8.0 accepted all 103 with the manifest flags
and 65 with the additional `--double-check` flag. The table keeps the
last run of all five packages together.

| Compatibility corpus | Modules accepted | Incomplete | Measured revision |
| --- | ---: | ---: | --- |
| Agda standard library | 1,084 / 1,187 | 0 | [`5035c396`](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/all/standard_library.json) |
| Cubical | 105 / 1,091 | 0 | [`5035c396`](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/all/cubical.json) |
| agda-categories | 430 / 502 | 57 | [`5035c396`](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/all/agda_categories.json) |
| agda2hs libraries | 17 / 103 | 81 | [`5035c396`](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/all/agda2hs.json) |
| Agda primitive modules | 10 / 36 | 0 | [`5035c396`](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/all/agda.json) |
| **Total** | **1,646 / 2,919** | **138** | [Full report](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/all/results.json) |

The 138 incomplete checks include 57 timeouts and 81 out-of-range literals.
Both previously accepted modules that timed out passed a
[separate retry without the deadline](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/categories_retry.txt).

[Run conditions and changes since `8a1857c4`](.x/bench/history/2026_12_12_fixture_compatibility_5035c396/README.md)
· [Remaining failures](agda-oxide/roadmap.md#where-the-standard-library-fixture-stands)

### Native test coverage

The [instrumented test run at `7753ec97`](.x/bench/history/2026_12_12_branch_coverage_7753ec97/README.md)
covered 114 implementations with zero skipped instrumentation points.
Compared with `f584101b`, tests missed 8 more lines and 17 more branch outcomes.

| Metric | Reached | Coverage |
| --- | ---: | ---: |
| Lines | 35,717 / 37,026 | 96.46% |
| Branch outcomes | 17,958 / 19,734 | 91.00% |

[CI at the same revision](https://github.com/ubugeeei-prod/agda-oxide/actions/runs/48971276658)
ran 4,326 named tests. All 138 audited modules have tests and safe Agda
specifications. Refinement of the native implementation remains open.

The [mutation tests](.x/bench/history/2026_12_12_branch_coverage_7753ec97/README.md#mutation-testing)
detected **161 / 166 (96.99%)** changes to bounded natural arithmetic and
**243 / 362 (67.13%)** changes to index splitting. Neither run excluded
any mutations or timed out. The lexer tests detected **666 / 817** changes,
with 128 survivors and 23 timeouts. The [size-change tests](.x/decisions/0774_size_change_boundaries.md)
detected **310 / 334** changes, with 19 survivors and 5 timeouts.

### Performance

Fresh source checks, median, against Agda 2.8.0 on the same Apple M2 Max:

| Module and its imports | agx (s) | Agda 2.8.0 (s) |
| --- | ---: | ---: |
| `Data.Nat.Properties` | 0.41–0.42 | 43.01 |
| `Data.Fin.Properties` | 0.51 | 56.28 |
| `Data.Nat.DivMod` | 0.54 | 63.89 |
| `Data.List.Properties` | 0.66 | 75.47 |
| `Categories.Morphism` | 0.15 | 17.27 |

Registering 4,096 separate rules for one rewrite head took 365 ms after
sharing the active rules, down from 474 ms on the same machine.
[Paired measurements](.x/bench/history/2026_12_12_rewrite_view_reuse/README.md#one-active-head)

Release builds at `dd5fbe1` retire 23–33% fewer instructions than at `4cb7856`
on six checks with equal outcomes, but a serial 12-module check peaks 63% higher.
[Comparison](.x/bench/history/2026_12_11_session_performance_dd5fbe1/README.md)

For a 265 KB document with a long ASCII comment, the median LSP full edit
and outline request fell from 3.19 ms to 1.55 ms with identical replies.
[Comparison](.x/bench/history/2026_12_12_text_index_construction/README.md)

Conditions, samples, and more workloads are in the
[benchmark history](.x/bench/README.md).

![Historical verification, compatibility, and performance snapshot](.x/bench/dashboard.svg)

## Development

Development runs on Apple Silicon macOS and on x86-64/ARM64 Linux. With Nix
(flakes enabled):

```sh
./x setup      # pinned OxCaml toolchain and fixtures
./x check      # formatting, audits, specifications, and native tests
./x test       # native tests only
./x oracle     # upstream Agda 2.8.0 oracle
```

`nix run .#x -- <task>` runs the same tasks. Without Nix, provide Git, a C
toolchain, Rust 1.94+, OCaml, opam, autoconf, automake, pkg-config, and rsync.
`./x setup` then installs the pinned switch in `_opam/`.
[All tasks and options](.x/README.md)

Run the checker after building:

```sh
_build/default/agda-oxide/bin/agx.exe check .x/fixtures/owned/identity.agda
```

Distributed agx executables need no Nix, opam, Dune, Rust, or Agda.
[CLI](agda-oxide/bin/README.md)

## Workspace

| Directory | Responsibility |
| --- | --- |
| [`agda-oxide/`](agda-oxide/README.md) | Agda syntax, semantics, tooling, and the `agx` entrypoint |
| [`lib/`](lib/README.md) | Language-independent libraries |
| [`apps/wasm_editor/`](apps/wasm_editor/README.md) | Browser playground |
| [`.x/`](.x/README.md) | Development tasks, verification, benchmarks, fixtures, and [decisions](.x/decisions/README.md) |

## License

Original agx code is [MIT licensed](LICENSE). Fixtures and dependencies keep
their own licenses. [Licensing and provenance](.x/verify/licensing.md)
