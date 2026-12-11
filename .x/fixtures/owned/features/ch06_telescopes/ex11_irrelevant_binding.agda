-- feature: telescopes/hiding and modalities
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex11_irrelevant_binding where

-- Bindings may carry a modality; here the proof argument is irrelevant.

open import Agda.Builtin.Nat

postulate
  NonZero : Nat → Set
  div : (m n : Nat) .(nz : NonZero n) → Nat
