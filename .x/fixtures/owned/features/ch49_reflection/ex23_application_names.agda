-- feature: reflection/names_in_module_applications
-- expect: accept
module ch49_reflection.ex23_application_names where

-- A copied definition has the name of its application and the original
-- member spelling. Opening and renaming change how the name is reached.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Reflection

module Original (b : Bool) where
  value : Bool
  value = b
  module Inner where
    other : Bool
    other = value

module Alias = Original true renaming (value to renamed; module Inner to Swapped)
module Second = Original false
open Alias using (renamed)

shown : primShowQName (quote Alias.renamed) ≡
        "ch49_reflection.ex23_application_names.Alias.value"
shown = refl

nested : primShowQName (quote Alias.Swapped.other) ≡
         "ch49_reflection.ex23_application_names.Alias.Inner.other"
nested = refl

same : primQNameEquality (quote Alias.renamed) (quote renamed) ≡ true
same = refl

different : primQNameEquality (quote Alias.renamed) (quote Second.value) ≡ false
different = refl

compute : Alias.renamed ≡ true
compute = refl

module Opened (b : Bool) where
  open module A = Original b using (value) public

openedCopy : primShowQName (quote Opened.value) ≡
             "ch49_reflection.ex23_application_names.Opened.A.value"
openedCopy = refl

record R : Set where
  field get : Bool

module Instance = R {{...}}

instanceCopy : primShowQName (quote Instance.get) ≡
               "ch49_reflection.ex23_application_names.Instance.get"
instanceCopy = refl
