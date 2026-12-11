-- Pinned Agda 2.8.0 rejects this module with [SplitError.UnificationStuck].

module type_injective where

open import Agda.Builtin.Equality

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

injective : {A B : Set} → Maybe A ≡ Maybe B → A ≡ B
injective refl = refl
