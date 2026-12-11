{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: reject
-- agda-error: [SplitOnUnusablePolarity]
-- Pattern matching is only supported on `@mixed` arguments.
module ch37_polarity.ex12_match_on_annotated where

open import Agda.Builtin.Bool

choose : @++ Bool → Set → Set
choose true  A = A
choose false A = A
