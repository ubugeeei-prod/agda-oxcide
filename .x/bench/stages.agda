{-# OPTIONS --safe --without-K #-}

module stages where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The fixture is a chain: definition suc i is defined by calling definition
-- i. The edited fixture differs in one place: the last definition calls the
-- first instead of its predecessor.

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

rewire : Bool → ℕ → ℕ
rewire true i = 0
rewire false i = i

-- The definition that definition suc i calls.
callee : (edited : Bool) (last i : ℕ) → ℕ
callee edited last i = rewire (edited ∧ (suc i == last)) i

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

rewire-≤ : ∀ b i → rewire b i ≤ i
rewire-≤ true i = z≤n
rewire-≤ false i = ≤-refl i

-- Every call goes to an earlier definition, edited or not. The fixture is
-- therefore checked in one pass and has no recursion to analyse.
backwards : ∀ edited last i → callee edited last i ≤ i
backwards edited last i = rewire-≤ (edited ∧ (suc i == last)) i

-- The original fixture is exactly the chain.
original : ∀ last i → callee false last i ≡ i
original last i = refl

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- The edit redirects the last definition to the first …
edited-last : ∀ i → callee true (suc i) i ≡ 0
edited-last i rewrite ==-refl i = refl

-- … and leaves every other definition as it was, so an incremental check
-- after the edit has exactly one definition whose text changed.
edited-elsewhere : ∀ last i → (suc i == last) ≡ false →
  callee true last i ≡ callee false last i
edited-elsewhere last i other rewrite other = refl

-- That the checker reuses the unchanged definitions is measured, not proven:
-- the executable cases count the scans, parses, and checks it performs.
