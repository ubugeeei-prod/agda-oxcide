{-# OPTIONS --safe --without-K #-}

module lower_bool where

open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Nat using (_+_; _*_)

-- Each accepted value is represented by one of these two machine words.
data Word : Set where
  low high : Word

encode : Bool → Word
encode false = low
encode true = high

decode : Word → Bool
decode low = false
decode high = true

decode-encode : (value : Bool) → decode (encode value) ≡ value
decode-encode false = refl
decode-encode true = refl

data Leaf : Set where
  input : Leaf
  literal : Bool → Leaf
  call : Leaf → Leaf → Leaf → Leaf

on-bool : Bool → Bool → Bool → Bool
on-bool false no yes = no
on-bool true no yes = yes

on-word : Word → Word → Word → Word
on-word low no yes = no
on-word high no yes = yes

branch-preserves : (condition no yes : Bool) →
  on-word (encode condition) (encode no) (encode yes) ≡
  encode (on-bool condition no yes)
branch-preserves false no yes = refl
branch-preserves true no yes = refl

leaf : Leaf → Bool → Bool
leaf input value = value
leaf (literal result) value = result
leaf (call no yes argument) value =
  on-bool (leaf argument value) (leaf no false) (leaf yes true)

native-leaf : Leaf → Word → Word
native-leaf input value = value
native-leaf (literal result) value = encode result
native-leaf (call no yes argument) value =
  on-word (native-leaf argument value) (native-leaf no low) (native-leaf yes high)

leaf-preserves : (body : Leaf) (value : Bool) →
  native-leaf body (encode value) ≡ encode (leaf body value)
leaf-preserves input value = refl
leaf-preserves (literal result) value = refl
leaf-preserves (call no yes argument) value
  rewrite leaf-preserves argument value
        | leaf-preserves no false
        | leaf-preserves yes true =
    branch-preserves (leaf argument value) (leaf no false) (leaf yes true)

select : Leaf → Leaf → Bool → Bool
select no yes false = leaf no false
select no yes true = leaf yes true

native-select : Leaf → Leaf → Word → Word
native-select no yes low = native-leaf no low
native-select no yes high = native-leaf yes high

-- Only the selected branch reaches the merge. It passes one encoded Boolean.
split-preserves : (no yes : Leaf) (value : Bool) →
  native-select no yes (encode value) ≡ encode (select no yes value)
split-preserves no yes false = leaf-preserves no false
split-preserves no yes true = leaf-preserves yes true

-- A closed expression can feed one selector's result to another selector.
data Expression : Set where
  bool : Bool → Expression
  apply : Leaf → Leaf → Expression → Expression

evaluate : Expression → Bool
evaluate (bool value) = value
evaluate (apply no yes argument) = select no yes (evaluate argument)

native-evaluate : Expression → Word
native-evaluate (bool value) = encode value
native-evaluate (apply no yes argument) =
  native-select no yes (native-evaluate argument)

expression-preserves : (expression : Expression) →
  native-evaluate expression ≡ encode (evaluate expression)
expression-preserves (bool value) = refl
expression-preserves (apply no yes argument)
  rewrite expression-preserves argument =
    split-preserves no yes (evaluate argument)

-- A nullary constructor introduces no fields, so each branch retains both
-- positions in the same order. A saturated call establishes new positions.
data Position : Set where
  first second : Position

operand : {A : Set} → Position → A → A → A
operand first a b = a
operand second a b = b

data Binary : Set where
  read : Position → Binary
  result : Bool → Binary
  test : Position → Binary → Binary → Binary
  invoke : Binary → Binary → Binary → Binary

eval-binary : Binary → Bool → Bool → Bool
eval-binary (read position) a b = operand position a b
eval-binary (result value) a b = value
eval-binary (test position no yes) a b =
  on-bool (operand position a b) (eval-binary no a b) (eval-binary yes a b)
eval-binary (invoke body left right) a b =
  eval-binary body (eval-binary left a b) (eval-binary right a b)

native-binary : Binary → Word → Word → Word
native-binary (read position) a b = operand position a b
native-binary (result value) a b = encode value
native-binary (test position no yes) a b =
  on-word (operand position a b) (native-binary no a b) (native-binary yes a b)
native-binary (invoke body left right) a b =
  native-binary body (native-binary left a b) (native-binary right a b)

operand-preserves : (position : Position) (a b : Bool) →
  operand position (encode a) (encode b) ≡ encode (operand position a b)
operand-preserves first a b = refl
operand-preserves second a b = refl

binary-preserves : (body : Binary) (a b : Bool) →
  native-binary body (encode a) (encode b) ≡ encode (eval-binary body a b)
binary-preserves (read position) a b = operand-preserves position a b
binary-preserves (result value) a b = refl
binary-preserves (test position no yes) a b
  rewrite operand-preserves position a b
        | binary-preserves no a b
        | binary-preserves yes a b =
    branch-preserves (operand position a b) (eval-binary no a b) (eval-binary yes a b)
binary-preserves (invoke body left right) a b
  rewrite binary-preserves left a b | binary-preserves right a b =
    binary-preserves body (eval-binary left a b) (eval-binary right a b)

-- Reserve 15 command words for the entry and a literal return. Each visited
-- expression or extra split contributes at most 25 more command words.
_ : 15 + 25 * 256 + 1777 ≡ 8192
_ = refl

-- Native tests also lower the following checked definitions from this file.
flip : Bool → Bool
flip false = true
flip true = false

identity : Bool → Bool
identity b = b

literal-true : Bool
literal-true = true

flip-true : Bool
flip-true = flip literal-true

flip-false : Bool
flip-false = flip false

alias-false : Bool
alias-false = flip-true

two-flips : Bool
two-flips = identity (flip (flip true))

always-true : Bool → Bool
always-true _ = true

const-selected : Bool
const-selected = always-true false

invert : Bool → Bool
invert b = flip (identity b)

branch-select : Bool → Bool
branch-select false = invert false
branch-select true = flip true

nested-false : Bool
nested-false = branch-select true

nested-true : Bool
nested-true = branch-select false

keep-first : Bool → Bool → Bool
keep-first a b = a

keep-second : Bool → Bool → Bool
keep-second a b = b

implies : Bool → Bool → Bool
implies false b = true
implies true false = false
implies true true = true

apply-binary : Bool → Bool → Bool
apply-binary a b = implies (keep-second b a) (keep-first b a)

first-operand : Bool
first-operand = keep-first true false

second-operand : Bool
second-operand = keep-second true false

case-false-false : Bool
case-false-false = implies false false

case-false-true : Bool
case-false-true = implies false true

case-true-false : Bool
case-true-false = implies true false

case-true-true : Bool
case-true-true = implies true true

composed-binary : Bool
composed-binary = apply-binary false true

flip-true-witness : flip-true ≡ false
flip-true-witness = refl

flip-false-witness : flip-false ≡ true
flip-false-witness = refl

alias-witness : alias-false ≡ false
alias-witness = refl

two-flips-witness : two-flips ≡ true
two-flips-witness = refl

const-selected-witness : const-selected ≡ true
const-selected-witness = refl

nested-false-witness : nested-false ≡ false
nested-false-witness = refl

nested-true-witness : nested-true ≡ true
nested-true-witness = refl

first-operand-witness : first-operand ≡ true
first-operand-witness = refl

second-operand-witness : second-operand ≡ false
second-operand-witness = refl

case-false-false-witness : case-false-false ≡ true
case-false-false-witness = refl

case-false-true-witness : case-false-true ≡ true
case-false-true-witness = refl

case-true-false-witness : case-true-false ≡ false
case-true-false-witness = refl

case-true-true-witness : case-true-true ≡ true
case-true-true-witness = refl

composed-binary-witness : composed-binary ≡ true
composed-binary-witness = refl
