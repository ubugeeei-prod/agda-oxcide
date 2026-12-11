-- feature: reflection/unquoting-declarations
-- expect: accept
-- note: adapted from the Agda user manual (reflection), MIT license
module ch49_reflection.ex11_define_declared where

-- `unquoteDef` runs a metaprogram that defines names already declared
-- with a type signature. `defineFun` supplies reflected clauses.

open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit

argOf : {A : Set} → Visibility → A → Arg A
argOf v = arg (arg-info v (modality relevant quantity-ω))

-- Defines `f {A} x = x`.
defineIdentity : Name → TC ⊤
defineIdentity f =
  defineFun f
    (clause (("A" , argOf visible (agda-sort (lit 0)))
            ∷ ("x" , argOf visible (var 0 []))
            ∷ [])
            (argOf hidden (var 1) ∷ argOf visible (var 0) ∷ [])
            (var 0 [])
     ∷ [])

identity : {A : Set} (x : A) → A
unquoteDef identity = defineIdentity identity

check : identity 5 ≡ 5
check = refl
