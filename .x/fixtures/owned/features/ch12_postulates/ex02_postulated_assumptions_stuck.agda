-- feature: postulates/general form
-- expect: accept
module ch12_postulates.ex02_postulated_assumptions_stuck where

-- A postulated function has no definition, so applications of it do not
-- compute, but they can still be used as terms.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

postulate
  mystery : Nat → Nat

same : mystery 0 ≡ mystery 0
same = refl
