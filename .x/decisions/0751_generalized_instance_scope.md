# Keep instance fields available while generalizing

This narrows [decision 0736](0736_variable_modalities.md). A variable
declared with instance hiding becomes a candidate in the definition once
its binder is in scope. Its provisional metavariable cannot supply its own
signature's instance goal. A record's instance fields remain candidates
during generalization, including under module parameters.

At `bac19325`, agx accepted `Default.value d ≡ get` for a generalizable
`{{d}} : Default A`. Agda 2.8.0 reported `InstanceNoCandidate` for
`get`. Removing direct registration of the provisional variable makes
both tools reject that signature. Both reject the irrelevant variant and
accept using the instance after binding it and projecting an instance
field during generalization.

The native instances and generalization suites passed 63 and 21 cases
respectively, plus the generalization differential test. See the
[paired measurements](../bench/history/2026_12_12_generalized_instances/README.md).
For nested fields, both tools find the instance through an outer eta
record and report a missing instance with `no-eta-equality` on that
record. The native suite passed 65 cases with this additional pair.

## Implicit goals

Keep an ambiguous choice under a hidden binder unresolved, even when
the caller consumes a concrete natural number. Under
`--no-universe-polymorphism`, infer a fixed universe when a definition
determines it and reject a polymorphic identity whose universe is open.
Agda 2.8.0 agrees on these inputs. The extended native suites passed
64 instance cases, 53 metavariable cases and the level differential test.
