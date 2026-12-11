# Check warnings on accepted upstream modules

Successful checking establishes that the program was accepted. For warning
regressions, require both successful checking and the expected warning
categories in the selected source. The acceptance inventory takes an
optional list of categories from the pinned Agda `.warn` files. Both checks
require each listed category and allow additional diagnostics. Category and
source remain stable across Agda's repeated warning summary and agx's compact
output.

Ten modules add coverage for ineffective pragmas and modifiers, hidden
generalized variables, empty declaration blocks, and unknown warning flags.
`Issue759.agda` declares its `Common/Level.agda` dependency. `Issue760.agda`
requires both `OpenImportAbstract` and `OpenImportPrivate`. The latter starts
at line 27 in Agda 2.8.0 and line 23 in agx. Warning positions and repetition
counts are open compatibility checks.

The native suite and pinned Agda 2.8.0 both passed all 63 acceptance and 87
rejection cases. Verifier tests reject missing warnings, a code with a
matching prefix, and a warning reported only in an imported source. A direct
native run of `Issue3803.agda` passed with `EmptyField` and failed with
`EmptyGeneralize` or the truncated category `EmptyFiel`.
