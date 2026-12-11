-- feature: mixfix_operators/precedence
-- expect: accept
module ch14_mixfix_operators.ex10_arrow_below_all_levels where

-- The parser handles `→` itself, below every declared level: even an
-- operator at level -100 binds tighter than the function arrow.

data _⊎_ (A B : Set) : Set where
  inj₁ : A → A ⊎ B
  inj₂ : B → A ⊎ B

infixr -100 _⊎_

elim : {A B C : Set} → (A → C) → (B → C) → A ⊎ B → C
elim f g (inj₁ a) = f a
elim f g (inj₂ b) = g b
