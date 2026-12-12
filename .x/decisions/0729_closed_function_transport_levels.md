# Keep closed universe levels for function transport

Extend [0607](0607_transport.md) for arrows and dependent Pi types.
When both component sorts are Set at closed levels, retain those two
integers on the Pi binder. This provides evidence that the domain admits
transport even when its head is a local variable. Give the backward filler
the domain level and the forward transport the codomain level, following
Agda 2.8.0's `doPiKanOp`.

These integers need no substitution. Discard them on entry to a context
because closing that context can attach a different codomain. Conversion
still compares the types themselves. Open levels and other sorts retain
the structural rule from 0607. In particular, a bare rigid domain without
sort evidence still blocks reduction. Handling open levels would require
carrying their scope through quotation and substitution.

Chapter 45 example 38 checks a variable line in Set with result in Set₁.
For a named binder with the levels reversed, both Agda and agx accept
the full equation and reject omitting the outer transport. The new
elaboration test exercises that pair. The feature matrix changes only
for example 38.
