{-# OPTIONS --cohesion #-}
-- feature: flat/modality
-- expect: accept
module ch48_flat.ex02_crisp_unit where

-- A crisp variable may fill a crisp argument, so a crisp element can be
-- packed into `♭ A`.

open import ch48_flat.ex01_flat_modality

unit : {@♭ A : Set} (@♭ x : A) → ♭ A
unit x = con x
