-- feature: reflection/macros
-- expect: reject
-- agda-error: Agda.Builtin.String.String != Nat
module ch49_reflection.ex09_ill_typed_solution where

-- `unify` checks the reflected term against the hole's type. A string
-- does not fill a hole of type Nat.

open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

wrong : Nat
wrong = unquote (λ hole → unify hole (lit (string "three")))
