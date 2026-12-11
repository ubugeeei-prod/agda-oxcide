-- feature: letandwhere/let-expressions
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex01_letbound_function where

-- A let-expression defines local abbreviations, including functions given
-- by a single clause with variable patterns.

open import Agda.Builtin.Nat

f : Nat
f = let h : Nat → Nat
        h m = suc (suc m)
    in  h zero + h (suc zero)
