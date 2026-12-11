-- feature: postulates/general form
-- expect: reject
-- agda-error: mystery 0 != zero of type Nat
module ch12_postulates.ex03_reject_postulated_function_computing where

-- Nothing makes a postulated function reduce, so this equation does not
-- hold by `refl`.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

postulate
  mystery : Nat → Nat

computes : mystery 0 ≡ 0
computes = refl
