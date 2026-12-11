{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_definitions
-- expect: accept
-- A definition marked `@0` may only be used in erased positions, such as
-- types.
module ch35_runtime_irrelevance.ex04_erased_definition where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

@0 spec : Nat → Nat
spec n = n + 0

impl : Nat → Nat
impl n = n

proof : ∀ n → spec n ≡ impl n
proof zero    = refl
proof (suc n) rewrite proof n = refl
