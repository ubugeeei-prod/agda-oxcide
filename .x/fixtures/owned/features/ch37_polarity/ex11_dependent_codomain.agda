{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: accept
-- The codomain of a pi type is unrestricted: `(@++ A : Set) → (A → A)`
-- is a valid type.
module ch37_polarity.ex11_dependent_codomain where

identity : (@++ A : Set) → (A → A)
identity A x = x
