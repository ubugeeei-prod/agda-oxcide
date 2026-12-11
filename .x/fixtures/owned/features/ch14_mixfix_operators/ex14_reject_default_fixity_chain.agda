-- feature: mixfix_operators/ambiguity_and_scope
-- expect: reject
-- agda-error: Could not parse the application true ⇒ true ⇒ true
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex14_reject_default_fixity_chain where

-- Without a fixity declaration an operator is non-associative at level 20,
-- so a chain of it is ambiguous.

open import Agda.Builtin.Bool

_⇒_ : Bool → Bool → Bool
true  ⇒ b = b
false ⇒ _ = true

e-ambiguous : Bool
e-ambiguous = true ⇒ true ⇒ true
