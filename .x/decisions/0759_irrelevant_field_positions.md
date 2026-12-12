# Keep forced and ordinary fields aligned across irrelevant evidence

The [index mutation run at 931f3514](../bench/history/2026_12_12_branch_coverage_931f3514/index_mutations.txt)
showed that counting backward or advancing two places after an erased
field escaped the tests. A constructor whose fields are all ordinary
cannot expose the offset in the array of forced fields.

Use `mk : (n x : ℕ) → .ℕ → R n`. Constructor arguments reach the solver
in reverse order. After the erased argument, the solver must distinguish
the ordinary payload `x` from the index `n`. Agda 2.8.0 with
`--double-check --safe --without-K` and agx both accept recovering
equality of distinct payloads. Both reject eliminating a reflexive
payload equation under the same options.

With the implementation fixed at `931f3514`, the 42-case index suite
detects 174 of the same 255 mutations, up from 172. Only the two changes
to the field counter at line 20 left the survivor list. There were 81
survivors, no timeouts and no exclusions. This test covers field order
and leaves the separate question of redundant checks on well-typed
constructor applications open.
