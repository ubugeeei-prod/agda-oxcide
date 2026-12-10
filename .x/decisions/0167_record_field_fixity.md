# Retain record fixity in field signatures

A record field is a local variable while the constructor telescope is
being checked. Keep its notation and its declared fixity available in
that telescope, then reuse the same fixity when publishing the projection.
Record bodies collect their own fixity declarations so that a sibling's
declaration cannot change the field's precedence or associativity.

Use the field's telescope tail as its lexical identity. A lambda binder
with the same spelling uses default fixity. A matching opened projection
with a different fixity remains a conflict. Contexts without field
notations use the ordinary lookup path.

The native cases cover field signatures with multiple operators,
opposite fixities in sibling records, opened conflicts and lexical
shadowing. Safe Agda and agx check the colocated examples. Both tools
check the exact pinned `Categories/Category/Core.agda`, and agx checks
all 54 definitions. The focused replay preserves all 308 previously
accepted modules. Of 37 sampled affected category modules, three check
successfully, including `Categories/Category/Instance/Sets.agda` and
`Categories/Morphism/Cartesian.agda`, which failed in the immediate
baseline.

[Paired parser and checker measurements](../bench/history/2026_12_10_record_field_fixity/README.md)
