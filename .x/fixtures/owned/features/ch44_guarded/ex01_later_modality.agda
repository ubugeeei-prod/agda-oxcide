{-# OPTIONS --guarded #-}
-- feature: guarded/later-modality
-- expect: accept
module ch44_guarded.ex01_later_modality where

-- A tick type lives in the lock universe. The later modality ▹ A is a
-- function type whose domain is annotated `@tick`. It is applicative.

primitive
  primLockUniv : Set₁

postulate
  Tick : primLockUniv

▹_ : {l : _} → Set l → Set l
▹ A = (@tick α : Tick) → A

next : {A : Set} → A → ▹ A
next x _ = x

_⊛_ : {A B : Set} → ▹ (A → B) → ▹ A → ▹ B
(f ⊛ x) α = f α (x α)

map▹ : {A B : Set} → (A → B) → ▹ A → ▹ B
map▹ f x α = f (x α)
