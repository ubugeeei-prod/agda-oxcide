{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: reject
-- agda-error: ~ i != i of type I
module ch45_cubical.ex31_transp_function_direction where

-- The argument of a transported function goes backwards along the
-- domain, along `λ i → p (~ i)`, not forwards along `p`.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

forwards : (p : Nat ≡ Nat) (f : Nat → Nat) (n : Nat) →
           transp (λ i → p i → Nat) i0 f n ≡ f (transp (λ i → p i) i0 n)
forwards p f n = refl
