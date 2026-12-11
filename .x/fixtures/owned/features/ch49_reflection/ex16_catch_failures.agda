-- feature: reflection/tc-monad
-- expect: accept
module ch49_reflection.ex16_catch_failures where

-- `catchTC` backtracks when its first computation fails and runs the
-- second one instead.

open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

fallback : Term → TC ⊤
fallback hole =
  catchTC (unify hole (lit (string "not a number")))
          (unify hole (lit (nat 7)))

seven : Nat
seven = unquote fallback

isSeven : seven ≡ 7
isSeven = refl
