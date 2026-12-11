-- feature: implicit_arguments/tactic arguments
-- expect: reject
-- agda-error: no value for this argument
module ch05_implicit_arguments.ex20_reject_failing_tacticargument where

-- If the tactic fails, the error it raises is reported at the use site.

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

give-up : Term → TC ⊤
give-up _ = typeError (strErr "no value for this argument" ∷ [])

needs : {@(tactic give-up) n : Nat} → Nat
needs {n} = n

use : Nat
use = needs
