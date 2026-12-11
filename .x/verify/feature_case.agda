{-# OPTIONS --safe --without-K #-}

module feature_case where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

-- What pinned Agda does with a case, and what agx does with it.
data Expectation : Set where
  accept reject : Expectation

data Outcome : Set where
  accepted rejected unsupported exhausted : Outcome

-- The parity gate fails exactly when agx accepts what Agda rejects.
sound : Expectation → Outcome → Bool
sound reject accepted = false
sound accept outcome = true
sound reject rejected = true
sound reject unsupported = true
sound reject exhausted = true

unsound : sound reject accepted ≡ false
unsound = refl

accept-is-never-unsound : ∀ outcome → sound accept outcome ≡ true
accept-is-never-unsound outcome = refl

-- The matrix sorts each recorded case into exactly one agx column.
data Column : Set where
  passed correct unsupported-column exhausted-column wrong : Column

column : Expectation → Outcome → Column
column accept accepted = passed
column accept rejected = wrong
column reject accepted = wrong
column reject rejected = correct
column expectation unsupported = unsupported-column
column expectation exhausted = exhausted-column

-- An unsound outcome is always counted as wrong.
unsound-is-wrong : column reject accepted ≡ wrong
unsound-is-wrong = refl

-- An unsupported refusal is never counted as a correct rejection.
refusal-is-not-correct : column reject unsupported ≡ unsupported-column
refusal-is-not-correct = refl

-- The native tests cover the header grammar, chapter numbering, sibling
-- imports, diagnostic normalization, and record round trips. The model does
-- not prove the text parser, process exit statuses, or Agda's behavior.
