-- feature: reflection/normalised_tc_terms
-- expect: accept
module ch49_reflection.ex27_normalised_tc_terms where

-- Full normalisation exposes reduced arguments to a reflected term's
-- consumer. A quotation under withNormalisation also exposes its result.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

pattern vArg t = arg (arg-info visible (modality relevant quantity-ω)) t

postulate neutral : Nat → Nat

addition : Term
addition = def (quote _+_) (vArg (lit (nat 2)) ∷ vArg (lit (nat 3)) ∷ [])

inspectNeutral : Term → Term → TC ⊤
inspectNeutral (def (quote neutral) (vArg (lit (nat n)) ∷ [])) hole =
  unify hole (lit (nat n))
inspectNeutral _ _ = typeError (strErr "expected a neutral applied to a numeral" ∷ [])

fromNormalise : Term → TC ⊤
fromNormalise hole =
  bindTC (normalise (def (quote neutral) (vArg addition ∷ []))) λ t →
  inspectNeutral t hole

normalised : unquote fromNormalise ≡ 5
normalised = refl

fromQuote : Term → TC ⊤
fromQuote hole =
  bindTC (unquoteTC {A = Nat} addition) λ n →
  bindTC (withNormalisation true (quoteTC (neutral (suc n)))) λ t →
  inspectNeutral t hole

quoted : unquote fromQuote ≡ 6
quoted = refl

NatAlias : Set
NatAlias = Nat

postulate value : NatAlias

expectNat : Term → Term → TC ⊤
expectNat (def (quote Nat) []) hole = unify hole (con (quote true) [])
expectNat _ _ = typeError (strErr "expected the normalised type Nat" ∷ [])

inferred : unquote (λ h → bindTC (withNormalisation true
             (inferType (def (quote value) []))) λ t → expectNat t h) ≡ true
inferred = refl

checked : unquote (λ h → bindTC (withNormalisation true
            (checkType (def (quote neutral) (vArg addition ∷ []))
                       (def (quote Nat) []))) λ t → inspectNeutral t h) ≡ 5
checked = refl

expectLambda : Term → Term → TC ⊤
expectLambda (lam visible _) hole = unify hole (con (quote true) [])
expectLambda _ _ = typeError (strErr "expected a lambda" ∷ [])

lambdaShape : unquote (λ h →
  bindTC (withNormalisation true (quoteTC (λ (n : Nat) → neutral n))) λ t →
  expectLambda t h) ≡ true
lambdaShape = refl

checkedRoundTrip : unquote (λ h → catchTC
  (bindTC (unquoteTC {A = Nat} (lit (string "not a natural"))) λ _ →
     unify h (lit (nat 0)))
  (unify h (lit (nat 1)))) ≡ 1
checkedRoundTrip = refl
