# Open an outer hole in a joined section token

`Categories.Category.Construction.Path` composes paths with
`flip (_ ∼⁺⟨_⟩_)`. The token `∼⁺⟨_⟩_` is the two parts of `_∼⁺⟨_⟩_`
with the hole between them and the trailing hole left open. The written
`_` before it is an ordinary wildcard operand, not a section hole.
[Agda 2.8 operator sections](https://agda.readthedocs.io/en/v2.8.0/language/mixfix-operators.html)

A joined token from [the previous record](0375_sections_with_several_inner_holes.md)
now keeps the pieces between its underscores, including an empty piece at
either end. An empty first piece requires an operator whose first part is
the token's first part and which starts with a hole; an empty last piece
requires the token's parts to end the operator before a trailing hole.
The resolver places a mark between every pair of pieces and a part for
each non-empty piece, so the marks also fill the outer holes. The section
that results binds its open holes from left to right as before. A single
part with only an outer hole open remains an opening section with its
own precedence handling. A token whose parts do not complete the operator
still fails to parse.

The colocated equations in `operators.agda` compute through inferred
sections with the trailing and the leading hole open and through a
checked section with the trailing hole open. Pinned Agda 2.8.0 and agx
both check them. At the pinned revisions, `Path` now checks with 55
definitions.
