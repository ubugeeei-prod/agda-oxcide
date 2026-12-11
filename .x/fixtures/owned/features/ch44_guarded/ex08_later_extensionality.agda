{-# OPTIONS --cubical --guarded #-}
-- feature: guarded/cubical
-- expect: accept
module ch44_guarded.ex08_later_extensionality where

-- Combined with --cubical, later commutes with paths: two delayed values
-- are equal when they are equal later.

open import Agda.Builtin.Cubical.Path

primitive
  primLockUniv : Set₁

postulate
  Tick : primLockUniv

▹_ : Set → Set
▹ A = (@tick α : Tick) → A

laterExt : {A : Set} {f g : ▹ A} → ((@tick α : Tick) → f α ≡ g α) → f ≡ g
laterExt eq i α = eq α i
