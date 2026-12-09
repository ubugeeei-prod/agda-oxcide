# Separate the language processor from its generic infrastructure

The repository root is a workspace. `agda-oxcide/` is the language processor;
`lib/` contains language-independent libraries used to implement it. Text storage,
allocation, data structures, and transport codecs do not belong beside Agda
syntax or dependent type checking in one undifferentiated library directory.

The processor owns its entrypoint and reusable syntax, semantics, formatting,
linting, proof assistance, workspace, and editor APIs. Linting can depend on both
syntax and semantics. `check` is a source-to-checked-result facade; it is not the
parent or implementation of `typing`. Directory ownership does not encode the
sequence of passes. Public Dune dependencies encode that sequence.

Enforce the boundary in verification: generic libraries may depend only on other
generic libraries and bundled runtime modules. Production libraries may not
depend on developer libraries. Tests may use developer-only subprocess support.
Native tests include a forbidden reverse dependency.

Rust keeps compiler components and supporting crates under `compiler/`; its
`library/` is the target language's standard library. Go places executable tools
under `src/cmd/` with shared internal packages. LLVM distinguishes reusable ADT
and Support infrastructure from IR, analysis, and code generation libraries.
These projects establish explicit package boundaries without a universal folder
name. References inspected on 2026-12-09:

- https://github.com/rust-lang/rust/tree/main/compiler
- https://github.com/rust-lang/rust/tree/main/library
- https://go.dev/src/cmd/
- https://github.com/llvm/llvm-project/tree/main/llvm

# Keep developer work native and colocate documentation

`x/` owns development tasks, verification, measurement, shared fixtures, and
decision records. Replace `just` and authored shell task/test scripts with OxCaml
using the bundled standard library. The bootstrap executable is built by Nix's
standard OCaml toolchain; the same source is compiled and tested with pinned
OxCaml. Neither path introduces a third-party OCaml library or a production
runtime dependency. Rust's `x` uses shell and Python; only its task-entrypoint
role is adopted here.

Nix is optional. `--system` executes the same tasks in the caller's environment;
the source entrypoint bootstraps from an existing OCaml and opam installation.
The README lists system prerequisites separately from the pinned Nix path.
A native test runs the toolchain task with mock OCaml executables and a PATH
containing no Nix binary, and checks both global-option orders.

Use `x/decisions/` for rationale, not an append-only runtime log. Colocate source
documentation, unit tests, allocation tests, and specifications. Keep benchmark
documentation and historical samples in `x/bench/`. Preserve historical raw
samples byte-for-byte and distinguish model proofs from native refinement.
