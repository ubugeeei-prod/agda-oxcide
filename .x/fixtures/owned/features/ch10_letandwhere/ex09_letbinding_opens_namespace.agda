-- feature: letandwhere/let open
-- expect: accept
module ch10_letandwhere.ex09_letbinding_opens_namespace where

-- A let-expression can open a module locally, here applied to a local
-- value.

open import Agda.Builtin.Nat

module M (k : Nat) where
  scaled : Nat → Nat
  scaled n = k * n

compute : Nat → Nat → Nat
compute x y = let z = x + y
                  open M z
              in  scaled 2
