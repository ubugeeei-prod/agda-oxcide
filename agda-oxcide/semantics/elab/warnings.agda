{-# OPTIONS --safe --without-K #-}

module warnings where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

------------------------------------------------------------------------
-- The warning mode of a module

-- A mode enables a set of warnings, as a predicate on their names, and says
-- whether enabled warnings are errors.

module _ (Name : Set) (isError : Name → Bool) (_≟_ : Name → Name → Bool) where

  record Mode : Set where
    constructor mode
    field
      enabled : Name → Bool
      asErrors : Bool

  open Mode

  _∧_ : Bool → Bool → Bool
  true ∧ b = b
  false ∧ _ = false

  fatal : Mode → Name → Bool
  fatal m w = asErrors m ∧ enabled m w

  -- The -W updates: the error switch, the named sets, and one warning added
  -- or removed. Removing a warning that is an error is refused.
  data Update : Set where
    error noerror : Update
    set : (Name → Bool) → Update
    add remove : Name → Update

  if_then_else_ : {A : Set} → Bool → A → A → A
  if true then a else _ = a
  if false then _ else b = b

  apply : Update → Mode → Mode
  apply error m = mode (enabled m) true
  apply noerror m = mode (enabled m) false
  apply (set s) m = mode s (asErrors m)
  apply (add w) m = mode (λ v → if v ≟ w then true else enabled m v) (asErrors m)
  apply (remove w) m =
    if isError w then m
    else mode (λ v → if v ≟ w then false else enabled m v) (asErrors m)

  -- [noerror] makes no warning fatal, whatever was enabled.
  noerror-harmless : ∀ m w → fatal (apply noerror m) w ≡ false
  noerror-harmless m w = refl

  -- Removing an error warning leaves the mode unchanged: Agda reports the
  -- attempt as a WarningProblem instead.
  remove-error : ∀ m w → isError w ≡ true → apply (remove w) m ≡ m
  remove-error m w p rewrite p = refl

  -- Under error mode a warning stops the check exactly when it is enabled.
  fatal-enabled : ∀ m w → asErrors m ≡ true → fatal m w ≡ enabled m w
  fatal-enabled m w p rewrite p = refl
