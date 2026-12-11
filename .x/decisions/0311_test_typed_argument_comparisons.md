# Test typed argument comparison and singleton synthesis

Exercise the typed comparison paths that survived the mutation run at
`10c7a32`. Check the terms synthesized for records with relevant
function fields, erased fields, and instantiated parameters. Verify
that singleton search stops at an explicitly eta-enabled recursive
record and reports step or depth exhaustion.

Use a constructor with an index-dependent payload to test typed
comparison. Two rigid payloads agree at the unit index. The same
comparison fails at the natural-number index, and the constructor
result must match the supplied carrier. Also check nested binder
identity and relevance in function comparison.

Upstream Agda 2.8.0 and `agx` both checked source examples for record
eta, a parameterized box, an indexed packet, and an explicitly
eta-enabled recursive record.
[Agda record eta rules](https://agda.readthedocs.io/en/latest/language/record-types.html#eta-expansion)

Replay the 103 variants in `unify.ml` from `applied` through
`equate_types` with the previous and extended unit suites. The added
tests detect 40 previously surviving variants, with zero timeouts in
the replay. `./x check` passed 1,095 native tests and 109
specifications.

Both full runs used `./x mutate agda-oxcide/semantics/core`
with the default timeout and colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `10c7a32` | 1,392 | 919 | 15 | 458 |
| Typed comparison cases | 1,392 | 968 | 15 | 409 |

The survivor list shrank by 44 variants in `unify.ml` and five in
`eval.ml`.
