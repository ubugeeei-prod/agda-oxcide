-- feature: syntactic_sugar/idiom_brackets
-- expect: accept
module ch16_syntactic_sugar.ex15_empty_idiom where

-- Brackets without any application, `(|)` or `⦇⦈`, expand to `empty`;
-- `pure`, `_<*>_`, and `_<|>_` need not be in scope for them.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

empty : {A : Set} → Maybe A
empty = nothing

ascii : (|) ≡ nothing {Nat}
ascii = refl

unicode : ⦇⦈ ≡ nothing {Nat}
unicode = refl
