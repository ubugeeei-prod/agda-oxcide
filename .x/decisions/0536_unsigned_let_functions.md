# Read an unsigned let function as a lambda

A let-bound definition with arguments and no type signature, such as
`let iso X = record { … }`, is now checked as Agda's `letToAbstract` reads
it: the binding is `iso : _` with the value `λ X → …`. Each argument becomes
a lambda binder with an unknown type. A variable is a plain binder, and a
record constructor pattern takes its argument apart as a pattern binder in
a lambda does. The existing let-function validation runs first, so absurd,
dot, and literal patterns, data constructors, `with`, `rewrite`, and
`where` keep their diagnostics.

The rule applies only inside `let` and to a definition with a single clause.
Top-level and `where` definitions still need a signature, as upstream
requires. Several unsigned clauses of one name keep the "missing type
signature" diagnostic. Upstream reads them as successive shadowing bindings
and usually rejects them through a record-pattern or unsolved-meta error.
A named hidden binder such as `{n = m}` is rejected as "not a valid let
binding". Upstream accepts it, so this is a remaining false rejection.

Evidence: `Categories.Category.Equivalence.Properties` (137:11) and
`Categories.Category.Monoidal.Instance.StrictCats` (49:11) stopped at
"missing type signature" and now check. The owned feature case
`ch16_syntactic_sugar/ex06_doblock_without_binds` moves from a wrong
rejection to acceptance. Pinned Agda 2.8.0 agrees on the accepted and
rejected unit cases in `definitions_test.ml`.
