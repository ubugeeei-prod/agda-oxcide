-- feature: sort_system/universes
-- expect: reject
-- agda-error: Set₁ != Set
-- A list type declared over small types cannot hold `Set`.
module ch29_sort_system.ex03_small_list_of_sets where

data List (A : Set) : Set where
  []   : List A
  _::_ : A → List A → List A

Sets : Set₁
Sets = List Set
