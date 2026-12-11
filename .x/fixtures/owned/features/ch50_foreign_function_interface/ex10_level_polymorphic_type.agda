-- feature: foreign-function-interface/polymorphism
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex10_level_polymorphic_type where

-- Level arguments have no Haskell counterpart. A type synonym with
-- phantom parameters absorbs them.

open import Agda.Primitive

data Either {a b : Level} (A : Set a) (B : Set b) : Set (a ⊔ b) where
  left  : A → Either A B
  right : B → Either A B

{-# FOREIGN GHC type AgdaEither a b = Either #-}
{-# COMPILE GHC Either = data AgdaEither (Left | Right) #-}
