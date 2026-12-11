{-# OPTIONS --cohesion #-}
-- feature: flat/modality
-- expect: accept
module ch48_flat.ex04_flat_keyword where

-- `@flat` is an ASCII synonym for `@♭`.

open import ch48_flat.ex01_flat_modality

unit : {@flat A : Set} (@flat x : A) → ♭ A
unit x = con x
