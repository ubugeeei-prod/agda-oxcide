-- feature: lexical_structure/names
-- expect: accept
module ch01_lexical_structure.ex07_operator_needs_whitespace where

-- Most character sequences are names, so `1+2` is one identifier while
-- `1 + 2` applies the operator `_+_`. Both can coexist in one scope.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

1+2 : Nat
1+2 = 1 + 2

three : 1+2 ≡ 3
three = refl
