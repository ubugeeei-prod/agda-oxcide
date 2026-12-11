-- feature: built_ins/maybe
-- expect: accept
module ch19_built_ins.ex06_maybe_binding where

-- `MAYBE` binds an option type (constructors automatically). With `SIGMA`,
-- `CHAR`, and `STRING` it gives `primStringUncons` its type.

open import Agda.Primitive

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

{-# BUILTIN MAYBE Maybe #-}

record Σ {a b} (A : Set a) (B : A → Set b) : Set (a ⊔ b) where
  constructor _,_
  field
    fst : A
    snd : B fst

{-# BUILTIN SIGMA Σ #-}

postulate Char String : Set
{-# BUILTIN CHAR Char #-}
{-# BUILTIN STRING String #-}

primitive
  primStringUncons : String → Maybe (Σ Char (λ _ → String))

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

infix 4 _≡_

split : primStringUncons "ab" ≡ just ('a' , "b")
split = refl

empty : primStringUncons "" ≡ nothing
empty = refl
