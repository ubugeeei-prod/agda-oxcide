# Check instance declarations and select scoped candidates

Check the signatures and bodies in an instance block using the ordinary
declaration pipeline. Index a checked definition by its result datatype or
record. The index belongs to the checking session. Search confirms that each
entry is reachable in the current scope, including qualified imports, alias
names, and filters. The direct-name path uses an ordinary lookup. Qualified
fallback consumes both the step and depth budgets.

Allow a single visible global whose type takes ordinary implicit arguments, or
one convertible local variable bound as an instance. Instantiate a selected
global's hidden parameters and use the normal typed-metavariable obligations
to check them. Reject competition before assigning candidate parameters and
report blocked local candidates explicitly. A later increment can probe
competing candidates with isolated solver state and defer unresolved goals.

Apply the same search to an omitted instance before an explicit argument
and to one at the end of an application. Search for irrelevant arguments
before replacing the evidence with the erased value. Writing an underscore
in an instance body still creates a typed goal. Eta expansion settles the
fields of the standard library's `NonZero` and `NonTrivial` instances.
The colocated safe example checks both the erased case and indexed selection
in Agda and agx.

The pinned `Data.Nat.Base` now reaches `nonTrivial⇒≢1` at 169:17. Its
absurd instance pattern needs the checker to find an impossible record
field after refinement from the equality pattern. The initial search also
leaves parameterized declaration contexts, recursive obligations, overload
resolution, and special instance declarations for later work.
[Agda instance rules](../fixtures/git/agda/doc/user-manual/language/instance-arguments.lagda.rst)
