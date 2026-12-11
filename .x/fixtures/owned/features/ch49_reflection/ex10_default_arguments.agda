-- feature: reflection/tactic-arguments
-- expect: accept
-- note: adapted from the Agda user manual (reflection), MIT license
module ch49_reflection.ex10_default_arguments where

-- A `@(tactic t)` annotation runs `t` to fill a hidden argument that the
-- caller omits. The tactic may mention earlier arguments, and record
-- fields may carry tactics too.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

defaultTo : {A : Set} (x : A) → Term → TC ⊤
defaultTo x hole = bindTC (quoteTC x) (unify hole)

flag : {@(tactic defaultTo true) b : Bool} → Bool
flag {b} = b

flagDefault : flag ≡ true
flagDefault = refl

flagGiven : flag {false} ≡ false
flagGiven = refl

double : (x : Nat) {@(tactic defaultTo x) y : Nat} → Nat
double x {y} = x + y

doubleFour : double 4 ≡ 8
doubleFour = refl

record Pair : Set where
  constructor mkPair
  field
    first : Bool
    @(tactic defaultTo first) {second} : Bool

open Pair

copied : mkPair false ≡ mkPair false {false}
copied = refl

byCopattern : Pair
byCopattern .first = true

copiedByCopattern : second byCopattern ≡ true
copiedByCopattern = refl
