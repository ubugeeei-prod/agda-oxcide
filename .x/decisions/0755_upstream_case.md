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

## Match the parsed diagnostics

The same library hides the representations of warnings and rejections.
The caller supplies the selected source and the captured output. The
verifier still checks process status, chooses how to combine the streams
and reports failures with the original path. Three additional tests pin
the first missing warning, the required prefix for a located rejection
and the exact sequence for a group of unlocated errors. All eight tests
and the existing verifier suite passed. The three generated fixture rule
sets remained byte-identical.
