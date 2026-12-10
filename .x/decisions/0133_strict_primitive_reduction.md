# Check strict primitive declarations

Embed the public signatures of `Agda.Builtin.Strict` from the pinned Agda
2.8.0 interface. The upstream source and MIT notice remain in the
[Agda fixture](../fixtures/git/agda). The embedded declaration uses agx's
supported universe options. The upstream source's `--level-universe`
option remains outside this increment.

Parse a primitive block separately from a postulate block. Admit only the
two strict operation names in contexts without parameters, and compare the
whole elaborated type with the kernel's expected dependent signature.
Check the lemma's equality family and its nullary identity constructor
before the kernel can return that constructor.

Evaluate both operations when the input's head is a constructor, literal,
lambda, function type, sort, level, datatype, or erased value. A neutral
input leaves a stuck application. A blocked input supplies the blocker so
the evaluator can retry when it changes. Charge saturated attempts to the
step and depth budgets.

The pinned standard library's `Function.Strict` checks. In a replay of the
47 category files whose recorded first error was the missing strict module,
each moves past that import and reaches the existing generalization error
in `Function.Consequences.Propositional`. All 47 still reject at that later
error. Upstream Agda and agx both check the colocated strict examples and
reject the negative neutral-reflexivity case.
