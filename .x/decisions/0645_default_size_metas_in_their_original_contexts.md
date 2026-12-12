# Default size metas in their original contexts

The solver clusters comparisons by every metavariable they mention and
casts as many as it can to a common context. Metas found only in an
uncastable comparison were still cluster members. Defaulting used the
solver's spines alone, so looking up one of these metas raised `Not_found`.
Sibling field contexts in `Codata.Sized.Stream.Effectful` trigger the bug.
`Codata.Sized.Stream.Categorical` and `Codata.Sized.Stream.Instances` failed
through the same import.

Keep the retained comparisons' spines for scope-dependent solver answers.
When defaulting to infinity at the end of a declaration, also use the
original spines of the comparisons left outside the solver. Infinity is
closed over either context. Checking the original comparisons in their own
contexts still decides whether those assignments are valid. The
[upstream solver](https://github.com/agda/agda/blob/v2.8.0/src/full/Agda/TypeChecking/SizedTypes/Solve.hs)
likewise defaults metas outside the solver's constraints and rechecks the
original comparisons.

The regression in `sizes_test.ml` uses two fields sharing a stream size
from their record's type. A standalone version fails with exit 70 before
the fix and checks with both agx and Agda 2.8.0 afterwards. All three
standard-library modules check after the fix.

The [full standard-library rerun](../bench/history/2026_12_12_size_context_defaults/README.md)
reaches 1,074 of 1,187 modules. The rest return ordinary diagnostics.
The size differential agreed with upstream in all 200 cases from seed
`492108`.
