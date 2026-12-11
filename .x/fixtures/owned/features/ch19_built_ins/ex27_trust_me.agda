-- feature: built_ins/equality/trust_me
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex27_trust_me where

-- `primTrustMe` lifts a boolean test to a proof: it reduces to `refl`
-- when both sides are definitionally equal. Used wrongly, it is unsound.

open import Agda.Builtin.Bool
open import Agda.Builtin.Maybe
open import Agda.Builtin.String
open import Agda.Builtin.Equality
open import Agda.Builtin.TrustMe

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else _ = x
if false then _ else y = y

eqString : (a b : String) → Maybe (a ≡ b)
eqString a b = if primStringEquality a b
               then just primTrustMe
               else nothing

same : eqString "foo" "foo" ≡ just refl
same = refl

different : eqString "foo" "bar" ≡ nothing
different = refl
