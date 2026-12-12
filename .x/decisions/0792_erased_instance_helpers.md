# Distinguish a where helper from its enclosing instance

At `b6c41d00` the checker refused the erased function `isTrueNotIsFalse`
in `Haskell.Extra.Dec` at line 59. This function lives inside a where
clause of an instance. It supplies a compile-time argument of `mapDec`
and is never an instance candidate itself.

Classify the signature where the declaration is processed. Use the
same nesting test as global instance registration. Local instance
blocks also identify their signatures directly, since they register
names at the end of the block. Pass that classification to the
signature checker, including for both orders of the postulate and
instance keywords. An ordinary helper keeps its erased status and
cannot appear in a run-time result.

Agda 2.8.0 and agx checked the pinned module with the library flags.
agx reported 16 definitions. Both accepted passing a helper to an
erased parameter and rejected using it in a run-time record field.
At the baseline, a run-time projection could silently use an erased
axiom introduced by `postulate instance`. Agda rejected that use.
agx now reports the same unsupported declaration as for
`instance postulate`. Erased instance declarations remain unsupported,
including local instances and compile-time uses accepted by Agda.

Of the eleven files from [decision 0784](0784_instance_pattern_arguments.md)
that reached the helper, Extra.Dec and Control.Exception now pass.
The other nine reach a missing `Eq e` instance at Law.Eq.Def line 19.
See the [successful control comparison](../bench/history/2026_12_12_erased_instance_helpers/README.md).
