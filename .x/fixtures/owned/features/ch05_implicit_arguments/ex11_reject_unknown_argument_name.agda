-- feature: implicit_arguments/named arguments
-- expect: reject
-- agda-error: Function does not accept argument {B = _}
module ch05_implicit_arguments.ex11_reject_unknown_argument_name where

-- A named argument must match the name of a hidden binder.

open import Agda.Builtin.Nat

id : {A : Set} → A → A
id x = x

one : Nat
one = id {B = Nat} 1
