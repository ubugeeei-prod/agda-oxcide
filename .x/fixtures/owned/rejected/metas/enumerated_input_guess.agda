-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module enumerated_input_guess where

-- Only the input t makes F return V z, but both clauses of F return the
-- same head V, so upstream does not invert F. It does not try each
-- inhabitant of B either, so the hole stays unsolved.

data B : Set where
  t f : B

data N : Set where
  z : N
  s : N → N

data V : N → Set where
  v : ∀ n → V n

F : B → Set
F t = V z
F f = V (s z)

x : F _
x = v z
