# Scope filter and rebind match the rebuild they replaced

Commit 6b262ce replaced the rebuild used by module application and by
`open` without `using`. That rebuild added each kept binding, in
increasing name order, to an empty scope. The replacement is
`Scope.filter` and `Scope.rebind`, which filter or map the name map and
rebuild only the operator index from the names in increasing order. The
benchmark record shows identical output on the standard library, and
[`scope.agda`](../../agda-oxcide/semantics/scope/scope.agda) now states
why.

Module `Rebuild` represents a name map by its bindings in strictly
increasing name order and models `Names.add` as ordered insertion. It
takes the operator-index update as an arbitrary per-binding `step`, as
`index_parts` is. It proves:

- `insert-end`, `adds-sorted`: adding sorted bindings appends them and
  folds `step` over them in order.
- `filter-rebuild`: filtering a sorted map gives the same names and
  index as rebuilding the kept bindings.
- `rebind-rebuild`: the same holds for mapping the bindings' values.

The model does not represent the balanced trees of `Map`, the module
map, or what `index_parts` computes. It assumes that `Names.filter`,
`Names.mapi`, and `Names.fold` visit bindings in increasing key order,
as OCaml's `Map` documents. This is a specification proof about the
model. It is not a refinement proof of `scope.ml`.

The executable conformance test "should filter and rebind as rebuilding
the kept bindings would" builds a scope of operators that share name
parts. It compares the names and the operator index from `Scope.filter`
and `Scope.rebind` with those from adding the same bindings in order to
an empty scope.
