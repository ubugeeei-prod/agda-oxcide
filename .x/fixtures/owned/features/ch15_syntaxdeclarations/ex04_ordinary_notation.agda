-- feature: syntax_declarations/simple_syntax
-- expect: accept
module ch15_syntaxdeclarations.ex04_ordinary_notation where

-- Syntax need not bind anything: it can give an ordinary prefix name a
-- mixfix notation whose holes may appear in any order.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

subtract : Nat → Nat → Nat
subtract m n = n - m

syntax subtract m n = from n take m

five : from 8 take 3 ≡ 5
five = refl
