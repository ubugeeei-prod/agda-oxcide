{-# OPTIONS --cubical #-}
-- feature: cubical/comp
-- expect: reject
-- agda-error: comp must be fully applied
module ch45_cubical.ex42_comp_not_fully_applied where

-- `comp` is checked at its applications, where its sides and base are
-- known. It cannot be used without its base.

open import ch45_cubical.ex01_path_basics renaming (primComp to comp)

lid : (A : Set) → A → A
lid A = comp (λ _ → A) (λ _ → isOneEmpty)
