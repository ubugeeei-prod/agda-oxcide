-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module large_parameter where

data Store (A : Set₁) : Set where
  store : A → Store A
