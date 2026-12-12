# Contract checked hidden applications in irrelevant operands

A local proof of `∀ {k} → k ≡ x → k ≡ y` can supply an implicit
irrelevant argument when the constructor containing the proof meets
another constructor during conversion. Checking the written proof
introduces a hidden lambda. The resulting application obscures the
variable from the [scoped evidence rule](0757_constructor_witnesses.md).

Keep ordinary argument checking. In an irrelevant operand, contract
the inserted implicit lambda only when its body applies an outer
variable to this very binder and its original type converts to the
expected one. Keep the lambda for a different or still unknown argument.
No change to the solver or to relevant functions is needed.

A trial that returned the local variable as soon as its type matched
accepted an invalid example. With `P = ∀ {k : ℕ} → ℕ → ℕ`, nothing
determines the hidden argument. Agda 2.8.0 with double checking and
the final implementation both reject this example, a type mismatch
and a missing witness. They accept the dependent example. The standard
library now checks the use of `uncurry mkℚ-cong` on line 99 and stops
with a different unresolved argument on line 258 of Data.Rational.Properties.
See the [paired measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#hidden-arguments-in-local-evidence).
