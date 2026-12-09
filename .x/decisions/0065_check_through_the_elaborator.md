# 0065: Check, prove, and serve editors through the elaborator

## Decision

`check` composes `lex`, `parse`, and `elab`. `prove`, `workspace`, `lsp`, the
benchmarks, and the command-line tool use that one path. The first-generation
`lossless`, `structural`, and `typing` components are removed.

Imports resolve through a caller-supplied loader and then the embedded builtin
library. The command-line tool loads files below the checked file's module
root and `--include` directories; in-memory callers read no files.

Proof search proposes terms through a goal interface (`goal_names`,
`goal_visibility`, `goal_accepts`, `goal_enter`). The elaborator installs a
candidate only after its kernel checker confirms the candidate's type.

## Rationale

Two kernels would let tools disagree about what is checked. The earlier
components cover a strict subset of what `elab` accepts on the owned fixtures,
and every colocated specification needs the new path.

The earlier proof search relied on the whole definition being checked again by
the kernel after candidates were installed. The new elaborator does not
re-check elaborated bodies, so candidates are verified individually where they
are proposed.

A diagnostic now carries the failing file when it is not the checked source,
because failures can occur in imports.

## Evidence

The owned fixtures report the same definition counts as before (2, 6, 10) and
`wrong_type.agda` fails with `Bool !=< Nat`. The check, prove, workspace,
language-server, benchmark, and command-line suites pass against the new path.
The language server lists records, fields, and modules as symbols in addition
to functions, datatypes, and constructors.

## Open questions

- The language server cannot import sibling files; it has no loader yet.
- Each checked file builds a new session, so builtin modules are re-checked
  per file. Sharing checked modules across requests is future work.
- Benchmark history recorded before this change measured the earlier kernel
  and is not comparable.
