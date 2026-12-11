-- feature: reflection/unquoting-declarations
-- expect: reject
-- agda-error: Termination checking failed for the following functions
module ch49_reflection.ex32_generated_recursion_must_terminate where

-- A function that a metaprogram declares and defines is checked for
-- termination like a written one. This one calls itself on its argument.

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit

visibleArg : {A : Set} → A → Arg A
visibleArg = arg (arg-info visible (modality relevant quantity-ω))

makeLoop : Name → TC ⊤
makeLoop f =
  bindTC (quoteTC (Nat → Nat)) λ type →
  bindTC (declareDef (visibleArg f) type) λ _ →
  defineFun f
    (clause (("n" , visibleArg (def (quote Nat) [])) ∷ [])
            (visibleArg (var 0) ∷ [])
            (def f (visibleArg (var 0 []) ∷ []))
     ∷ [])

unquoteDecl loop = makeLoop loop
