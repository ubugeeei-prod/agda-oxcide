-- feature: cumulativity/basics
-- expect: reject
-- agda-error: Set != Set₁
-- Without the option, `Nat : Set` does not also have type `Set₁`.
module ch30_cumulativity.ex02_no_subtyping_by_default where

open import Agda.Builtin.Nat

large : Set₁
large = Nat
