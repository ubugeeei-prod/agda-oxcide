# 0072: An owned S-expression reader, and the last files over the limit

## Decision

The reader for Dune files and dependency reports moves from `.x/verify` to
`lib/sexp` (`agx-sexp`). It is a loop with an explicit stack instead of a
recursive descent, bounds depth and the number of values, and reports
malformed input with a byte offset.

The language server and the benchmark tool are split like the elaborator
(0069): `lsp` into `wire`, `sync`, `outline`, `edits`, and the session;
`bench` into `workloads`, `stages`, `measure`, and the command line. With the
reader gone `verify.ml` is under the limit and stays one module.

## Rationale

Owner request (2026-12-10): files of at most about five hundred lines, and
language-independent code under `lib/`. An S-expression reader depends on
nothing in this project.

The recursive reader used one stack frame per level of nesting, so a deeply
nested input could exhaust the call stack. Input-driven recursion must be
bounded. With an explicit stack, depth is data, and the bound is a
comparison.

Handlers of the language server now take a workspace or a document instead
of the session, and the benchmark's workloads are libraries. Both were only
testable through a protocol exchange or a subprocess before.

## Evidence

`lib/sexp`: six named cases, including an input nested 200,000 deep, and a
model of the same loop proving that written values are read back unchanged
and that unbalanced input is refused. `lsp`: 41 named cases across five
modules where there were 12. `bench`: 23 across four where there were 5. The
verifier's own four cases and its dependency check pass with the new reader.
Every new model is checked by upstream Agda 2.8.0 and by agx. Line counts:
`lsp.ml` 197 (was 606), `bench.ml` 110 (was 536), `verify.ml` 466 (was 520).

## Open questions

- `verify.ml` still mixes fixture, proof, and dependency checks. It reads the
  fixture manifest through `jq`; `lib/json` could replace that and make the
  manifest rules testable in process.
- The models of `wire`, `outline`, and `sexp` take scalar or token boundaries
  as given.
