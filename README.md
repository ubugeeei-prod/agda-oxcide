# agda-oxcide (agx)

An OxCaml implementation of an integrated Agda toolchain, designed around shared
in-memory infrastructure, explicit resource ownership, and independently checked
Agda specifications beside the code.

## Motivation

Agda makes expressive programs and machine-checked mathematics possible, but long
checking and build cycles can interrupt the act of thinking. We want editing a
dependently typed program to feel immediate: check the part that changed, reuse
what is still valid, and keep memory use predictable.

agx aims to combine compilation, type checking, formatting, linting, and developer
workflows behind one coherent CLI. They should share a continuous path from
lossless syntax to resolved and checked semantics, rather than maintain
disconnected representations that lose comments, source origins, or meaning.
Programmable tree queries should make new tooling straightforward to build.

OxCaml offers explicit tools for controlling allocation, data layout, and safe
concurrency. A direct, in-memory Cranelift backend can remove generated Haskell
and an additional compiler invocation from the native compilation path. Neither
choice by itself solves the cost of dependent checking; conversion, sharing,
constraint solving, and incremental invalidation need their own careful design
and measurements.

The ambition is an exceptionally fast, readable, and beautiful language
implementation, with colocated Agda proofs and tests making its assumptions
visible. Speed must preserve the language's guarantees. Compatibility with real
Agda packages comes first, checking our own specifications follows, and measured
optimization continues from that foundation. End users should install agx and
work, without managing opam or a compiler-development environment.

Predictable resource use is part of performance. The canonical text store bounds
spelling storage and collision chains; incremental queries bound visits and
dependency depth. These limits refuse work explicitly and preserve completed
results. Semantic requests share reduction and proof-search budgets. Preemptive
cancellation and a total process-memory limit remain future work.

This repository is in Phase 1. `agx check` elaborates a substantial core of
Agda: implicit arguments, universe polymorphism, indexed families with
dependent pattern matching, `with` and `rewrite`, records with eta, modules and
imports, generalizable variables, and positivity, coverage, and termination
checking. Every Agda specification colocated in this repository is checked by
agx itself as part of `./x check`, alongside upstream Agda.
The native adapter constructs Cranelift IR in memory and supports verified
JIT execution and host object output. It lowers bounded Boolean computations
and closed natural-number arithmetic. `agx run FILE` executes a checked `main`
in that subset and prints its result. `agx dump clif FILE` renders the official
Cranelift IR for the same entry point. `agx build object FILE` emits a host
object exposing the C ABI symbol `agx_entry`. `agx build -o OUTPUT FILE`
links that entry into a standalone executable using the host C toolchain.
[Native adapter](agda-oxcide/native/README.md)
Instance search resolves checked candidates in scope. Reflection syntax, cubical
face constraints, `opaque` blocks, and floating-point literals parse, and the
checker refuses them. Coinduction, sized types, reflection, and cubical features
remain open. Five known soundness gaps are also open, among them positivity
across mutual blocks: agx can accept a module that pinned Agda rejects.
[Roadmap](agda-oxcide/roadmap.md)

## Measured progress

| Compatibility corpus | Modules accepted |
| --- | ---: |
| Agda standard library | 721 / 1,187 |
| Cubical | 1 / 1,091 |
| agda-categories | 117 / 502 |
| agda2hs libraries | 0 / 103 |
| Agda primitive modules | 0 / 36 |
| Total | 839 / 2,919 |

These results are from `agx check` at `b9fc2ca` against the pinned
fixture revisions on 2026-12-11. [Compatibility run](.x/bench/history/2026_12_11_fixture_compatibility_b9fc2ca/README.md)

The instrumented native suite at `4ed925e` reached 96.01% line coverage and
90.22% of branch outcomes across 98 implementations. [Coverage run](.x/bench/history/2026_12_11_branch_coverage_4ed925e/README.md)

