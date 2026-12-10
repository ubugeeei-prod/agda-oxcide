# 0210 Linear constructor indices in matches without K

When an equality of constructor applications is decomposed under
`--without-K`, rechecking an already equal field can look like applying
deletion to an equality of unrelated variables. A field determined by the
constructor's result indices is already fixed by the type of the two
applications. For example, the endpoints of `s≤s` are fixed by `suc m`
and `suc n`. Its proof argument still has to be checked.

At declaration time, certify result indices made up of distinct constructor
fields, possibly nested in fully applied constructors of unindexed data.
Record those fields in the same order as the constructor values. At a
matching split, omit a certified field equation only if both fields are
convertible in the current refined context. Keep all other equations.
Fixed indices, nonlinear indices, and arbitrary applications use the
existing unification rules.

The colocated safe Agda example exercises successor injectivity. The
executable cases also reject a repeated index and an unforced reflexive
equation. General proof-relevant unification remains open.

[Agda restrictions without K](https://agda.readthedocs.io/en/v2.8.0/language/without-k.html) · [Corpus and timing results](../bench/history/2026_12_11_linear_constructor_indices/README.md)
