-- feature: reflection/unreduced_tc_operands
-- expect: accept
module ch49_reflection.ex34_tc_operand_roundtrip where

-- The value returned by unquoteTC retains the checked term for a later
-- quotation, including when the continuation binds it under a lambda.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

pattern vArg t = arg (arg-info visible (modality relevant quantity-ω)) t
pattern addition x y = def (quote _+_) (vArg x ∷ vArg y ∷ [])
pattern fourAsSum = addition (lit (nat 1)) (lit (nat 3))

acceptSum : Term → Term → TC ⊤
acceptSum fourAsSum hole = unify hole (con (quote true) [])
acceptSum _ _ = typeError (strErr "expected the quoted addition" ∷ [])

roundTrip : Term → TC ⊤
roundTrip hole =
  bindTC (bindTC (unquoteTC {A = Nat} fourAsSum) quoteTC) λ t →
  acceptSum t hole

direct : unquote roundTrip ≡ true
direct = refl

acceptBoth : Term → Term → Term → TC ⊤
acceptBoth (con (quote suc) (vArg fourAsSum ∷ [])) (lit (nat 4)) hole =
  unify hole (con (quote true) [])
acceptBoth _ _ _ = typeError (strErr "expected distinct syntax for equal values" ∷ [])

quoteBoth : Term → TC ⊤
quoteBoth hole =
  bindTC (withNormalisation false
    (bindTC (unquoteTC {A = Nat} fourAsSum) returnTC)) λ x →
  bindTC (unquoteTC {A = Nat} (lit (nat 4))) λ y →
  bindTC (quoteTC (suc x)) λ t →
  bindTC (quoteTC y) λ u →
  acceptBoth t u hole

distinct : unquote quoteBoth ≡ true
distinct = refl

quoteRecovery : Term → TC ⊤
quoteRecovery hole =
  bindTC (catchTC (typeError (strErr "retry" ∷ [])) (returnTC (1 + 3))) λ x →
  bindTC (quoteTC x) λ t →
  bindTC (withNormalisation true (quoteTC x)) λ u →
  acceptBoth (con (quote suc) (vArg t ∷ [])) u hole

recovered : unquote quoteRecovery ≡ true
recovered = refl

acceptLambda : Term → Term → TC ⊤
acceptLambda (lam visible (abs _ (addition (var 0 []) (var 1 [])))) hole =
  unify hole (con (quote true) [])
acceptLambda _ _ = typeError (strErr "expected the outer variable below a lambda" ∷ [])

scoped : (n : Nat) → unquote (λ h →
  bindTC (unquoteTC {A = Nat} (var 0 [])) λ x →
  bindTC (quoteTC (λ (y : Nat) → y + x)) λ t →
  acceptLambda t h) ≡ true
scoped n = refl
