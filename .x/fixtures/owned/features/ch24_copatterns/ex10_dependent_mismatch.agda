-- feature: copatterns/records
-- expect: reject
-- agda-error: [UnequalTerms]
-- The dependent field must agree with the earlier field's definition.
module ch24_copatterns.ex10_dependent_mismatch where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Σ (A : Set) (B : A → Set) : Set where
  field
    fst : A
    snd : B fst

open Σ

two-is-two : Σ Nat (λ n → n ≡ 2)
fst two-is-two = 3
snd two-is-two = refl
