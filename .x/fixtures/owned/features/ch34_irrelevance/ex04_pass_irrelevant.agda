-- feature: irrelevance/irrelevant_functions
-- expect: accept
-- An irrelevant argument may be passed on to another irrelevant position,
-- and an irrelevant argument of an empty type can be refuted.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex04_pass_irrelevant where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

id : {A B : Set} → (.A → B) → .A → B
id g x = g x

zero-not-one : .(0 ≡ 1) → ⊥
zero-not-one ()
