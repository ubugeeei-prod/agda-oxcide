# 0076: Resolve operators by the three-form grammar, with sections

## Decision

`lib/mixfix` resolves operators by the grammar that Danielsson and Norell
describe for Agda. At a precedence level an expression is one of: a
non-associative operator between two tighter operands; tighter operands joined
by right-associative operators, behind any number of prefix operators; or a
tighter operand followed by left-associative operators with their operands and
by postfix operators. Prefix and postfix operators belong to those forms
whatever associativity they declare.

A token such as `_+` or `+_` is a name part with the hole on that side left
open. The resolver treats it as the prefix or postfix operator that remains
and returns a `Section` node; the first and the last hole of an operator with
several parts can be left open in the same way. The elaborator gives a section
with its last hole open the meaning of a partial application and one with its
first hole open the meaning of a lambda. Patterns are resolved without
sections.

## Rationale

Operator sections were the gap that three independent sessions rewriting
specifications ran into first (`cong (1 +_)`, `(n ∷_)`).

The first implementation derived a prefix or postfix notation and reused the
resolver as it was. Comparing with upstream Agda 2.8.0 showed that this would
have changed the meaning of programs silently: `_∘ f ∘ g` was read as
`(λ h → h ∘ f) ∘ g`, where Agda reads `λ h → h ∘ (f ∘ g)`. Both type-check for
suitable `f` and `g`. The cause was older than sections. The resolver climbed
precedence with a floor and remembered the last operator; it accepted `- a + b`
with both operators at one level, a prefix operator under a tighter operator,
and a postfix application as the left operand of a tighter operator. Agda
rejects all three. None of this was reachable from the specifications in the
repository, which is why no case had caught it.

A resolver that implements the published grammar directly has no rules of its
own to get wrong, and sections need no special case in it beyond being prefix
or postfix operators.

## Evidence

Thirty-three small sources were checked by upstream Agda 2.8.0 and by agx:
every combination of a prefix, a postfix, a left-, a right-, and a
non-associative operator at one level that the grammar distinguishes, the
same with a tighter operator on either side, and sections of each kind,
including operators with several parts and a pattern variable named `_+`.
The two agree on all of them, accepting sixteen and rejecting seventeen. For
`_∘ suc ∘ suc` a following equation pins down which reading was taken.

Three new named cases in `lib/mixfix` (prefix forms, postfix forms, sections)
and five in `operators_test` state these outcomes. The thirteen cases the
resolver had before pass unchanged, as do all specifications. The model adds
the classification of uses into forms, that operators which may meet at one
level belong to one form, and the form of each kind of section.

## Open questions

- Agreement with Agda is by cases. The model does not prove that the resolver
  accepts exactly the grammar.
- A section with both outer holes open in an operator of several parts
  (`_⟨ f ⟩_`) is not read as a section.
- Sections of an operator whose name is qualified (`M._+_`) were not tried.
- An overloaded constructor is still resolved by one fixity, and an ambiguous
  constructor used as a function before its type is known is still an error;
  both were reported by the same sessions and are not addressed here.
