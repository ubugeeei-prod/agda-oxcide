# Local definitions: let and where

Owned conformance cases for the Agda user manual page
[Local definitions: let and where](../../../git/agda/doc/user-manual/language/let-and-where.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_letbound_function` (accept): A let-expression defines local abbreviations, including functions given by a single clause with variable patterns.
- `ex02_reject_recursive_letbinding` (reject): A let-bound function must make sense as a lambda expression, so it cannot call itself: its own name is not in scope in its clauses.
- `ex03_reject_letbinding_datatype_match` (reject): A let-bound function cannot be defined by matching on an inductive datatype.
- `ex04_letbound_recordtype_match` (accept): Matching on a record type is allowed in the left-hand side of a let-bound function.
- `ex05_sequential_letbindings` (accept): Earlier let bindings are in scope in later ones, and signatures can be left out when Agda can infer them.
- `ex06_letbindings_substituted` (accept): A let-expression means the substitution of its bindings into the body, so it is definitionally equal to the substituted term.
- `ex07_letbinding_recordpattern` (accept): `let (c x y z) = t in u` binds each variable to the matching projection of `t`.
- `ex08_reject_letbinding_infinite_recordtype` (reject): Let-bound record patterns are not allowed for coinductive records.
- `ex09_letbinding_opens_namespace` (accept): A let-expression can open a module locally, here applied to a local value.
- `ex10_whereblock_definitions` (accept): A where-block attaches arbitrary local definitions to a clause, including recursive functions defined by pattern matching.
- `ex11_reject_signature_binder_whereblock` (reject): Only the pattern variables of the parent clause are in scope in its where-block. Without the binder `{A}`, the signature's `A` is not.
- `ex12_reject_whereblock_outside_parent` (reject): Definitions in an anonymous where-block are not visible outside their parent clause.
- `ex13_named_whereblock` (accept): A where-block named with `module Rev where` is visible outside the parent clause as a module parameterised by the clause's variables.
- `ex14_anonymous_namespace_whereblock` (accept): `module _ where` makes the local definitions visible outside the parent clause without qualification. Outside, `twice` takes the clause variable `n` as an extra first argument.
- `ex15_hidden_parent_named_whereblock` (accept): If the parent is private, its named where-module is private too, but the declarations inside it are not, so a public alias exposes them.
- `ex16_hidden_parent_anonymous_whereblock` (accept): A private parent does not make the definitions of its `module _ where` block private.
- `ex17_reject_explicitly_hidden_local` (reject): Local definitions can be declared private explicitly, after which they are not in scope outside the module.
- `ex18_proving_about_local_functions` (accept): A named where-module lets a proof refer to the local function of the parent definition.
- `ex19_hidden_helper_for_proofs` (accept): Alternatively, a private top-level helper stays invisible to importers but can still be used in proofs in this module.
- `ex20_letexpression_versus_whereblock` (accept): The same local helper written with a let-expression, with an inferred signature, and with a where-block.
- `ex21_unsigned_local_definitions` (accept): Local definitions without signatures, in a let and in a where.
- `ex22_several_local_definitions` (accept): A let or a where-block may hold several definitions; a where-block may also hold recursive, pattern-matching ones.
- `ex23_combining_letexpression_whereblock` (accept): A let-expression in the body may use a function from the clause's where-block.

## agx status

agx rejects 5 of the 6 rejected cases. It accepts `ex03_reject_letbinding_datatype_match`, a parity gap
reported to the parity-gap lane: agx allows a let-bound function to match on a datatype.
agx refuses 3 of the 17 accepted cases: `ex14_anonymous_namespace_whereblock`, `ex16_hidden_parent_anonymous_whereblock`, `ex20_letexpression_versus_whereblock`.
