# Let the enclosing expression determine a local assumption's type

Keep the type of a local postulate open until the check that owns
the let or where block finishes. Its metavariables lie in the same
range as the surrounding clause. Top-level postulates remain due
at declaration time. Keep the immediate sort check for parameterized
size postulates and the existing ban on postulates in safe mode.

Agda 2.8.0 and agx infer the type of a used local assumption and
the result of a function with a known domain. Both reject an unused
underscore, a question mark, an underspecified function applied to
a local variable and a top-level assumption left to a later use.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#local-postulate-types)
