-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module nonvariant_argument where

-- No clause of f uses its second argument, so upstream polarity makes it
-- Nonvariant and conversion skips it: f n m = f n k holds for every m,
-- and the implicit m of H is not determined by k.

open import Agda.Builtin.Nat using (Nat; zero; suc)

f : Nat → Nat → Nat
f zero m = zero
f (suc n) m = zero

data P : Nat → Set where

H : ∀ n {m : Nat} → P (f n m) → Set
H n p = Nat

test : ∀ n k → P (f n k) → Set
test n k p = H n p
