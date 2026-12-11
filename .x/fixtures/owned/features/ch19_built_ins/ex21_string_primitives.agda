-- feature: built_ins/strings
-- expect: accept
module ch19_built_ins.ex21_string_primitives where

-- String primitives from `Agda.Builtin.String`, and the injectivity of
-- the list conversions from its `Properties` module.

open import Agda.Builtin.Bool
open import Agda.Builtin.Char
open import Agda.Builtin.List
open import Agda.Builtin.Maybe
open import Agda.Builtin.Sigma
open import Agda.Builtin.Equality
open import Agda.Builtin.String
open import Agda.Builtin.String.Properties

appended : primStringAppend "foo" "bar" ≡ "foobar"
appended = refl

equal : primStringEquality "abc" "abc" ≡ true
equal = refl

shown : primShowString "a\"b" ≡ "\"a\\\"b\""
shown = refl

shownNat : primShowNat 42 ≡ "42"
shownNat = refl

uncons : primStringUncons "xy" ≡ just ('x' , "y")
uncons = refl

toListInjective : ∀ a b → primStringToList a ≡ primStringToList b → a ≡ b
toListInjective = primStringToListInjective

fromListInjective : ∀ a b → primStringFromList a ≡ primStringFromList b → a ≡ b
fromListInjective = primStringFromListInjective

-- A surrogate code point in a string literal becomes U+FFFD.
replaced : primStringToList "\xD800" ≡ '\xFFFD' ∷ []
replaced = refl
