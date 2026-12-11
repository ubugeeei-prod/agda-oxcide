# Embed Agda.Builtin.Reflection and check name literals

Every reflection case in the owned features and about 38 standard-library
modules stopped at `module not found: Agda.Builtin.Reflection`, and the
agda2hs Prelude needs the same module for its tactic arguments. This record
is the first step of reflection support: the module, its builtins, and
`quote`. The later steps are `quoteTerm` and `unquote`, the TC interpreter,
macros and unquoted declarations, and tactic arguments.

## Decision

agx embeds Agda 2.8.0's `Agda.Builtin.Float` and `Agda.Builtin.Reflection`
without their comments and JavaScript pragmas, beside the other builtin
modules in [`library.ml`](../../agda-oxcide/semantics/library/library.ml).
The declarations are Agda's.

- `quote x` is a name literal, `Name id` in the core's literals, of the
  type bound to `QNAME`. It resolves `x` as Agda's `quote` does: a defined
  name, a record field, or an unambiguous constructor; a bound variable or
  any other expression is refused. A name literal is also a pattern, split
  like the other literals, and two literals of different names are an
  impossible index equation.
- `primQNameEquality` and `primQNameLess` compare the globals that the
  names denote. Agda orders names by their internal identifiers; agx's
  global numbering plays that role, so both follow declaration order.
  `primShowQName` shows the qualified name as pinned Agda does: the
  constructor of a datatype is qualified by the datatype
  (`Agda.Builtin.Nat.Nat.zero`), a record's constructor by the enclosing
  module (`Agda.Builtin.Sigma._,_`), and a field by its record
  (`Agda.Builtin.Sigma.Σ.fst`). Pinned Agda agreed on all five forms in a
  probe.
- The floating-point operations, `primQNameFixity`, `primQNameToWord64s`,
  and the `Meta` operations are *unevaluated* primitives: each is declared
  only with Agda's type, checked against the bound builtins, and its
  applications stay stuck like those of a postulate. That can only make
  conversion incomplete, never accept an equation Agda refuses. agx has no
  float literals yet (decision 0424), so no closed float reaches them.
- `QNAME`, `AGDAMETA`, and `FLOAT` bind a postulate of type `Set`, in any
  module, as in Agda: nothing computes by these types.
- The datatype builtins of the module (`AGDATERM`, `ARG`, `ABS`, and the
  others) and the TC operations (`AGDATCM…`) may be bound only by the
  embedded builtin modules. The reflection machinery of the next steps
  trusts their shapes: an interpreter that returned `tt` for a user's
  `unify` postulate of type `Term → Term → TC ⊥` would prove `⊥`. A
  binding elsewhere is refused as unsupported, where Agda would check it
  against its expected type. A constructor builtin picks the constructor of
  its datatype among overloaded names, as `lit` is overloaded in the module.

`quoteTerm`, `unquote`, `macro` blocks, and `unquoteDecl` remain refused as
unsupported.

## Evidence

The owned reflection chapter accepts `ex01_name_literals` and rejects
`ex02_name_out_of_scope` at the missing name, both as pinned Agda does;
`./x oracle --features ch49` confirms the 20 expectations. The
other 18 cases now stop at the unsupported reflection forms instead of the
missing module. `ex03_name_fixity` and the float chapters stop at the
unsupported float literal. Unit tests in `heads_test.ml`, `pragmas_test.ml`,
`patterns_test.ml`, and `hir_dump_test.ml` cover the literals, their
patterns and index equations, the blocked operations, the refusals, and the
builtin and primitive checks.
