# 0202: Resolve constructor operands using dependent results

In `f ∘ cong suc`, the expected type of `cong suc` can determine which of
two constructors named `suc` to use. The result of `cong` mentions its function
argument, so a placeholder used to read that result must equal the operand
the checker eventually selects.

When a final explicit operand names several constructors and its domain has
an unresolved result, put a typed metavariable in the dependent codomain.
Compare the resulting type with the expected type. Then check the constructor
against the domain and equate the checked operand with the placeholder. The
existing step and metavariable budgets cover the additional work. No candidate
is picked by declaration order.

The executable cases exercise a nested `cong suc` and a conflicting result.
Agda 2.8.0 accepts and rejects the corresponding examples. The colocated
Agda lemma expresses equality of a dependent result after equal substitution.
Native timing and corpus outcomes are retained with the benchmark.
[Verification results](../bench/history/2026_12_11_constructor_result/README.md)
