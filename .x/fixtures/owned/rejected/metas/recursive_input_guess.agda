-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module recursive_input_guess where

-- Only a y makes the call return s (f y), but two clauses of f return
-- the same head s, so upstream does not invert f, and it does not build
-- an input from the arguments of the recursive call.

data N : Set where
  z : N
  s : N → N

data L : Set where
  nil : L
  a : L → L
  b : N → L

f : L → N
f nil = z
f (a l) = s (f l)
f (b n) = s z

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

g : (y : L) → f _ ≡ s (f y)
g y = refl
