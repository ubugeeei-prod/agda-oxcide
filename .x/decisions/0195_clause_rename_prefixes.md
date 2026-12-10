# 0195: Rebuild only the changed clause scope prefix

Clause pattern names can override inherited bindings and names from
`with ... in`. Keep the precedence scan in source order and encode a
repeated binding as a returned value. Report the diagnostic at its
original token after the scan. The normal scan only writes into its
provided array and is checked with `[@zero_alloc]`.
Adding `Bytes.create` to this scan in an isolated build triggered the
compiler check.

Record the winning names in one nullable array indexed by slot. Rebuild
the prefixes of the lookup names and binder names through the last
replacement. Share their older tails and keep the telescope anchor used
by generalization and field notation. A binder whose spelling already
matches can be reused.

The [comparison](../bench/history/2026_12_11_clause_renames/README.md) uses
the compiled source checker, in-process typing, and a framed LSP edit
stream. A stack-backed array for small clauses increased peak RSS in the
edit stream by about 5.5%. The retained implementation uses one exact-size
heap array and avoids copies of the older scope.

[OxCaml zero-allocation checker](https://oxcaml.org/documentation/miscellaneous-extensions/zero_alloc_check/)
