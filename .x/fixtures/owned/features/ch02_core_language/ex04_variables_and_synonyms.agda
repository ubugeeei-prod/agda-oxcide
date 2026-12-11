-- feature: core_language/declarations
-- expect: accept
module ch02_core_language.ex04_variables_and_synonyms where

-- `variable` declares generalisable names; `pattern` declares a pattern
-- synonym usable both as a pattern and as an expression.

open import Agda.Builtin.Nat

variable
  A : Set

identity : A → A
identity a = a

pattern two = suc (suc zero)

is-two : Nat → Nat
is-two two = 1
is-two _   = 0
