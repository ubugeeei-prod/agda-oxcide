# Match on a no-eta record only with the pattern directive

agx matched on the constructor of any record. Pinned Agda 2.8.0 rejects a
clause that splits a record declared `no-eta-equality` unless the record
also declares `pattern` (SplitOnNonEtaRecord). It allows a split on a
record with eta, and on a recursive record whose eta is off by default.
The standard library declares `no-eta-equality; pattern` for the
unnormalised rationals, and agx rejected the `pattern` directive itself.

A record declared `no-eta-equality` without `pattern` is now recorded in
the session, and a clause that splits a value of that record is rejected.
`pattern` is accepted as a record directive. Absurd patterns on such a
record keep their existing diagnostic; Agda also rejects those, saying
the type should be empty.

Probes against pinned Agda agree on all four cases: an explicit no-eta
record is rejected, one with `pattern` and a recursive inductive record
are accepted, and an inductive record with explicit `no-eta-equality` is
rejected. The clause tests pin the first three. No pinned module that agx
accepted declares a no-eta record. `Data.Rational.Unnormalised.Base` moves
past its directive and stops at 160:19.
