# 0206: Use a constructor's result to infer datatype parameters

A constructor result such as `IsEquality (proof evidence)` omits the
parameters already bound around the constructor. The omitted arguments can
occur in the inferred type of `evidence`. Settling all metavariables before
looking at the target leaves those arguments unconstrained.

Read the result first and equate its datatype parameters with their lexical
values. Preserve the conversion fast path. Use the existing bounded
unification trial for arguments that are not yet convertible. The trial
cannot leave a postponed parameter equation behind. Then settle the
declaration and run the ordinary sort and positivity checks.

The regression checks a constructor with an untyped field and uses it to
recover the original evidence by pattern matching. The existing rejection of
a constructor that names a different datatype parameter still passes.
[Corpus and timing results](../bench/history/2026_12_11_constructor_parameters/README.md)
