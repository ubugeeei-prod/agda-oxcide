-- feature: module_system/reexporting_names
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex22_reexported_names where

-- `open M public` re-exports M's names from the opening module.

module Nat₁ where
  data Nat₁ : Set where
    zero : Nat₁
    suc  : Nat₁ → Nat₁

module Bool₁ where
  data Bool₁ : Set where
    true false : Bool₁

module Prelude where
  open Nat₁  public
  open Bool₁ public

  isZero : Nat₁ → Bool₁
  isZero zero    = true
  isZero (suc _) = false

open Prelude using (Nat₁; zero; isZero)

answer : Prelude.Bool₁
answer = isZero zero