For 32 modules importing `Data.Nat.Properties`, sharing checked import state
reduced median serial check time from 14.18 s to 1.59 s. Peak memory measured
155.2 MiB before and 155.7 MiB after. [Paired samples](.x/bench/history/2026_12_11_shared_import_state/README.md)

For a generated signature with 512 independently generalized types,
the median fresh check took 59 ms with agx and 8.67–8.78 s with Agda 2.8.0
on the same Apple M2 Max. [Timing conditions and samples](.x/bench/history/2026_12_11_flat_level_strengthening/README.md#agda-280-comparison)

For `Data.Nat.Properties` and its imports from standard library v2.4, the
median fresh check took 412–424 ms with agx and 43.01 s with Agda 2.8.0 on
the same machine. [Timing conditions and samples](.x/bench/history/2026_12_11_overloaded_constructor_sections/README.md#fresh-checks-of-datanatproperties)

For `Data.Fin.Properties` and its imports, the median source check took
507 ms with agx and 56.28 s with Agda 2.8.0. [Timing conditions and samples](.x/bench/history/2026_12_11_recursive_constructor/README.md#fresh-source-checks-of-datafinproperties)

For `Data.Nat.DivMod` and its imports, the median source check took
544 ms with agx and 63.89 s with Agda 2.8.0. [Timing conditions and samples](.x/bench/history/2026_12_11_local_instance_prerequisites/README.md#fresh-checks-of-datanatdivmod)

For `Data.List.Properties` and its imports, the median source check took
659 ms with agx and 75.47 s with Agda 2.8.0. [Timing conditions and samples](.x/bench/history/2026_12_11_aliased_coverage_fields/README.md#fresh-checks-of-datalistproperties)

For `Categories.Morphism` and its imports, the median source check took
146 ms with agx and 17.27 s with Agda 2.8.0. [Timing conditions and samples](.x/bench/history/2026_12_11_generalized_module_parameters/README.md#fresh-checks-of-categoriesmorphism)

For 4,000 generated definitions using a renamed hexadecimal literal
converter, fresh checks took 22.3–22.6 ms with agx and 7.72–7.74 s with
Agda 2.8.0. [Timing conditions and samples](.x/bench/history/2026_12_11_literal_converters/README.md#fresh-comparison-with-agda-280)

For 512 long string patterns and proofs of 10,000 lookups, the median
source check took 44 ms with agx and 765 ms with Agda 2.8.0.
[Timing conditions and samples](.x/bench/history/2026_12_11_literal_pattern_dispatch/README.md#long-shared-prefixes)

For a 49-clause function under 4,096 outer parameters, skipping the
termination walk for call-free bodies reduced agx's median source check
from 1.74 s to 64–65 ms. [Timing conditions and samples](.x/bench/history/2026_12_11_termination_scan/README.md)

For a recursive function under the same 4,096-parameter telescope, direct
slot lookup and sparse size-change matrices reduced agx's median source
check from 2.33–2.36 s to 110–113 ms. Peak RSS fell from 84 to 36 MiB.
[Timing conditions and samples](.x/bench/history/2026_12_11_sparse_size_change/README.md)

For an 8 MiB ASCII string literal, formatting fell from 64 ms to
9–10 ms with byte-identical output. The isolated lexer was 16.4–16.6
times faster on the same source. [Timing conditions and samples](.x/bench/history/2026_12_11_text_literals/README.md)

![Historical verification, compatibility, and performance snapshot](.x/bench/dashboard.svg)

## Development

Development supports Apple Silicon macOS and x86-64/ARM64 Linux. Choose the
environment that fits your machine.

With Nix, install Git and Nix with flakes enabled. Each task can run through
the flake app or through the tracked launcher; both run the same task program:

| Task | Nix | Launcher |
| --- | --- | --- |
| Install the pinned toolchain and fixtures | `nix run .#x setup` | `./x setup` |
| Build every target | `nix run .#x build` | `./x build` |
| Run the native tests | `nix run .#x test` | `./x test` |
| Verify a change | `nix run .#x check` | `./x check` |
| Reproduce CI verification | `nix run .#x -- check --full --no-cache` | `./x check --full --no-cache` |
| Format the sources | `nix run .#x fmt` | `./x fmt` |
| Run the upstream Agda oracle | `nix run .#x oracle` | `./x oracle` |

Nix passes the words after `.#x` to the task program but reads arguments that
begin with `-` as its own options, so put `--` before those, as in
`nix run .#x -- check --full`.

`nix run .#x` builds the task program from the flake. `./x` starts the copy that
setup built in `_build/` and falls back to `nix run .#x` when `.x/x.ml` is newer,
which is slow; rebuild the copy with `opam exec --switch=. -- dune build .x/x.exe`.
[Launcher details](.x/README.md)
Both capture the `nix develop` environment once for each version of `flake.nix`
and `flake.lock`, keep it in `.tools/nix/`, and reuse it for later tasks. Remove
`.tools/nix/` to capture it again. Use `nix develop` for an interactive shell
with the same tools.

The owned development command bootstraps without an existing opam switch.
Setup installs pinned OxCaml `5.4.0-ox9`, Dune `3.22.2+ox`, and OCamlFormat
`0.29.0+ox`. Nix supplies upstream Agda 2.8.0 and system build tools. No external
task-runner package is required; the small platform launchers delegate tasks
to the owned native implementation.

Without Nix, provide Git, a C toolchain, Rust/Cargo/rustfmt 1.94 or newer, OCaml,
opam, autoconf, automake, pkg-config, and rsync. Bootstrap the same owned task command directly:

```sh
./x setup
./x build
```

Setup installs the pinned OxCaml tools in the local `_opam/` switch. For the full
verification suite, also provide Agda 2.8.0, `jq`, and `sha256sum`, then run:

```sh
./x check
./x oracle
```

`--system` runs tasks in your current environment instead of the captured Nix
environment. Building and running agx does not require the upstream Agda oracle
or benchmark tools.

The tracked `./x` launcher works from a fresh checkout. Use `./x build`, `./x check`, and
`./x fmt` without spelling opam switch paths. PowerShell users can use
`./x.ps1 build`; the wrapper also supports the first `setup` invocation.

`./x test` shows colored phase summaries and one bounded progress line on
interactive terminals. AI agents can use `./x --output compact --color never test`
for concise totals. Full named logs are retained in `.tools/check_logs/`.
Native tests use the owned
[`describe` / `it "should …"` / `assert_eq` helpers](lib/test/README.md).
Inspect changes to the lossless syntax, checked HIR, and verified CLIF through
their human-readable dumps. The [snapshot workflow](lib/snap/README.md)
compares the rendered bytes.

After building, run the native product directly:

```sh
_build/default/agda-oxcide/bin/agx.exe check .x/fixtures/owned/identity.agda
```

Distributed agx executables must not require Nix, opam, Dune, Rust, or Agda.
See [the CLI](agda-oxcide/bin/README.md), [development tasks](.x/README.md), and
[measurements](.x/bench/README.md) for usage and current limits.

## Workspace

| Directory | Responsibility |
| --- | --- |
| [`agda-oxcide/`](agda-oxcide/README.md) | Agda-specific syntax, semantics, tooling, and entrypoint |
| [`lib/`](lib/README.md) | Language-independent libraries used to implement the processor |
| [`apps/wasm_editor/`](apps/wasm_editor/README.md) | A browser playground that runs the agx language server in a worker |
| [`.x/`](.x/README.md) | Native development tasks, verification, benchmarks, fixtures, and decisions |

The processor depends on generic libraries. Generic libraries do not depend on
Agda syntax or types. Documentation, tests, allocation checks, and safe Agda
specifications stay beside their implementations. The root `dune-workspace`
connects independently declared packages. Decision records live under
[`.x/decisions/`](.x/decisions/README.md).

## License

Original agx code is [MIT licensed](LICENSE). External fixtures and dependencies
retain their own licenses, including file-level exceptions. See
[licensing and provenance](.x/verify/licensing.md).
