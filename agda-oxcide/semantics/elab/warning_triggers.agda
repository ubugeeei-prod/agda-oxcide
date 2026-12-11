{-# OPTIONS --safe --without-K #-}

module warning_triggers where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)

------------------------------------------------------------------------
-- Refusing what agx does not decide

-- A warning is decided, or Agda raises it only around syntax that the
-- source may contain. The refusal is the first warning that is fatal,
-- undecided, and possible in the source.

module _ (Name : Set) (fatal decided possible : Name → Bool) where

  _∧_ : Bool → Bool → Bool
  true ∧ b = b
  false ∧ _ = false

  not : Bool → Bool
  not true = false
  not false = true

  refused : Name → Bool
  refused w = fatal w ∧ (not (decided w) ∧ possible w)

  pick : Bool → Name → Maybe Name → Maybe Name
  pick true w _ = just w
  pick false _ later = later

  refusal : List Name → Maybe Name
  refusal [] = nothing
  refusal (w ∷ ws) = pick (refused w) w (refusal ws)

  data All (P : Name → Set) : List Name → Set where
    [] : All P []
    _∷_ : ∀ {w ws} → P w → All P ws → All P (w ∷ ws)

  -- A module that is not refused cannot meet a fatal warning that agx does
  -- not decide: every such warning is impossible in its source.
  sound : ∀ ws → refusal ws ≡ nothing → All (λ w → refused w ≡ false) ws
  sound [] _ = []
  sound (w ∷ ws) p = step (refused w) refl p
    where
    step : ∀ b → refused w ≡ b → pick b w (refusal ws) ≡ nothing →
           All (λ v → refused v ≡ false) (w ∷ ws)
    step true _ ()
    step false q p = q ∷ sound ws p
