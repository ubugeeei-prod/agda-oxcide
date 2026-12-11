-- feature: syntactic_sugar/idiom_brackets
-- expect: reject
-- agda-error: empty needs to be in scope to use idiom brackets
module ch16_syntactic_sugar.ex16_reject_empty_idiom_without_empty where

-- `(|)` expands to `empty`, so it fails when no `empty` is in scope.

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

none : {A : Set} → Maybe A
none = (|)
