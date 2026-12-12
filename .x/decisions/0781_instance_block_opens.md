# Preserve declaration order when opening a module in an instance block

At `e9223510` an `open DefaultApplicative` inside an instance block stopped
checking `Haskell.Prim.Applicative` at line 45. Let the ordinary module
opener handle this syntax. It checks the arguments and directives and
introduces the selected names. An ordinary definition imported this way
must never become an instance just because the block contains an open.

The checker previously moved postulates ahead of every other declaration
in the block. This hid the names introduced by a preceding open and even
accepted clauses referring to a later postulate. Check postulates in
place, marking the ones declared inside an instance block so the final
registration pass skips them. Preserve the separate case of an instance
declared inside an ordinary postulate block.

Agda 2.8.0 and agx agreed on open projections, renaming, missing modules,
local instance lifetime, ordinary imported values, references on either
side of an open, and the rejection of forward references to an axiom.
The old checker also accepted a run-time projection using an erased
postulated instance. Applying the existing instance-block check rejects
this case at the declaration. Agda rejects the run-time use and accepts
an erased use. Supporting that latter case in agx still needs a quantity
check during global instance search.

Both checkers now accept the pinned Prim.Applicative module with its
library options, with agx reporting 80 definitions. Data.Ord next stops
at a helper before the last record field in Prim.Enum at line 60.
Law.Applicative reaches the rewrite in Law.List at line 54.
See the [successful controls](../bench/history/2026_12_12_instance_block_opens/README.md).
