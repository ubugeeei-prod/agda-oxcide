{-# OPTIONS --cubical #-}
-- feature: cubical/indexed-inductive-types
-- expect: reject
-- agda-error: when checking that the expression refl has type hd ≡ true
module ch45_cubical.ex24_head_stuck_on_transport where

-- `head` does not compute on a transported vector, even when the two
-- transports cancel, so `refl` cannot prove the expected equation.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics
open import ch45_cubical.ex09_transport_and_j
open import ch45_cubical.ex23_unsupported_indexed_match

module _ (n : Nat) (p : n ≡ 1) where
  vec : Vec Bool n
  vec = transport (λ i → Vec Bool (p (~ i))) (true ∷ [])

  hd : Bool
  hd = head (transport (λ i → Vec Bool (p i)) vec)

  stuck : hd ≡ true
  stuck = refl
