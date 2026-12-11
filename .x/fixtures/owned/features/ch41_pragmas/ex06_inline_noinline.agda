-- feature: pragmas/inline
-- expect: accept
-- INLINE forces inlining and NOINLINE prevents automatic inlining.
-- note: adapted from the Agda user manual (pragmas), MIT license
module ch41_pragmas.ex06_inline_noinline where

_∘_ : {A B C : Set} → (B → C) → (A → B) → A → C
(f ∘ g) x = f (g x)
{-# NOINLINE _∘_ #-}

_o_ : (Set → Set) → (Set → Set) → Set → Set
(F o G) X = F (G X)
{-# INLINE _o_ #-}
