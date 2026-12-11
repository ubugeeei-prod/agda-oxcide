{-# OPTIONS --irrelevant-projections #-}
-- feature: with_abstraction/modalities
-- expect: accept
-- Abstracted terms may be hidden, instance or irrelevant, which lets us
-- abstract irrelevant record fields (projected here with the unsafe
-- --irrelevant-projections, as in the manual).
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex13_hidden_irrelevant where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

module _ (A B : Set) (recompute : .B → .{{A}} → B) where
  _$_ : .(A → B) → .A → B
  f $ x with .{f} | .(f x) | .{{x}}
  ... | y = recompute y

record EqualBools : Set₁ where
  field
    bool1 : Bool
    bool2 : Bool
    .same : bool1 ≡ bool2

open EqualBools

example : EqualBools → EqualBools
example x with bool1 x | bool2 x | .(same x)
... | true  | y′ | eq′ = record { bool1 = true;  bool2 = y′; same = eq′ }
... | false | y′ | eq′ = record { bool1 = false; bool2 = y′; same = eq′ }
