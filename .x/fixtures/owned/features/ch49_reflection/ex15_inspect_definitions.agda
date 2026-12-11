-- feature: reflection/tc-monad
-- expect: accept
module ch49_reflection.ex15_inspect_definitions where

-- `getDefinition` and `getType` look up names. Here a metaprogram counts
-- the constructors of a datatype and normalises a reflected term.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

length : {A : Set} → List A → Nat
length []       = 0
length (_ ∷ xs) = suc (length xs)

countConstructors : Name → Term → TC ⊤
countConstructors d hole =
  bindTC (getDefinition d) λ where
    (data-type _ cs) → unify hole (lit (nat (length cs)))
    _                → typeError (strErr "not a datatype" ∷ [])

boolHasTwo : unquote (countConstructors (quote Bool)) ≡ 2
boolHasTwo = refl

normalised : Term → TC ⊤
normalised hole =
  bindTC (normalise (def (quote _+_) (arg (arg-info visible (modality relevant quantity-ω)) (lit (nat 2))
                                    ∷ arg (arg-info visible (modality relevant quantity-ω)) (lit (nat 3)) ∷ [])))
         λ t → bindTC (quoteTC t) (unify hole)

computed : unquote normalised ≡ lit (nat 5)
computed = refl
