# Preserve the erasure of module copies

Agda 2.8.0 copies the source definition's quantity in `copyDef`.
`addConstant` sets the copy's quantity to zero when the enclosing
definition is in hard compile-time mode. Both rules apply when
instantiating a parameterized module or making a record projection take
its record argument as an instance.

Record the new definition's erasure alongside the other metadata for
both copy paths. A copied member is erased when the original was erased
or when the copy was made in compile-time mode. A run-time reference
reports the complete name as written when it is qualified.

The upstream inventory adds 16 successes and 29 rejections for
quantity-0 binders, erased matching, use of erased definitions, and
option and import interactions. `Issue5410-1.agda` and
`Issue5410-2.agda` used to be accepted. Both now reject references to
the respective copies, one through a nested module. The local tests
also check that an erased copy can be used at compile time and that
copying an ordinary definition at run time leaves it usable there.

[Module application and standard-library measurements](../bench/history/2026_12_12_erased_module_copies/README.md)

[Decision 0556](0556_erasure_of_argumentless_aliases.md) covers uses
of names from a bare module alias made inside an erased definition.
[Decision 0561](0561_erasure_in_inferred_solutions.md) covers
metavariables solved with erased globals
(`Issue3855OccursErasedDefinition.agda` and `Issue4727.agda`).
The baseline also rejects the recursion through an erased wrapper in
`Issue4172-K.agda` and `Issue4172-without-K.agda`. Agda accepts both.
