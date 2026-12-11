# Refresh qualified file aliases when opening an import

`Data.List.Kleene.AsList` first imports `Data.List.Kleene.Base as Kleene` with
`using ([])`. It then opens another import of that file with a separate
directive. Agda gives the original `Kleene` alias the complete exported view
after the opening. The directive applies to the names that enter unqualified
scope. The pinned checker uses the file's abstract module identity for both
imports, replacing its qualified scope with the exported scope before the
opening. [Pinned Agda import elaboration](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/Syntax/Translation/ConcreteToAbstract.hs#L2012-L2071)

Each source check remembers the paths of its filtered file imports beside the
selected scopes. A later `open import` of the same file restores its exports
at a path that still points to that exact selection. The ledger is separate
from the exported interface. Every recorded and revisited path component costs
checker fuel. An unrestricted directive simply shares its input view.

This increment covers direct source-level imports without application
arguments and with separately owned alias paths. Merging views across plain
imports, refreshing paths that have combined module bindings, and propagating
an opening from an enclosed scope across scope exit remain open.

Agda 2.8.0 and release agx accept the pinned
`Data.List.Kleene.AsList` input at standard library revision
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. Agx previously failed at
`54:20` and now checks three definitions. Independent Agda cases confirmed
that reopening makes exported names visible through an earlier alias, while
private names, removed renamings, filtered unqualified names, and aliases
local to a different scope remain unavailable. Colocated native tests
exercise those cases and use a refreshed constructor in a pattern synonym.
The safe Agda model specifies replacement for the same file and owned path.
It abstracts from persistent maps and runtime scope identity.

The [paired release checks](../bench/history/2026_12_11_qualified_file_aliases/README.md)
retain timings for two previously accepted controls with identical output.
