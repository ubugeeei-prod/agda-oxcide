module sibling_builtins where

-- A module that a session checks sees the builtins of the modules checked
-- before it, even those it does not import. Pinned Agda 2.8.0 accepts this,
-- and checks the literal of sibling_builtins.numeral as an N.
open import Agda.Builtin.Equality
open import sibling_builtins.own_nat
import sibling_builtins.numeral as Numeral

three : Numeral.three ≡ suc (suc (suc zero))
three = refl
