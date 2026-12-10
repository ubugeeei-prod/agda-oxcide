# Infer where declaration types from the enclosing clause

An application in a clause can determine parts of a where definition's
signature. Check local declarations with their constructor patterns and
bodies as usual, then keep their open metavariables available while checking
the enclosing clause. Its finalization range covers all metavariables the
local declarations and the clause create. Any unresolved local signature
or body hole still rejects the enclosing definition.

Enable deferral only while processing where declarations and restore the
enclosing setting before checking the clause. Apply this to both named and
unnamed where blocks. Named blocks expose captured parameters through their
exported module.

The colocated Agda examples cover local signature inference and the
named helper's use after the enclosing declaration. Native tests also
exercise a local inferred definition, an enclosing deferred signature,
independent local scopes, unused signatures of each where form and an
unresolved body hole.

With the preceding datatype scope change, the unmodified standard library
prefix through line 79 of `Relation/Nullary/Decidable.agda` checks all 72
definitions. The complete module now reaches the inline with-pattern at
line 81. A targeted replay preserved all 267 previously accepted entries.
The 125 standard library and 429 Agda Categories entries that failed at
line 63 advance to line 81.

Passing the current deferral flag as a dynamic optional argument boxed a
boolean for each definition. The shipped selector returns one of two
preallocated options, with a strict OxCaml allocation contract. See the
[paired benchmarks](../bench/history/2026_12_10_local_type_inference/README.md).
