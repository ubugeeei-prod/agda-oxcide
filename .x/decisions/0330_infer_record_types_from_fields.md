# Infer record types from visible fields

A record expression can start with an unknown type. Agda selects a visible
record when its declared fields contain every written field name and no
other visible record matches. It fills the record type's remaining
parameters with typed metavariables and checks the assignments against the
resulting field telescope. [Pinned Agda record selection](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Records.hs#L219-L237)
· [Pinned Agda construction rule](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Rules/Term.hs#L1051-L1082)

Agx searches the current lexical scope, including qualified bindings.
An applied module's type wrapper remembers the original record so its
canonical fields remain available to this search. Different paths to the
same global binding count once. The selected binding supplies the captured
parameters from the context. Typed metavariables fill the remaining
relevant explicit and implicit parameters, then the ordinary field checker
checks the value and any expected type constrains it. An expression whose
expected record type is already known bypasses the search.

The search charges checker fuel for every scope entry, child module,
overload alternative, and field comparison. It stops when it finds a
second matching identity. In a release probe with 500 aliases of a single
module, a type-directed control used 323 steps and the inferred case used
2,362. At the lower budget the inferred case returned resource exhaustion
with exit status 3. It checked at the higher budget.

The checker rejects an unresolved choice of records immediately. Agda
can defer this choice until later constraints determine the expected
record type. Unsupplied instance and irrelevant record parameters remain
unsupported during inference. Duplicate assignments still receive the
existing agx error.

The pinned categories fixture `Categories.Morphism.IsoEquiv` at
`02be9337ad5bf0dedae84cefd58b11f25b18855a` advances from the untyped
inverse record at 41:14 to the constructor pattern in `≃-sym` at 72:21.
The unchanged first 70 lines check as a complete source in agx. Upstream
Agda 2.8.0 checks the full fixture. The native tests cover qualification,
aliases, dependent fields, captured parameters, applied imports, ambiguous
and absent candidates, and failed assignments. The safe Agda specifications
cover the unique-selection law and an end-to-end source witness. They do
not refine the native scope traversal and metavariable operations.

[Paired release controls](../bench/history/2026_12_11_record_inference/README.md)
