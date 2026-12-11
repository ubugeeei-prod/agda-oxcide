-- feature: with_abstraction/technical_details
-- expect: accept
module ch23_withabstraction.ex30_absurd_equation_after_split where

-- The helper takes the abstracted value before an argument whose type
-- mentions it, and coverage splits the leftmost: here the value, so the
-- equation is empty in the `nothing` case and the absurd clause is reached.

open import Agda.Builtin.Equality
open import Agda.Builtin.Maybe
open import Agda.Builtin.Nat

pick : (Nat → Maybe Nat) → Nat → Maybe Nat
pick f x with f x
... | just t = just t
... | nothing = nothing

lemma : ∀ (f : Nat → Maybe Nat) x {u} → f x ≡ just u → pick f x ≡ just u
lemma f x eq with f x
lemma f x refl | just _ = refl
lemma f x () | nothing
