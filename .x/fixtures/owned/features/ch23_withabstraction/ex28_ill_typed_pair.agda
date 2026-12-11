-- feature: with_abstraction/ill_typed
-- expect: reject
-- agda-error: p .fst != w of type A
-- Abstracting the first component of a dependent pair leaves `snd p`
-- ill-typed in the generated helper's type.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex28_ill_typed_pair where

open import Agda.Builtin.Sigma

postulate
  A : Set
  B : A → Set
  H : (x : A) → B x → Set

bad : (p : Σ A B) → H (fst p) (snd p)
bad p with fst p
... | _ = ?
