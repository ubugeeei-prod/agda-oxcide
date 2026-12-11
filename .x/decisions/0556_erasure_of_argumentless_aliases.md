# Preserve erasure through argumentless module aliases

Agda 2.8.0 treats a named module alias as a copy, including when it
has no arguments. An alias made inside an erased definition exposes
its copied definitions and constructors only in compile-time positions.
The source module's names remain available at run time, and a copied
constructor can still occur in a pattern.

agx represents an argumentless module alias as a view of the original
scope. Mark the copied name in that view while retaining the original
definition or constructor for type checking and pattern matching.
Keep the mark when opening, renaming, and applying an alias. Check it
when a name is used as a term or a postfix projection. A pattern
synonym still expands normally, as in Agda.

The regression compares six programs with pinned Agda 2.8.0,
covering compile-time use, the original member, a constructor pattern
and pattern synonym, and five rejected run-time uses. The owned
`erased_alias.agda` case also checks the rejection on the CLI.

The [follow-up on copy identities](0578_argumentless_module_copy_names.md)
adds the aliased names for quotation and checks their erasure when decoding
reflected terms.

[Module alias and standard-library measurements](../bench/history/2026_12_12_erased_argumentless_aliases/README.md)
