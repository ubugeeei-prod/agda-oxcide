# Just-in-time execution

`agx run FILE` checks the module and returns its closed builtin Bool or Nat
`main` directly. The shared scalar traversal checks both arms, enforces the
256-visit limit and rejects an out-of-range natural intermediate before
returning a value. Both backends decline Boolean lowering if an active
rewrite rule can change a builtin Boolean constructor. A closed result needs
no executable mapping.

`agx run --arg true FILE` supplies an explicit Boolean to a unary `main`.
The command specializes at that known input. A caller with an unknown Boolean
can request `Jit.specialize ~argument:None` for a residual constant or a
single Boolean selection. Nested Boolean cases compose as two-bit truth
tables. The indexed result may use a checked family such as:

```agda
F : Bool → Set
F false = Nat
F true  = Bool

main : (b : Bool) → F b
main false = 42
main true  = false
```

The checked result at each index supplies the representation used for that
branch. Admission checks the constructor layout, family, and both branch
bodies. The natural arms support the same bounded arithmetic as closed
entries. A second admitted shape is a projection from a successor-indexed vector:

```agda
main : {n : Nat} → Bool → Vec Nat (suc n) → Nat
main false _ = zero
main true (cons x _) = x
```

With `agx run --arg true --vector 7,8,9 FILE` the result is `7`. The input
boundary checks each element once. Specialization checks the family and
constructor indices and follows the reachable constructor in the checked
case tree. Only the head can reach the residual. A warmed session can
reuse a handle across lengths and tails with the same head.
[Projection model](nonempty.agda)

For repeated calls, `Jit.prepare session ~entry` materializes an unknown-input
selection once. The session pins one checked snapshot and has sixteen cache
slots. Each published handle keeps its origin and native code alive across
eviction and source edits. The native mapping contains only immediate data
and becomes executable after encoding finishes. If mappings are unavailable,
the same handle interprets the residual. [API](jit.mli) · [Word selection](../../lib/word_select/word_select.mli)

`agx check --eval-mode reference|cached|native|projection FILE` selects an independent
experiment inside type checking. The default is `reference`. The cached and native modes
recognize Boolean case trees returning a global type. After eight concrete
calls a native plan can propose the target id. The evaluator verifies the
proposal against the selected leaf and then evaluates the target in its
current environment. Open, blocked, opaque and rewrite-sensitive applications
follow the ordinary evaluator. Every accepted shortcut charges the reference
body step. [Core evaluation](../semantics/core/eval.ml)

Projection mode specializes an applied case tree that splits on a concrete
constructor and returns a local variable. It resolves variable aliases when
preparing the plan, then reads the selected value directly from the current
arguments or constructor fields. Builtin Nat literals can supply the predecessor.
Partial and extra applications, blocked heads, active constructor rewrites, and
computed aliases use the reference evaluator. The same body step and depth
check apply. This mode interprets the plan inside the kernel.

The AOT comparison still covers 10,080 closed Nat and 3,250 closed Bool
entries. Native and interpreted residuals also have independent conformance
tests. The [Agda model](jit.agda) proves specialization preserves the result
at each Boolean index in the model.
