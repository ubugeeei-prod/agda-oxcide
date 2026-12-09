# 0069: One module per responsibility, each with a model and cases

## Decision

No authored source file exceeds about five hundred lines. The parser is four
modules (`concrete`, `cursor`, `grammar`, `parse`), the kernel five (`term`,
`eval`, `unify`, `print`, and the facade `core`), and the elaborator
twenty-one. Each module is its own Dune library with a safe Agda model and a
test executable beside it.

Stages that are mutually recursive in the language (expressions contain
`let` and pattern-matching lambdas; clauses contain `where`, `with`, and
`rewrite`) meet through a record of hooks stored in the elaboration state,
assembled once in `elab`. There are no global forward references.

The with/rewrite entry module is named `auxiliary`: `with_clauses` is not a
valid Agda module name, because `with` is a keyword, and the specification
must share the implementation's basename.

## Rationale

Owner request (2026-12-10): files of at most about five hundred lines, and
proofs and tests above all. The elaborator was one file of about 3,400 lines
with one specification and fourteen cases; a failure could not be traced to a
responsibility, and the specification said nothing about most of it.

Global `ref` cells for forward references would be shared by every
elaboration state in the process. A hook record per state keeps states
independent, which checking modules on several domains requires.

## Evidence

`dune build @all` and every test pass. Line counts: the largest elaborator
module is 434 lines, the largest kernel module 396, the largest parser module
445. The twenty-one elaborator modules have 135 named cases between them, the
kernel modules 41, the parser modules 32. Every model is checked by upstream
Agda 2.8.0 and by agx.

## Open questions

- `agda-oxcide/lsp/lsp.ml`, `.x/bench/bench.ml`, and `.x/verify/verify.ml`
  were still over the limit; 0072 resolves them.
- The models are small: most state laws of a list or Boolean model of one
  aspect of their module. None is a refinement proof.
