-- feature: literal_overloading/strings
-- expect: reject
-- agda-error: No instance of type IsStringChar .IsString.Constraint "ab" was
module ch18_literal_overloading.ex10_reject_string_constraint where

-- A string constraint that admits only one-character strings rejects
-- longer literals at type `Char`.

open import Agda.Builtin.Char
open import Agda.Builtin.List
open import Agda.Builtin.String
open import Agda.Builtin.Unit
open import Agda.Builtin.FromString

data ⊥ : Set where

Single : List Char → Set
Single (_ ∷ []) = ⊤
Single _        = ⊥

head : (cs : List Char) → Single cs → Char
head (c ∷ []) _ = c

instance
  IsStringChar : IsString Char
  IsStringChar .IsString.Constraint s = Single (primStringToList s)
  IsStringChar .IsString.fromString s {{p}} = head (primStringToList s) p

letter : Char
letter = "a"

word : Char
word = "ab"
