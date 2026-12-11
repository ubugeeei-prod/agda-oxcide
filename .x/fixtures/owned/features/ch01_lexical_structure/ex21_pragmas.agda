-- feature: lexical_structure/pragmas
-- expect: accept
module ch01_lexical_structure.ex21_pragmas where

-- Pragmas are special comments `{-# … #-}`. Here `BUILTIN` binds the
-- natural number type, which then enables numeric literals.

data ℕ : Set where
  zero : ℕ
  suc  : ℕ → ℕ

{-# BUILTIN NATURAL ℕ #-}

two : ℕ
two = 2

{-# INLINE double #-}
double : ℕ → ℕ
double zero    = zero
double (suc n) = suc (suc (double n))
