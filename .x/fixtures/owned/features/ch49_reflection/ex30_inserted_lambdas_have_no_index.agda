-- feature: reflection/terms
-- expect: reject
-- agda-error: Nat != Bool of type Set
module ch49_reflection.ex30_inserted_lambdas_have_no_index where

-- Unquoting a visible lambda against a function type with a hidden domain
-- inserts a hidden lambda, as for a written lambda. The inserted variable
-- has no de Bruijn index in the reflected term: `var 1` below is `S`, not
-- the hidden `B`, so `f Nat true` is `Nat`.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection

f : Set → {B : Set} → B → Set
f = unquote (λ hole →
  unify hole (lam visible (abs "S" (lam visible (abs "b" (var 1 []))))))

isNat : f Nat {Bool} true ≡ Nat
isNat = refl

notBool : f Nat {Bool} true ≡ Bool
notBool = refl
