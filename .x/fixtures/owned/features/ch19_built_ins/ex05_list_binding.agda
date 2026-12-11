-- feature: built_ins/list
-- expect: accept
module ch19_built_ins.ex05_list_binding where

-- `LIST` binds the type, and its constructors are bound automatically.
-- `List : Set → Set` is accepted too. Binding it (with `CHAR` and `STRING`)
-- enables primitives that convert strings to and from lists.

data List (A : Set) : Set where
  []  : List A
  _∷_ : A → List A → List A

infixr 5 _∷_

{-# BUILTIN LIST List #-}

postulate Char String : Set
{-# BUILTIN CHAR Char #-}
{-# BUILTIN STRING String #-}

primitive
  primStringToList   : String → List Char
  primStringFromList : List Char → String

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

infix 4 _≡_

exploded : primStringToList "hi" ≡ 'h' ∷ 'i' ∷ []
exploded = refl

roundTrip : primStringFromList ('o' ∷ 'k' ∷ []) ≡ "ok"
roundTrip = refl
