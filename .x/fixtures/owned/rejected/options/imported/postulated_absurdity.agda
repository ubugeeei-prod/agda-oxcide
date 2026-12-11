-- An ordinary module, not --safe, with a postulate that proves anything.
module imported.postulated_absurdity where

postulate
  absurd : (A : Set) → A
