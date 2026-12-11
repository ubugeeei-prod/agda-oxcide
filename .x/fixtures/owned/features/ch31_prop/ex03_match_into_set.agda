{-# OPTIONS --prop #-}
-- feature: prop/usage
-- expect: reject
-- agda-error: Cannot split on datatype in Prop unless target is in Prop
-- note: Matching on a Prop constructor to produce a Set would distinguish
-- note: proofs that are definitionally equal, so `true ≡ false` would follow.
module ch31_prop.ex03_match_into_set where

open import Agda.Builtin.Bool

data Two : Prop where
  one two : Two

which : Two → Bool
which one = true
which two = false
