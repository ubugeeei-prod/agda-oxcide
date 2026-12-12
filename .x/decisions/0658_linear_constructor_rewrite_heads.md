# Evaluate linear constructor-headed rewrite rules

Agda 2.8.0 admits a constructor at the head of a rewrite rule. Admit the
case where the constructor belongs to a parameterless datatype, is fully
applied, and its arguments are distinct variables. The existing
left-hand-side reduction check and binding check still apply. Matching
these patterns does not wait on an argument, so they can use the
existing rewrite engine without adding a constructor form for blocked
values. Parameter reconstruction, record constructors, non-variable
constructor arguments, and the natural literal encoding require separate
work.

Consult the active constructor rules when forcing a constructor value.
This covers previously held values as well as newly constructed ones.
Keep the existing depth budget in effect while forcing a rewrite result,
so a chain of constructor rewrites cannot bypass the depth check. The
active signature records whether it has any constructor rules and skips
the lookup when there are none.

The executable case checks a nullary constructor, a unary constructor
whose argument is returned, and forcing a value stored before the rules
were registered. The same program checks against pinned Agda 2.8.0.
The colocated first-order model combines linear matching and typed
substitution to prove that the matched reduct preserves its sort.

[Agda 2.8.0 rewrite rule shapes](https://agda.readthedocs.io/en/v2.8.0/language/rewriting.html#general-shape-of-rewrite-rules)

The [rule-free benchmark](../bench/history/2026_12_12_constructor_rewrite_dispatch/README.md)
checks six standard library modules with identical output. The nine-pair
wall medians were 2,857.53 ms before and 2,858.25 ms with the new guard.

The regression tests force a self-rewriting constructor and expect a
resource error. They also exercise the distinct refusal for rewrite
rules headed by record constructors.
