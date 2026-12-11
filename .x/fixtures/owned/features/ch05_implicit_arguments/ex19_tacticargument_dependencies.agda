-- feature: implicit_arguments/tactic arguments
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex19_tacticargument_dependencies where

-- A tactic is an arbitrary term and may refer to earlier arguments.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

default : {A : Set} → A → Term → TC ⊤
default x hole = bindTC (quoteTC x) (unify hole)

echo : Nat → Term → TC ⊤
echo n hole = unify hole (lit (nat n))

example : {@(tactic default 10) depth : Nat}
          {@(tactic echo depth) result : Nat} →
          Nat
example {result = r} = r

check : example ≡ 10
check = refl
