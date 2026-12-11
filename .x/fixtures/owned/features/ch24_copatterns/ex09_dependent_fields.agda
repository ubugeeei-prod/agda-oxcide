-- feature: copatterns/records
-- expect: accept
-- The type of a later field may depend on an earlier one; its copattern
-- clause sees the earlier field's definition.
module ch24_copatterns.ex09_dependent_fields where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Σ (A : Set) (B : A → Set) : Set where
  field
    fst : A
    snd : B fst

open Σ

two-is-two : Σ Nat (λ n → n ≡ 2)
fst two-is-two = 2
snd two-is-two = refl
