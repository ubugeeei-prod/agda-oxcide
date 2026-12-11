{-# OPTIONS --erasure #-}
-- feature: modalities/positional
-- expect: accept
-- Erasure has boxed unboxings: `@0 unbox : @0 A → A` is definable.
module ch36_modalities.ex06_erased_boxed_unboxing where

@0 unbox : {A : Set} → @0 A → A
unbox x = x
