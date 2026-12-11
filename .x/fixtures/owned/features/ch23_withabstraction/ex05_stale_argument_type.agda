-- feature: with_abstraction/generalisation
-- expect: reject
-- agda-error: [UnequalTerms]
-- note: After abstracting `f n`, the argument `p` has type `w ≡ zero`, not
-- note: `f n ≡ zero`; a checker that kept the stale type would accept this.
module ch23_withabstraction.ex05_stale_argument_type where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  f : Nat → Nat

use : (n : Nat) → f n ≡ zero → Nat
use n _ = n

stale : (n : Nat) → f n ≡ zero → Nat
stale n p with f n
... | w = use n p
