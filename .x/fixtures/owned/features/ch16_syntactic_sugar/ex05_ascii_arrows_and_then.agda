-- feature: syntactic_sugar/do_notation
-- expect: accept
module ch16_syntactic_sugar.ex05_ascii_arrows_and_then where

-- Binds may use the ASCII arrow `<-`, and a statement whose result is not
-- bound desugars to `_>>_`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

-- A writer-like "monad" that counts steps alongside a value.
record Counted (A : Set) : Set where
  constructor _counted_
  field
    value : A
    steps : Nat

_>>=_ : {A B : Set} → Counted A → (A → Counted B) → Counted B
(a counted m) >>= f = let b counted n = f a in b counted (m + n)

_>>_ : {A B : Set} → Counted A → Counted B → Counted B
c >> d = c >>= λ _ → d

tick : Counted Nat
tick = 0 counted 1

run : Counted Nat
run = do
  tick
  x <- 5 counted 0
  tick
  (x * 2) counted 0

result : run ≡ 10 counted 2
result = refl
