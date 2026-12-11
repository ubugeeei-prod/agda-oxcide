-- feature: letandwhere/scope of the local declarations
-- expect: accept
module ch10_letandwhere.ex14_anonymous_namespace_whereblock where

-- `module _ where` makes the local definitions visible outside the parent
-- clause without qualification. Outside, `twice` takes the clause variable
-- `n` as an extra first argument.

open import Agda.Builtin.Nat

double : Nat → Nat
double n = twice n
  module _ where
  twice : Nat → Nat
  twice m = m + m

four : Nat
four = twice 0 2
