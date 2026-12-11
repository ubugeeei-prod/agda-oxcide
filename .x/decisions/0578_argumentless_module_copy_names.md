# Preserve the quoted identities of argumentless module copies

Agda 2.8.0 copies the names of definitions and constructors in a named
module application even when it supplies no arguments. Opening the
result exposes the same copied names. Renaming changes which spelling
resolves to them. In a datatype module, a constructor reached through
the datatype's module can have a separate copy from the constructor
reached through the enclosing module.

Store the identifiers for quotation in the scope entry and retain the
original semantic entity for elaboration. A copied name has a session
stamp for its identity, the global count at the time of the copy for
ordering, the spelling of the new definition in its module, and the
original global for decoding a reflected term. Nested scopes retain
their original module names when a directive renames the scope entry.
Constructor overloads keep each copied candidate's identity until a
constructor has been selected. Decoding a copied definition still
checks its erasure in the context of the hole.

The reflection corpus exercises the printed names and identity of
renamed, opened, chained, and nested copies. It checks ordinary
constructor matching, reflection decoding, rejection of a constructor
with two candidates for the same datatype, and rejection of the
run-time use of an erased alias through reflection. The three cases
match pinned Agda 2.8.0.

[Alias and standard-library measurements](../bench/history/2026_12_12_argumentless_alias_names/README.md)
