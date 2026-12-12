# Reflect fixity separately from name identity

Agda 2.8.0 computes primQNameFixity from the fixity on a quoted name.
An ordinary declaration may have no associated precedence. In contrast,
an explicit non-associative level 20 is related even though the parser
uses 20 as its fallback. Record the optional declaration on the global
when elaborating definitions, constructors and record projections.

An import can give the same name different fixity. Preserve this override
on the quoted name across module copies. Compare names by the definition
or copy stamp alone. Reopening the same name with another fixity keeps the
first quoted binding, as verified by the pinned checker. Resolve the six
constructors of Fixity, Associativity and Precedence from checked builtin
bindings and delay a neutral argument until its blocker is solved.

The equations in quotation.agda exercise these results with Agda 2.8.0
and agx. Unit tests distinguish a missing precedence from an explicit 20
and check a repeated opening. The [CLI control](../bench/history/2026_12_12_name_fixity/README.md)
records the cost on a standard library check.
