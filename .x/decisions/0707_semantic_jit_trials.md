# Specialize checked values and measure native selection separately

The Agda JIT consumes the checked HIR and keeps the AOT scalar admission
contract from [0685](0685_split_scalar_execution.md). A closed result goes
straight to the caller. Traversal still checks both case arms, the shared
visit budget and every intermediate natural. A known Boolean selects its
typed result during specialization. An unknown Boolean leaves at most one
selection. The same residual has an interpreter and a native implementation.

For a successor-indexed Nat vector, match the two constructor telescopes,
their result indices and the checked case tree. Nonemptiness justifies
following the cons arm. The supported return expressions can observe the head
and natural literals. A caller admits the immutable vector once, then can reuse
the specialized result across tails. Other shapes report the existing lowering
error. This experiment covers a fragment of the specialization described in
*Demand-driven checking and JIT language specification v0.1*, sections 13–14.

Check for active rewrite rules on the two builtin Boolean constructors before
using their ordinal as a stable scalar. A rule such as `false ≡ true` can
make `choose false` reduce to the natural in the true arm. The CLI regression
proves the reference reduction by `refl` and requires both runtime backends
to decline this layout before publishing output. The checker keeps its
reference reduction when a constructor can rewrite.

A preparation session belongs to one checked revision and retains at most
sixteen programs. The declaration and specialized head identify a slot hit.
An outstanding handle can outlive eviction or a source edit. Its environment
pin and executable allocation have the same owner. Encoding and W^X
publication live in the language-independent word selector. Failed native
materialization leaves the residual interpreter available.

Inside the checker, the optional evaluator recognizes a concrete Boolean and
an exhaustive case tree with two global leaves. Cache entries belong to the
evaluator state and require the same tree. After eight hits in native mode,
the kernel compares each native result with its selected leaf before looking
up the global in the current environment. The shortcut charges the same body
step and observes the normal depth limit. Open, blocked, opaque and
rewrite-sensitive heads keep the reference reduction. The logical argument is
the checked case step. Machine code supplies a candidate.

The full checker measurements support keeping reference evaluation as the
default. The cached leaf speeds up an isolated reduction and interpreting the
runtime residual wins for a single warm branch. Native preparation remains
explicit for repeated runtime calls. Further work needs a larger residual on
which native execution recovers its setup and call costs. The safe Agda models
prove the Boolean tabulation and nonempty projection equations. Conformance
tests cover the implemented lowering and encoders. End-to-end compiler
refinement remains open.
[Measurements](../bench/history/2026_12_12_semantic_jit/README.md)
