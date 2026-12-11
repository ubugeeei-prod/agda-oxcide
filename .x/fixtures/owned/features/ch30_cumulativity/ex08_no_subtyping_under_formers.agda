{-# OPTIONS --cumulativity #-}
-- feature: cumulativity/limitations
-- expect: reject
-- agda-error: [UnequalLevel]
-- Subtyping holds only between universes, not under type formers:
-- `List Set` is not a `List Set₁`.
module ch30_cumulativity.ex08_no_subtyping_under_formers where

open import Agda.Builtin.List

lift-list : List Set → List Set₁
lift-list xs = xs
