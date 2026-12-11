-- feature: irrelevance/restrictions
-- expect: reject
-- agda-error: Cannot pattern match against irrelevant argument of type
-- Matching an irrelevant record is rejected too: the second component's
-- type would mention the irrelevant first component.
module ch34_irrelevance.ex09_match_irrelevant_pair where

record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B fst

irrFst : {A : Set} {B : A → Set} → .(Σ A B) → A
irrFst (a , b) = a
