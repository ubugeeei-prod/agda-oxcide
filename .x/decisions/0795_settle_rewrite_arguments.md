# Resolve postponed arguments before abstracting a rewrite

The earlier [quantity experiment](0794_index_domains_and_forcing.md)
treated an optional Agda check as the default. Repeating the experiment
in independent fresh exports of the pinned agda2hs sources changed the
evidence. Agda 2.8.0 with the manifest flags accepted all 103 modules,
including Haskell.Law.List and Haskell.Law.Applicative. Adding
`--double-check` accepted 65 and rejected 38. Reusing neither run's
interface files in the other matters. Record both sets of outcomes.

At `fa9a67e0`, the second rewrite in `map-<*>-recomp` left argument
equations pending. Abstracting the left endpoint before those arguments
were determined missed an occurrence, so the final reflexivity check
failed. Settling only pending instances made no difference. Share the
existing constraint retry loop with declaration checking. Invoke it
when postponed equations remain after initial settlement. Keep final
unsolved-goal checks at the declaration boundary.

All four agx evaluators checked the 38 definitions of Haskell.Law.List.
Pin that module, the 20 definitions in Haskell.Law.Applicative.List,
and their import-only facade. In separate copies of Haskell.Law.List,
removing the second rewrite caused both checkers to reject reflexivity
at 53:5. Replacing the final proof by an underscore instead made both
report an unsolved metavariable at 54:5. These checks used the library's
erasure and projection flags. The native checker still has no analogue
of every optional Agda recheck. Keep that difference visible.

See the [paired rewrite control](../bench/README.md#postponed-rewrite-arguments).
