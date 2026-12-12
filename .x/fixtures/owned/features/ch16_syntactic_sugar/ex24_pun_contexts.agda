{-# OPTIONS --hidden-argument-puns #-}
-- feature: syntactic_sugar/hidden_argument_puns
-- expect: accept
module ch16_syntactic_sugar.ex24_pun_contexts where

-- Puns select hidden and instance arguments by name in patterns. Plain
-- lambda binders, qualified constructors, and as-patterns keep their
-- positional meaning.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

select : {{first second : Nat}} → Nat
select {{second}} = second

instance-by-name : select {{1}} {{2}} ≡ 2
instance-by-name = refl

run : ({first second : Nat} → Nat) → Nat
run k = k {1} {2}

plain-lambda : run (λ {second} → second) ≡ 1
plain-lambda = refl

clausal-lambda : run (λ where {second} → second) ≡ 2
clausal-lambda = refl

as-positional : {first second : Nat} → Nat
as-positional whole@{second} = whole

binds-first : as-positional {1} {2} ≡ 1
binds-first = refl

record Pick : Set where
  constructor pick
  field {first second} : Nat

nested : Pick → Nat
nested = λ (pick {second}) → second

nested-by-name : nested (pick {1} {2}) ≡ 2
nested-by-name = refl

qualified : {first second : Nat} → Nat
qualified {Agda.Builtin.Nat.zero} {_} = 0
qualified {suc k} {_} = k

qualified-positional : qualified {4} {1} ≡ 3
qualified-positional = refl

module _ (zero : Nat) where
  shadowed : {zero : Nat} → Nat
  shadowed {zero} = zero

local-shadows-constructor : shadowed 1 {2} ≡ 2
local-shadows-constructor = refl
