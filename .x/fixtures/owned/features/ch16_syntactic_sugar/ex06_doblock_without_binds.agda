-- feature: syntactic_sugar/do_notation
-- expect: accept
-- note: adapted from the Agda user manual (syntactic-sugar), MIT license
module ch16_syntactic_sugar.ex06_doblock_without_binds where

-- Without monadic statements, `do` is sugar for `let`, and needs no
-- `_>>=_` in scope.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

pure-do : Nat → Nat
pure-do n = do
  let p2 m = m * m
      p4 m = p2 (p2 m)
  p4 n

check-pure-do : pure-do 5 ≡ 625
check-pure-do = refl
