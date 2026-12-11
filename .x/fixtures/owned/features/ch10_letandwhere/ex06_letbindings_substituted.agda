-- feature: letandwhere/let-expressions
-- expect: accept
module ch10_letandwhere.ex06_letbindings_substituted where

-- A let-expression means the substitution of its bindings into the body,
-- so it is definitionally equal to the substituted term.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

substituted : (n : Nat) → (let d = n + n in d * d) ≡ (n + n) * (n + n)
substituted n = refl
