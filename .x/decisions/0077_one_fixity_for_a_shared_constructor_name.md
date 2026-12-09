# 0077: One fixity for a constructor name that datatypes share

## Decision

When constructors of several datatypes share a name, the name has one fixity
for all of them, merged as upstream Agda merges it. A declaration without a
fixity contributes nothing. Declarations at one precedence level merge, and
when their associativities differ the name is not associative. Declarations
at different levels leave the name without a usable fixity: using it as an
operator part is an error, while applying it by its full name is not.

## Rationale

The fixity of a shared name was whatever the most recent declaration said. A
local datatype with a constructor `_∷_` and no fixity declaration therefore
made `1 ∷ 2 ∷ []` unparsable for lists as well, which upstream accepts; three
sessions rewriting specifications hit this and renamed their constructors.

In the other direction agx accepted what upstream rejects. With a local
`infixl 5 _∷_` beside the imported `infixr 5 _∷_`, `[] ∷ 1 ∷ 2` parsed by the
local fixity; upstream finds no parse, because one level with two
associativities is not associative. With a local `infixr 4 _∷_`, `1 ∷ []`
parsed; upstream reports an ambiguous parse even for that single use.

Upstream keeps notations at different levels apart and reports the ambiguity
when more than one parse succeeds. agx does not enumerate parses, so it
refuses such a name as an operator part outright. That is at least as strict
as upstream on every case tried, and it cannot pick a reading silently.

## Evidence

Ten sources checked by upstream Agda 2.8.0 and by agx agree: undeclared beside
declared in expressions and in patterns, equal fixities, one level with two
associativities in both directions and for a single use, and two levels for a
chain and for a single use. Named cases in `operators_test` state them, and
`scope_test` covers the merge directly. The model proves that the merge has
the undeclared fixity as identity and the conflict as zero and is idempotent
and commutative.

## Open questions

- Whether upstream accepts some use of a name declared at two levels that agx
  now refuses was not found; if it does, agx rejects more than it must.
- A declared `infix 20` is indistinguishable here from no declaration.
- Associativity of the merge is not proved.
- An ambiguous constructor applied as a function before its type is known
  (`cong (_∷_ n) p`) is still an error; upstream postpones the choice.
