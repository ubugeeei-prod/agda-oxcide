# Preserve fixity on operator renames

Agda lets an import or opening assign an operator's associativity and
precedence when it renames that operator. Read the optional fixity with
the same finite-level parser used for fixity declarations. Keep the
keyword token and parsed level in the rename so the concrete dump can
expose the annotation alongside the unchanged source bytes.
[Agda 2.8.0 mixfix operators](https://agda.readthedocs.io/en/v2.8.0/language/mixfix-operators.html#precedence)

The selected name gets a scope entry with the requested fixity and the
same declaration. Each spelling has its own scope entry. A module
rename retains its annotation in the syntax tree and updates the module
scope. Agda 2.8.0 emits `FixityInRenamingModule` alongside a successful
check of that case. agx reports the successful check.

The colocated Agda examples check the original spelling's right
associativity, the renamed spelling's left associativity, and its
fractional precedence relative to addition. Executable tests also cover
negative fractional precedence, malformed levels, module renames, and
the concrete dump. The affected fixtures and accepted controls are
recorded with the [replay](../bench/history/2026_12_11_renamed_operator_fixity/README.md).
