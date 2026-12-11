{-# OPTIONS --cohesion #-}
-- feature: flat/modality
-- expect: accept
-- note: adapted from the Agda user manual (flat), MIT license
module ch48_flat.ex01_flat_modality where

-- `@♭` marks crisp arguments. The type `♭ A` packs a crisp element of a
-- crisp type, and `counit` unpacks it.

open import Agda.Primitive

data ♭ {@♭ l : Level} (@♭ A : Set l) : Set l where
  con : (@♭ x : A) → ♭ A

counit : {@♭ l : Level} {@♭ A : Set l} → ♭ A → A
counit (con x) = x
