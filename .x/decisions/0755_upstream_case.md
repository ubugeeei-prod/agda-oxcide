# Isolate upstream fixture inventories

Both the Agda oracle and the Dune rule generator consume the same selected
source, dependencies, flags and expected diagnostics. Keep those invariants
in the development library `agx-dev.upstream_case`. It parses inventory bytes
into private records and returns the first error with its physical row number.
The verifier owns file reads and supplies the optional flags lookup. Direct
tests can now exercise the parser without a checkout or a subprocess.

The colocated Agda specification represents distinct relative paths by
distinct natural numbers. It proves that a repeated path anywhere in the
staged input list invalidates the row. Native tests exercise both a repeated
source and a repeated dependency. The specification does not model OCaml
strings, file lookup or the sorting algorithm.

## Checks

- The five inventory tests and the existing verifier tests passed with
  `dune build -j 2 @.x/verify/runtest @.x/verify/fmt`.
- Agda 2.8.0 and the local agx checker accepted `upstream_case.agda`.
- In the same worktree, the generated accepted, rejected and feature rules
  compared byte for byte with output captured at `bac19325`. The separate
  self-check rule now includes the new specification by discovery.
