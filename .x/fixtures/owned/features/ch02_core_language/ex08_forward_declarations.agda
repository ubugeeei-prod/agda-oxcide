-- feature: core_language/signatures and definitions
-- expect: accept
module ch02_core_language.ex08_forward_declarations where

-- Declaring both signatures first lets the two definitions refer to each
-- other: this is how mutual recursion is written.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

even : Nat → Bool
odd  : Nat → Bool

even zero    = true
even (suc n) = odd n

odd zero    = false
odd (suc n) = even n
