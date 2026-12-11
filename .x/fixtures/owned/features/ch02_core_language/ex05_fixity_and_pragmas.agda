-- feature: core_language/declarations
-- expect: accept
module ch02_core_language.ex05_fixity_and_pragmas where

-- Fixity declarations set the precedence of an operator; pragmas such as
-- BUILTIN attach extra meaning to a declaration.

data ℕ : Set where
  zero : ℕ
  suc  : ℕ → ℕ
{-# BUILTIN NATURAL ℕ #-}

infixl 6 _⊕_

_⊕_ : ℕ → ℕ → ℕ
zero  ⊕ n = n
suc m ⊕ n = suc (m ⊕ n)

seven : ℕ
seven = 1 ⊕ 2 ⊕ 4
