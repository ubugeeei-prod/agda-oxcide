# Register checked inductive declarations atomically

The dependent checker now validates unparameterized datatype declarations with
opaque type and constructor identities. Constructor telescopes may depend on
earlier fields. Every field must fit the declared universe; the result must be
the datatype itself. Direct recursive fields are supported. Other occurrences
of the datatype inside field types are conservatively rejected after semantic
normalization, including negative occurrences hidden by a type-level function.

Stage the datatype and checked constructors inside one signature transaction.
Publish only after every constructor succeeds. Errors, exhausted quotas, and
callback exceptions restore the earlier signature without restoring spent fuel.
Public checking APIs cannot observe the provisional signature or leak expected
type cursors that would outlive a failed declaration. Checked metadata queries
return immutable data or allocation-free unboxed views.

Bound constructor count, field count, work, depth, and global count separately.
Tests cover natural numbers, empty types, dependent constructor fields, opaque
identity, universe refusal, normalized negative occurrences, rollback after a
partly checked declaration, cursor isolation, and resource failures. Colocated
safe Agda laws specify dependent packing and induction beta equations. They do
not establish native implementation refinement.

This step adds the semantic declaration API. Parameterized/indexed families,
higher-order recursive fields, mutual datatypes, source patterns, and general
termination checking remain subsequent work. No unchecked declaration is
accepted as a compatibility shortcut. Reference:
[Agda datatype rules](https://agda.readthedocs.io/en/v2.8.0/language/data-types.html).
