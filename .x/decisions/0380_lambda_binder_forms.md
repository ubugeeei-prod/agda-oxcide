# Read absurd lambdas after binders and hidden pattern binders

Agda reads `λ x ()` as `λ x → λ ()`: domain-free binders may precede an
absurd argument. The lambda grammar now stops its binders at `()` or `{}`
and gives the lambda an absurd lambda body that starts at the delimiter.
An absurd clause of `λ where` also ends at a closing delimiter of the
enclosing expression, as in `(λ where (here ()))` and
`record { trans = λ where {i = ()} }`. A braced extended lambda still
requires its own closing brace, so `λ { () ) }` remains an error.

A hidden lambda group may take its argument apart, as in
`λ {(α , m) (β , n)} h → …`. Each parenthesized item becomes a binding
with the group's visibility and the existing irrefutable pattern. The
checker already refuses patterns other than constructors of records with
eta. Quantifiers still bind names only.

The concrete tree keeps every token interval, and elaboration reuses the
existing absurd clause and binder-pattern checks. Parser cases cover both
absurd forms, the delimiter rule, and mixed hidden pattern and name
binders. The colocated safe Agda examples check with upstream Agda and agx.
Upstream Agda inserts trailing hidden arguments into a clause without
patterns, so the hidden pattern example passes its lambda as an argument.

Direct `agx check` runs of the 1,828 non-cubical pinned fixture modules
accept `Algebra.Construct.Initial`, `Algebra.Morphism.Construct.Initial`,
and `Categories.Category.Construction.Coproduct` in addition. Six
category and standard-library modules now stop at later typing
diagnostics. No other outcome changed.

[Agda lambda abstraction](https://agda.readthedocs.io/en/v2.8.0/language/lambda-abstraction.html)
