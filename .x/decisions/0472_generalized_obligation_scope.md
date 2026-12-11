# Settle only a generalizable variable's own obligations

`Data.Tree.AVL.Indexed.Relation.Unary.Any` declares `P : Pred (K& V) p`
with `V : Value v`, and its signatures write `Any P`. agx reported an
unsolved implicit argument at the type of `V`, which blocked 16 modules.

`Any` takes `{V : Value v}` before `P`. Its implicit `V` is made first,
then `P` is met and its type is elaborated, and `instance` settled every
pending obligation. That pass eta-expanded `Any`'s `V`, because `Value` is
a record with eta, into the constructor applied to a fresh metavariable
for `family`. Comparing with `P`'s type then solved the generalizable `V`
to that record, and the field metavariable stayed unsolved.

`instance` now settles only the obligations made while elaborating the
variable's type and returns the earlier ones to the list afterwards, so
`Any`'s `V` is unified with the variable before it can be expanded. The
generalization test pins the reduced form, which pinned Agda 2.8.0
accepts. `Data.Tree.AVL.Indexed.Relation.Unary.Any` now checks.
