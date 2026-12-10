# 0217 Retain structural index refinements for termination checks

Splitting on an indexed constructor can refine a prior argument without
splitting on that argument directly. In `diagonal (xs ∷ xss)`, the vector
constructor fixes the hidden length to a successor. The subsequent call
on `map tail xss` has the predecessor as its hidden length, even though
its explicit argument is a function application.

Keep the data shapes already established by index unification on prior
variables. A recorded shape contains fully applied data constructors,
natural literals, or plain variables. Record constructors and calls
contribute no shape to a refinement. A split without these facts
allocates no refinement array. The evaluator traverses the ordinary
branches and the termination checker uses the additional shapes.

A size-change matrix may compare arguments at different types. Use
structural equality, with no record eta expansion or equality based on
opaque placeholders, when deciding if two shapes have the same size.
Since an opaque function application supplies no shape, a recursive call
still needs another argument to show descent. The executable cases
reject indexed calls that preserve or increase the hidden index.

[Corpus and timing results](../bench/history/2026_12_11_indexed_termination/README.md)
