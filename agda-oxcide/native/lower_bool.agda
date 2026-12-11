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

leaf : Leaf → Bool → Bool
leaf input value = value
leaf (literal result) value = result

native-leaf : Leaf → Word → Word
native-leaf input value = value
native-leaf (literal result) value = encode result

leaf-preserves : (body : Leaf) (value : Bool) →
  native-leaf body (encode value) ≡ encode (leaf body value)
leaf-preserves input value = refl
leaf-preserves (literal result) value = refl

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

-- Reserve 15 command words for the entry and a literal return. Each visited
-- expression contributes at most 25 more for the largest selector.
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
