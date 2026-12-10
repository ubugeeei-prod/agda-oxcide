# 0242 Defer applications of overloaded constructors

A later operand or codomain can identify the datatype of an overloaded
constructor even when it already has written arguments. If their types do
not select a candidate immediately, save the written operands and lexical
scope with the existing typed placeholder. On resolution, check the whole
application against the now known type before unifying it with the
placeholder. Applications involving a synthetic argument callback or
constructor instance insertion use the existing eager path.

Resolve work made while elaborating a signature before generalizing it
where the ordinary constraints can determine the datatype. The pending
queue preserves work discovered while checking a saved argument. Captured
operands are syntax and lexical values, which need no retained callback.

Agda 2.8.0 and agx accept the colocated map proof. Executable tests cover
applying the proof, rejecting a wrong argument type, and reporting a
constructor application whose result remains ambiguous.

[Corpus and timing results](../bench/history/2026_12_11_deferred_constructor_arguments/README.md)
