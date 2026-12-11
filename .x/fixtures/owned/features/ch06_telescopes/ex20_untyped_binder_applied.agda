-- feature: telescopes/omitted binding types
-- expect: accept
module ch06_telescopes.ex20_untyped_binder_applied where

-- A binder without a type can be applied before its type is known. Here
-- `k (suc n)` has a type that waits on `k`'s, so its application to `n`
-- is checked against a function type that `Ran k v` determines later.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data Code : Set where
  out : Nat → Code

record Ran (k : Nat → Nat → Code) (v : Nat) : Set where
  field
    runs : k v v ≡ out v

fresh : ∀ v k n → k (suc n) n ≡ out n → Ran k v → Ran k v
fresh v k n eq r = r
