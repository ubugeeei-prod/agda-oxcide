{-# OPTIONS --erasure #-}
-- feature: lambda_abstraction/modalities
-- expect: accept
module ch04_lambda_abstraction.ex12_erased_binder where

-- With --erasure, `@0` marks a lambda binder as erased at run time.

identity : (@0 A : Set) → A → A
identity = λ (@0 A : Set) x → x
