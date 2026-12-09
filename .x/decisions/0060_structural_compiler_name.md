# 0060: Name the first-generation clause compiler `structural`

## Decision

Rename `agda-oxcide/semantics/elab` to `agda-oxcide/semantics/structural`. The
short name `elab` is reserved for the elaborator with metavariables, implicit
arguments, and dependent pattern matching that replaces it.

## Rationale

The existing component compiles first-argument constructor clauses to the
`typing` eliminator. It has no unification and cannot grow into Agda
elaboration without replacing its term language. Keeping it buildable under a
name that states its concrete responsibility lets the replacement be developed
and pushed in small commits while `check`, `prove`, and the language server
stay green.

## Open questions

- `structural`, `typing`, and `lossless` are removed once `check` uses the new
  parser, kernel, and elaborator and the proof workflow is ported.
