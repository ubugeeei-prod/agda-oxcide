# 0226 Infer a left addend from a successor result

For verified natural-number addition, zero returns the second addend and
successor produces the successor of a smaller sum. When the second addend
is rigidly stuck, a successor result determines a successor left addend.
Peel successors until the result is the unchanged second addend or a sum
with the same second addend. Then compare the recovered value with the
missing left addend using ordinary unification.

Use this only for a metavariable left operand and a rigidly neutral right
operand. If the final values do not establish a common tail, keep the
constraint postponed. Both scans consume the existing unification budget.

Agda 2.8.0 and `agx check` accept the colocated examples and reject the
case with different right operands. The root check for `Data.Nat.Properties`
now handles the hidden addend in multiplication cancellation.

[Corpus and timing results](../bench/history/2026_12_11_successor_sum_inference/README.md)
