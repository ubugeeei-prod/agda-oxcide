{-# OPTIONS --safe --without-K #-}

module mutate_run where

open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Each test of a mutant passes, fails, or runs out of time. The tests stop at
-- the first one that does not pass.

data Result : Set where
  passed failed timed-out : Result

data Outcome : Set where
  killed timed-out survived : Outcome

classify : List Result → Outcome
classify [] = survived
classify (passed ∷ rest) = classify rest
classify (failed ∷ rest) = killed
classify (timed-out ∷ rest) = timed-out

data Passed : List Result → Set where
  none : Passed []
  more : ∀ {rest} → Passed rest → Passed (passed ∷ rest)

-- A mutant is reported as surviving only when every test passed.
survived-only-if-passed : ∀ results → classify results ≡ survived → Passed results
survived-only-if-passed [] refl = none
survived-only-if-passed (passed ∷ rest) same = more (survived-only-if-passed rest same)
survived-only-if-passed (failed ∷ rest) ()
survived-only-if-passed (timed-out ∷ rest) ()
