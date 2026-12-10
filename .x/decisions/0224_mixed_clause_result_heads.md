# 0224 Infer arguments across different clause result forms

In an equation between a blocked application and a rigid application of the
same function, inspect each possible clause result before comparing the
arguments. A result can be a known literal or saturated non-eta constructor,
or it can return an original argument whose value has a distinct head.
Addition has both forms. The zero case returns the second addend and the
successor case applies the successor constructor.

Keep equations postponed when a clause can return the same stuck head.
Leave aliases, fields obtained by matching, eta constructors, and trailing
eliminations to the existing unifier. Numeric fast paths return literals
or Boolean constructors, so checking their source clauses suffices when
numeric reduction cannot run.

The colocated Agda example uses the inferred addend as a result and computes
it at concrete inputs. Agda 2.8.0 and `agx check` accept that example. Existing
cases still check equations with a same-head reduction and eta record results.

[Corpus and timing results](../bench/history/2026_12_11_mixed_result_heads/README.md)
