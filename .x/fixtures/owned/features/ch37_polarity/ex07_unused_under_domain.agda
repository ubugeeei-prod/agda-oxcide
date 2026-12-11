{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: accept
-- A `@++` variable may appear syntactically to the left of an arrow as the
-- argument of a function that does not use it.
-- note: adapted from the Agda user manual (polarity), MIT license
module ch37_polarity.ex07_unused_under_domain where

open import Agda.Builtin.Nat

const : @unused Set → Set
const _ = Nat

typechecks : @++ Set → Set
typechecks A = const A → Nat
