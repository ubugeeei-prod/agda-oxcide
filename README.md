# agda-oxcide (agx)

![agda-oxcide, an Agda toolchain in OxCaml, with an engraving of Euclid](.x/assets/readme_hero.jpg)

An Agda toolchain in OxCaml: checking, formatting, linting, a language server,
and native compilation, built on one lossless syntax tree and shared in-memory
state. Agda specifications of the implementation sit beside the code.

[Open the Playground](https://ubugeeei-prod.github.io/agda-oxcide/playground/)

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
agree with pinned Agda. The [roadmap](agda-oxcide/roadmap.md) tracks remaining
language support and proof obligations.

The [JIT](agda-oxcide/jit/README.md) executes closed Boolean and natural-number
programs with `agx run` and specializes unary Boolean entries with `--arg`. The [AOT compiler](agda-oxcide/aot/README.md) builds
the closed scalar subset with Cranelift. A
[browser playground](apps/wasm_editor/README.md) runs the language server in
WebAssembly.

## Measured progress

### Language coverage

<!-- feature-matrix:start -->
The [feature suite](.x/fixtures/owned/features/README.md) agrees with Agda 2.8.0
on **970 / 1067 cases (90.91%)** across 50 chapters.
agx accepts 547 of 606 positive cases and rejects 423 of 461 negative cases.
There are 94 unsupported cases, 1 exhausted, 2 other mismatches,
0 known wrong acceptances and 0 unrecorded cases.
<!-- feature-matrix:end -->

### Pinned package coverage

| Compatibility corpus | Modules accepted | Incomplete | Measured revision |
| --- | ---: | ---: | --- |
| Agda standard library | 1,084 / 1,187 | 0 | [`8a1857c4`](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/all/standard_library.json) |
| Cubical | 105 / 1,091 | 0 | [`8a1857c4`](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/all/cubical.json) |
| agda-categories | 423 / 502 | 66 | [`8a1857c4`](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/all/agda_categories.json) |
| agda2hs libraries | 17 / 103 | 81 | [`8a1857c4`](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/all/agda2hs.json) |
| Agda primitive modules | 10 / 36 | 0 | [`8a1857c4`](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/all/agda.json) |
| **Total** | **1,639 / 2,919** | **147** | [Full report](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/all/results.json) |

The 147 incomplete checks include 66 timeouts and 81 out-of-range literals.
All 18 previously accepted modules that timed out passed a
[separate retry without the deadline](.x/bench/history/2026_12_12_fixture_reruns/README.md).
The [standard library and Cubical reruns](.x/bench/history/2026_12_12_fixture_reruns/README.md)
at `931f3514` and `b6fbbcdd` retained all 2,278 verdicts.

[Run conditions and changes since `fd308c15`](.x/bench/history/2026_12_12_fixture_compatibility_8a1857c4/README.md)
· [Remaining failures](agda-oxcide/roadmap.md#where-the-standard-library-fixture-stands)

### Native test coverage

The [instrumented test run at `b6fbbcdd`](.x/bench/history/2026_12_12_branch_coverage_b6fbbcdd/README.md)
covered 113 implementations with zero skipped instrumentation points.

| Metric | Reached | Coverage |
| --- | ---: | ---: |
| Lines | 34,991 / 36,262 | 96.49% |
| Branch outcomes | 17,436 / 19,158 | 91.01% |

[CI at the same revision](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48960295101)
ran 4,131 named tests. All 135 audited modules have tests and safe Agda
specifications. Refinement of the native implementation remains open.

The [index splitting suite](.x/bench/history/2026_12_12_branch_coverage_b6fbbcdd/README.md#index-splitting)
detected **174 of 255 mutations (68.24%)** at `b6fbbcdd`. A new
[field order test](.x/decisions/0759_irrelevant_field_positions.md) caught two
more mutations on the same implementation. There were 81 survivors,
no exclusions and no timeouts.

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
_build/default/agda-oxcide/bin/agx.exe check .x/fixtures/owned/identity.agda
```

Distributed agx executables need no Nix, opam, Dune, Rust, or Agda.
[CLI](agda-oxcide/bin/README.md)

## Workspace

| Directory | Responsibility |
| --- | --- |
| [`agda-oxcide/`](agda-oxcide/README.md) | Agda syntax, semantics, tooling, and the `agx` entrypoint |
| [`lib/`](lib/README.md) | Language-independent libraries |
| [`apps/wasm_editor/`](apps/wasm_editor/README.md) | Browser playground |
| [`.x/`](.x/README.md) | Development tasks, verification, benchmarks, fixtures, and [decisions](.x/decisions/README.md) |

## License

Original agx code is [MIT licensed](LICENSE). Fixtures and dependencies keep
their own licenses. [Licensing and provenance](.x/verify/licensing.md)
