-- feature: syntactic_sugar/do_notation/desugaring
-- expect: accept
module ch16_syntactic_sugar.ex22_exhaustive_bind where

-- Constructor and pattern synonym binds use coverage even without where
-- clauses. A known index can make a constructor pattern exhaustive.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

_>>=_ : {A B : Set} → A → (A → B) → B
x >>= k = k x

data Flag : Set where
  flag : Flag

pattern marked = flag

data Pick : Bool → Set where
  take : Nat → Pick true
  skip : Pick false

extract : Flag → Pick true → Nat
extract f p = do
  marked ← f
  take n ← p
  n

computed : extract flag (take 7) ≡ 7
computed = refl

module Opened where
  data Item : Set where
    local other : Item

copy : Opened.Item → Opened.Item
copy input = do
  let open Opened
  local ← input
  local

preserved : copy Opened.other ≡ Opened.other
preserved = refl
