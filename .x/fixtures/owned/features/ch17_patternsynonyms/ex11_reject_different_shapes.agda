-- feature: pattern_synonyms/overloading
-- expect: reject
-- agda-error: Cannot resolve overloaded pattern synonym _∷_, since candidates
-- note: adapted from the Agda user manual (pattern-synonyms), MIT license
module ch17_patternsynonyms.ex11_reject_different_shapes where

-- Flipping the arguments of one candidate changes its shape, so the
-- overloaded synonym cannot be resolved where it is used.

open import Agda.Builtin.Nat

data List (A : Set) : Set where
  lnil  : List A
  lcons : A → List A → List A

data Vec (A : Set) : Nat → Set where
  vnil  : Vec A zero
  vcons : ∀ {n} → A → Vec A n → Vec A (suc n)

pattern _∷_ x xs = lcons x xs
pattern _∷_ ys y = vcons y ys

lhead : ∀ {A} → A → List A → A
lhead d lnil     = d
lhead d (x ∷ xs) = x
