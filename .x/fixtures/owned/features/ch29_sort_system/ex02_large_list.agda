-- feature: sort_system/universes
-- expect: accept
-- A list of sets needs a list type in `Set₁`; its product lands in `Set`.
-- note: adapted from the Agda user manual (sort-system), MIT license
module ch29_sort_system.ex02_large_list where

open import Agda.Builtin.Unit

data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

data List₁ (A : Set₁) : Set₁ where
  []   : List₁ A
  _::_ : A → List₁ A → List₁ A

infixr 5 _::_
infixr 2 _×_

Prod : List₁ Set → Set
Prod []        = ⊤
Prod (A :: As) = A × Prod As
