# Render record projections in the selected notation

Agda 2.8.0 defaults to postfix display for generated projections. Its
`--postfix-projections` and `--no-postfix-projections` pragmas control that
display. Both surface forms still type-check under either option. The
elaborator records the preference per source file and supplies it when it
renders a term, including deferred conversion errors. A later pragma in
the same file overrides an earlier preference.

Postfix notation retains the order of chained projections. Application
precedence keeps `f (x .field)` distinct from `f x .field`. Prefix notation
groups a receiver that is itself an application. Mixfix fields retain the
core printer's prefix spelling. Preserving explicit projection origins
through evaluation and reifying user display forms remain open.

Pinned Agda reproduces both forms of the `Pack` mismatch in the CLI
snapshot. The colocated specifications show that prefix and postfix
projections select the same receiver and field. The executable cases
also check operator fields, grouped receivers, option order, and the
caller preference after an import.

The eight standard library roots previously stopped by the pragma in
`Data.List.Relation.Binary.Sublist.Setoid` next reach the universe equality
in `Data.List.Relation.Unary.Any.Properties` at 710:50.

[Agda 2.8 projection options](https://agda.readthedocs.io/en/v2.8.0/tools/command-line-options.html#copatterns-and-projections)
