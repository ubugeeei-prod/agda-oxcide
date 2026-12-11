# Leave several inner holes of an operator open

agda-categories writes `C [_≈_]` and `C [_,_]` for the relation and the
hom-set of a category given as the first operand of `_[_≈_]` and
`_[_,_]`. Agda reads a token whose underscores separate consecutive name
parts of an operator as those parts with every hole between them left
open, and the result is a function of the open holes from left to right.
[Agda 2.8 operator sections](https://agda.readthedocs.io/en/v2.8.0/language/mixfix-operators.html)

The mixfix resolver already read `,_]` of `[_,_]` as two parts around a
marked hole. A `Joined` token now carries two or more parts. Every hole
between them is filled with the token's mark, the sequence is resolved
as if written out, and an operator that holds several marked operands
becomes a `Section_holes` tree with the indices of its open holes. One
marked operand keeps the existing `Section (Within _)` reading. Parts must
be non-empty and follow each other in that order in some operator in
scope; a token that is itself a name in scope remains that name.

Elaboration binds the first open hole and continues with the section that
remains, so `C [_≈_]` becomes `λ x y → C [ x ≈ y ]`. Checking against a
function type uses its explicit domains; inference gives each hole a fresh
type. Patterns still resolve without sections and reject this form.

The colocated equations in `operators.agda` compute through inferred and
checked sections with two inner holes, a written operand that is an
application, and `if_then_else c`, where the written operand fills the
trailing hole. Pinned Agda 2.8.0 and agx both check them. At the pinned
revision, `Categories.Functor.Properties` failed at 30:71 and blocked 316
agda-categories modules; it now checks with 541 definitions.
