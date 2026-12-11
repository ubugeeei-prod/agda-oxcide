{-# OPTIONS --erasure #-}
-- feature: reflection/argumentless_alias_names
-- expect: accept
module ch49_reflection.ex24_argumentless_alias_names where

-- Even a module application with no arguments gives its copied definitions
-- and constructors fresh names. They still use the original datatype.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

module Original where
  value : Bool
  value = true

  data D : Set where
    c : D

  module Inner where
    other : Bool
    other = false

module Alias = Original renaming (value to renamed; module Inner to Swapped)
module Again = Alias
open Alias using (renamed)

different : primQNameEquality (quote Original.value) (quote Alias.renamed) ≡ false
different = refl

same : primQNameEquality (quote renamed) (quote Alias.renamed) ≡ true
same = refl

repeated : primQNameEquality (quote Again.renamed) (quote Alias.renamed) ≡ false
repeated = refl

ordered : primQNameLess (quote Original.value) (quote Alias.renamed) ≡ true
ordered = refl

shown : primShowQName (quote Alias.renamed) ≡
        "ch49_reflection.ex24_argumentless_alias_names.Alias.value"
shown = refl

nested : primShowQName (quote Alias.Swapped.other) ≡
         "ch49_reflection.ex24_argumentless_alias_names.Alias.Inner.other"
nested = refl

constructorName : primShowQName (quote Alias.c) ≡
                  "ch49_reflection.ex24_argumentless_alias_names.Alias.c"
constructorName = refl

datatypeModule : primShowQName (quote Alias.D.c) ≡
                 "ch49_reflection.ex24_argumentless_alias_names.Alias.D.c"
datatypeModule = refl

constructorCopies :
  primQNameEquality (quote Alias.D.c) (quote Alias.c) ≡ false
constructorCopies = refl

fromPattern : Alias.D → Bool
fromPattern Alias.c = renamed

computation : fromPattern Original.c ≡ true
computation = refl

give : Term → Term → TC ⊤
give t hole = unify hole t

decoded : Original.D
decoded = unquote (give (con (quote Alias.c) []))

decodedValue : decoded ≡ Original.c
decodedValue = refl

@0 T : Set
T = Bool
  module T where
    module Erased = Original

erasedName : primQNameEquality (quote T.Erased.value) (quote Original.value) ≡ false
erasedName = refl
