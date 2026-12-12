{-# OPTIONS --safe --without-K #-}

module lower_nat where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_; _-_; _*_)

data Operation : Set where
  plus minus times : Operation

apply : Operation → Nat → Nat → Nat
apply plus x y = x + y
apply minus x y = x - y
apply times x y = x * y

data Expression : Set where
  literal : Nat → Expression
  step : Expression → Expression
  combine : Operation → Expression → Expression → Expression

evaluate : Expression → Nat
evaluate (literal n) = n
evaluate (step e) = suc (evaluate e)
evaluate (combine op x y) = apply op (evaluate x) (evaluate y)

data _≤_ : Nat → Nat → Set where
  bottom : {bound : Nat} → zero ≤ bound
  both : {x y : Nat} → x ≤ y → suc x ≤ suc y

within : (bound value : Nat) → Maybe (value ≤ bound)
within bound zero = just bottom
within zero (suc n) = nothing
within (suc bound) (suc n) with within bound n
... | nothing = nothing
... | just proof = just (both proof)

-- Every emitted value must fit, even when a later operation would discard it.
data Accepted (bound : Nat) : Expression → Set where
  constant : {n : Nat} → n ≤ bound → Accepted bound (literal n)
  successor : {e : Expression} → Accepted bound e →
    evaluate (step e) ≤ bound → Accepted bound (step e)
  binary : {op : Operation} {x y : Expression} →
    Accepted bound x → Accepted bound y →
    evaluate (combine op x y) ≤ bound → Accepted bound (combine op x y)

lower : (bound : Nat) (e : Expression) → Maybe (Accepted bound e)
lower bound (literal n) with within bound n
... | nothing = nothing
... | just proof = just (constant proof)
lower bound (step e) with lower bound e | within bound (evaluate (step e))
... | just body | just proof = just (successor body proof)
... | _ | _ = nothing
lower bound (combine op x y)
  with lower bound x | lower bound y | within bound (evaluate (combine op x y))
... | just left | just right | just proof = just (binary left right proof)
... | _ | _ | _ = nothing

data Word (bound : Nat) : Set where
  encode : (n : Nat) → n ≤ bound → Word bound

decode : {bound : Nat} → Word bound → Nat
decode (encode n proof) = n

emitted : {bound : Nat} {e : Expression} → Accepted bound e → Word bound
emitted (constant proof) = encode _ proof
emitted (successor body proof) = encode _ proof
emitted (binary left right proof) = encode _ proof

emitted-preserves : {bound : Nat} {e : Expression} →
  (accepted : Accepted bound e) → decode (emitted accepted) ≡ evaluate e
emitted-preserves (constant proof) = refl
emitted-preserves (successor body proof) = refl
emitted-preserves (binary left right proof) = refl

overflowing-child :
  lower 4 (combine times (combine plus (literal 4) (literal 1)) (literal 0))
  ≡ nothing
overflowing-child = refl

-- The function, entry block, and return take 12 words. A visit can add at
-- most seven words, for the constant and I64 addition emitted by successor.
_ : 12 + 7 * 256 + 6388 ≡ 8192
_ = refl

sum : Nat
sum = 20 + 21

successor-of-sum : Nat
successor-of-sum = suc sum

polynomial : Nat
polynomial = (8 + 9) * 3 - 9

truncated : Nat
truncated = 4 - 9

from-zero : Nat
from-zero = suc (suc zero)

zero-product : Nat
zero-product = 42 * zero

_ : successor-of-sum ≡ 42
_ = refl

_ : polynomial ≡ 42
_ = refl

_ : truncated ≡ 0
_ = refl

_ : from-zero ≡ 2
_ = refl

_ : zero-product ≡ 0
_ = refl
