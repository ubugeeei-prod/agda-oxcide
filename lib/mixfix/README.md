# Mixfix operators

Split operator names into holes and name parts, and resolve a flat sequence of
atoms into applications by precedence climbing. The library is generic in the
atom type and knows nothing about names in scope: the caller says which tokens
are name parts and which operators each may belong to.

Resolution follows the grammar that Danielsson and Norell describe for Agda's
operators. Application binds tighter than every operator and inner holes
accept any expression. At a precedence level an expression has one of three
forms, where an operand is an expression of a strictly higher level or an
application: a non-associative operator between two operands; operands joined
by right-associative operators, behind any number of prefix operators; or an
operand followed by left-associative operators with their operands and by
postfix operators. Prefix and postfix operators belong to those forms whatever
associativity they declare. So `- a + b` with both operators at one level does
not parse when `+` is left-associative, `a ! * b` does not parse when `!` is
looser than `*`, and a chain of non-associative operators never parses.

A section is written with a hole left open next to a name part, `_+ 1` or
`1 +_`. It is the prefix or postfix operator that remains: `_∘ f ∘ g` is the
function of the operand before `∘ (f ∘ g)`, and `_+ 1 + 2` does not parse.
The first and the last hole of an operator with several parts can be left
open in the same way, together or alone; both open give `Section_ends`. Inner
holes are left open by a `Joined` token that writes consecutive name parts as
one, such as `,_]` of `[_,_]`: one open inner hole gives a `Section` at
`Within` that hole, and several give `Section_holes`. A first part resolved in
a namespace arrives as a `Qualified_part`. The caller says which tokens are
openings and gives the section nodes and their `Section_operand` placeholders
their meaning.

Candidates that share a first part are tried longest first. While an operator
waits for its next name part, a token with that spelling ends the current hole
even when it could also continue the hole as an operator of its own; if that
choice fails, the other is tried. Backtracking is bounded by a step budget, and
exceeding it is `Resource_exhausted`, distinct from a parse error. Each pass
remembers the outcome of every expression parsed from a token at a floor
with an awaited part, so a repeated attempt costs one step instead of parsing
again.

The safe model proves how many holes a name has, which operands a level
admits, that operators which may meet at one level belong to one form, and
which form a section belongs to. It does not model backtracking or
floating-point levels, and it does not prove that the resolver accepts exactly
this grammar; the named cases compare it with Agda on each combination of
prefix, postfix, and infix operators at one level.
