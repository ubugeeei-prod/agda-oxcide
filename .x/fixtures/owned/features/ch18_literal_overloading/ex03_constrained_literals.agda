-- feature: literal_overloading/natural_numbers
-- expect: accept
-- note: adapted from the Agda user manual (literal-overloading), MIT license
module ch18_literal_overloading.ex03_constrained_literals where

-- `Agda.Builtin.FromNat` adds a per-literal `Constraint`, so `Fin (suc n)`
-- accepts only literals up to `n`. For a literal the constraint reduces to
-- `⊤`, solved by unification.

open import Agda.Builtin.Nat
open import Agda.Builtin.Unit
open import Agda.Builtin.FromNat

data ⊥ : Set where

data Fin : Nat → Set where
  zero : ∀ {n} → Fin (suc n)
  suc  : ∀ {n} → Fin n → Fin (suc n)

_≤_ : (m n : Nat) → Set
zero  ≤ n     = ⊤
suc m ≤ zero  = ⊥
suc m ≤ suc n = m ≤ n

fromN≤ : ∀ m n → m ≤ n → Fin (suc n)
fromN≤ zero    _       _  = zero
fromN≤ (suc _) zero    ()
fromN≤ (suc m) (suc n) p  = suc (fromN≤ m n p)

instance
  NumNat : Number Nat
  NumNat .Number.Constraint _ = ⊤
  NumNat .Number.fromNat    m = m

  NumFin : ∀ {n} → Number (Fin (suc n))
  NumFin {n} .Number.Constraint m         = m ≤ n
  NumFin {n} .Number.fromNat    m {{m≤n}} = fromN≤ m n m≤n

test : Fin 5
test = 3

plain : Nat
plain = 3
