-- feature: recordtypes/record modules
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex23_recordmodule_definitions where

-- Definitions inside a record declaration join the record module.

record Functor (F : Set → Set) : Set₁ where
  field
    fmap : ∀ {A B} → (A → B) → F A → F B

  _<$_ : ∀ {A B} → A → F B → F A
  x <$ fb = fmap (λ _ → x) fb

replace : {F : Set → Set} → Functor F → {A B : Set} → A → F B → F A
replace functor = Functor._<$_ functor
