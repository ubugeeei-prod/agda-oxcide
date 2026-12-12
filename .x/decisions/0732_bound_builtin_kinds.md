# Restrict the bound context check to literal type bindings

CI 48954508659 exposed two regressions in 0731. Agda permits a builtin
that declares a name in a parameterized module, as in Issue2824SizeU.
For FROMNAT on a local variable, BuiltinMustBeDef expects name resolution
to fail first. Apply the bound context check to CHAR, STRING and WORD64
only. Keep the existing checks for every other kind. Both upstream files
are pinned by the acceptance and rejection inventories.
