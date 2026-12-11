-- feature: positivity_checking/postulates
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- Without a polarity pragma, an argument of a postulated type former has
-- unknown polarity, so a recursive occurrence there is rejected.
module ch27_positivity_checking.ex11_postulated_former where

postulate
  F : Set → Set

data Bad : Set where
  bad : F Bad → Bad
