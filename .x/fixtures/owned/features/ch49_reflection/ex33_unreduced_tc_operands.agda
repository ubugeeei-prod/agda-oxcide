-- feature: reflection/unreduced_tc_operands
-- expect: accept
module ch49_reflection.ex33_unreduced_tc_operands where

-- With the default setting, quoteTC exposes an application as written.
-- Normalisation is still available for the same computation when requested.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

pattern vArg t = arg (arg-info visible (modality relevant quantity-ω)) t

inspectPlus : Term → Term → TC ⊤
inspectPlus (def (quote _+_) (vArg (con (quote suc) (vArg (con (quote zero) []) ∷ []))
                          ∷ vArg (lit (nat n)) ∷ [])) hole =
  unify hole (lit (nat n))
inspectPlus _ _ = typeError (strErr "expected the unreduced addition" ∷ [])

quoteAddition : Term → TC ⊤
quoteAddition hole = bindTC (quoteTC (suc zero + 3)) λ t → inspectPlus t hole

unreduced : unquote quoteAddition ≡ 3
unreduced = refl

inspectNat : Term → Term → TC ⊤
inspectNat (lit (nat n)) hole = unify hole (lit (nat n))
inspectNat _ _ = typeError (strErr "expected a natural literal" ∷ [])

normalised : unquote (λ h → bindTC
  (withNormalisation true (quoteTC (suc zero + 3))) λ t → inspectNat t h) ≡ 4
normalised = refl

inspectLocal : Term → Term → TC ⊤
inspectLocal (def (quote _+_) (vArg (var 0 []) ∷ vArg (lit (nat n)) ∷ [])) hole =
  unify hole (lit (nat n))
inspectLocal _ _ = typeError (strErr "expected the local variable in the addition" ∷ [])

underBinder : (n : Nat) →
  unquote (λ h → bindTC (quoteTC (n + 2)) λ t → inspectLocal t h) ≡ 2
underBinder n = refl

inspectBoth : Term → Term → Term → TC ⊤
inspectBoth (def (quote _+_) _) (lit (nat 4)) hole = unify hole (lit (nat 1))
inspectBoth _ _ _ = typeError (strErr "expected two distinct quotations of four" ∷ [])

quoteBoth : TC Term → TC Term → Term → TC ⊤
quoteBoth first second hole =
  bindTC first λ t →
  bindTC second λ u →
  inspectBoth t u hole

separateOperands : unquote (quoteBoth (quoteTC (suc zero + 3)) (quoteTC 4)) ≡ 1
separateOperands = refl

defineFromSyntax : Name → Term → TC ⊤
defineFromSyntax f (def (quote _+_) _) =
  bindTC (declareDef (vArg f) (quoteTerm Nat)) λ _ →
  defineFun f (clause [] [] (lit (nat 5)) ∷ [])
defineFromSyntax _ _ = typeError (strErr "expected the syntax of the definition" ∷ [])

unquoteDecl generated =
  bindTC (quoteTC (2 + 3)) λ t → defineFromSyntax generated t

generatedValue : generated ≡ 5
generatedValue = refl
