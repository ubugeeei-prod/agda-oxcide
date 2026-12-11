-- feature: with_abstraction/irrefutable
-- expect: accept
-- Irrefutable patterns may be deep, and may follow a `rewrite` that
-- reshapes an index first.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex18_irrefutable_deep where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit

data ⊥ : Set where

pred : Nat → Nat
pred zero    = zero
pred (suc n) = n

NotNull : Nat → Set
NotNull zero    = ⊥
NotNull (suc n) = ⊤

module _ {A : Set} where
  infixr 5 _∷_
  data Vec : Nat → Set where
    []  : Vec zero
    _∷_ : ∀ {n} → A → Vec n → Vec (suc n)

  second : ∀ {n} {pr : NotNull (pred n)} → Vec n → A
  second vs with (_ ∷ v ∷ _) ← vs = v

  suc-+ : ∀ m n → suc m + n ≡ m + suc n
  suc-+ zero    n                   = refl
  suc-+ (suc m) n rewrite suc-+ m n = refl

  infixr 1 _×_
  _×_ : (B C : Set) → Set
  B × C = Σ B (λ _ → C)

  splitAt : ∀ m {n} → Vec (m + n) → Vec m × Vec n
  splitAt zero    xs       = ([] , xs)
  splitAt (suc m) (x ∷ xs) with (ys , zs) ← splitAt m xs = (x ∷ ys , zs)

  focusAt : ∀ m {n} → Vec (suc (m + n)) → Vec m × A × Vec n
  focusAt m {n} vs rewrite suc-+ m n
                   with (before , focus ∷ after) ← splitAt m vs
                   = (before , focus , after)
