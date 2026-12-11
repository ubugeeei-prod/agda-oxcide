-- feature: lambda_abstraction/modalities
-- expect: accept
module ch04_lambda_abstraction.ex10_irrelevant_binder where

-- A lambda binder may carry a modality. A dot marks it irrelevant.

open import Agda.Builtin.Nat

constant : .Nat → Nat
constant = λ .(n : Nat) → 7
