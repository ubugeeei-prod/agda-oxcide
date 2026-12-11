-- feature: irrelevance/restrictions
-- expect: reject
-- agda-error: Invalid dotted expression
-- The return type of a function cannot be marked irrelevant.
module ch34_irrelevance.ex07_dotted_result where

open import Agda.Builtin.Nat

bad : Nat → .Nat
bad n = 1
