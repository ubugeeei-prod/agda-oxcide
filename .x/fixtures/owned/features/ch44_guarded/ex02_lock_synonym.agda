{-# OPTIONS --guarded #-}
-- feature: guarded/later-modality
-- expect: accept
module ch44_guarded.ex02_lock_synonym where

-- `@lock` is a synonym for `@tick`, and the dependent later ▸ applies a
-- later family to the tick it receives.

open import ch44_guarded.ex01_later_modality

▸_ : {l : _} → ▹ Set l → Set l
▸ A = (@lock α : Tick) → A α

delay : {A : ▹ Set} → ((@tick α : Tick) → A α) → ▸ A
delay f = f
