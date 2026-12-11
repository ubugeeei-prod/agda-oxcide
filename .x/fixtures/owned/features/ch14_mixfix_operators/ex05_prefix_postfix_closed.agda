-- feature: mixfix_operators/name_parts
-- expect: accept
module ch14_mixfix_operators.ex05_prefix_postfix_closed where

-- Underscores may sit only at the end (prefix), only at the start
-- (postfix), or only between name parts (closed).

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

¬_ : Bool → Bool
¬ true  = false
¬ false = true

_! : Nat → Nat
zero  ! = 1
suc n ! = suc n * (n !)

⟦_⟧ : Bool → Nat
⟦ true  ⟧ = 1
⟦ false ⟧ = 0

prefix : ¬ ¬ true ≡ true
prefix = refl

postfix : 3 ! ≡ 6
postfix = refl

closed : ⟦ ¬ false ⟧ ≡ 1
closed = refl
