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

The [two-library rerun](agda-oxcide/roadmap.md#where-the-standard-library-fixture-stands)
through `4031c7c8` accepted 1,079 of 1,187 standard library modules and
105 of 1,091 Cubical modules. Both runs finished without incomplete checks.
The last five-corpus run below provides a common baseline.

| Compatibility corpus | Modules accepted |
| --- | ---: |
| Agda standard library | 1,074 / 1,187 |
| Cubical | 1 / 1,091 |
| agda-categories | 440 / 502 |
| agda2hs libraries | 14 / 103 |
| Agda primitive modules | 8 / 36 |
| Total | 1,537 / 2,919 |

These counts come from the pinned fixture collection at `fd308c15`.
It recorded 118 incomplete checks due to limits in agda-categories and
agda2hs.
[Run](.x/bench/history/2026_12_12_fixture_compatibility_fd308c15/README.md)
· [macOS rerun](.x/bench/history/2026_12_12_fixture_compatibility_31198f38/README.md)
· [Feature suite: every chapter of the Agda manual](.x/fixtures/owned/features/README.md)

The native test run at `9eb63e93` reached 96.48% of lines and 91.19% of
branch outcomes across 109 implementations. [Run](.x/bench/history/2026_12_12_branch_coverage_9eb63e93/README.md)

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
