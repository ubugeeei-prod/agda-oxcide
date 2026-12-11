-- feature: without_k/infective
-- expect: accept
-- The other direction is fine: a module with K may import a --without-K
-- module.
module ch32_without_k.ex12_k_user_imports_j where

open import ch32_without_k.ex01_axiom_j
