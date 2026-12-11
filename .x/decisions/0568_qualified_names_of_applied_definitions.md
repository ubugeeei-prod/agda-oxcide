# Qualify definitions copied by named module applications

The elaborator already creates fresh globals for the definitions it
specializes in a module application. Those globals used the spelling
visible in scope and the enclosing module's qualifier. Consequently
`primShowQName (quote Alias.renamed)` could show `renamed` without
`Alias`, and a definition from a nested module lost that nesting.

Place the existing copies in the named application's namespace when
constructing their globals. Take the member spelling and the nested
qualifiers from the source definition. The import directive continues
to determine which spelling resolves to that global. The same rule
applies to named imports with arguments and record module instance
applications.

The reflection fixture checks the printed name of a renamed member,
a renamed nested module, a publicly opened named application and an
instance application. It also checks equality of one name reached
through two paths, inequality of two copies, and computation through
the copied definition. Pinned Agda 2.8.0 accepts the fixture and the
separate applied import probe.

An argumentless alias still shares existing globals, including their
quoted names. Its name identity remains the gap recorded in
[the argumentless alias decision](0556_erasure_of_argumentless_aliases.md).

[Named application and standard-library measurements](../bench/history/2026_12_12_applied_module_names/README.md)
