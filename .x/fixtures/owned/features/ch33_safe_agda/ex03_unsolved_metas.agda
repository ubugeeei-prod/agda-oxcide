{-# OPTIONS --safe --allow-unsolved-metas #-}
-- feature: safe_agda/allow_unsolved_metas
-- expect: reject
-- agda-error: --allow-unsolved-metas
-- --allow-unsolved-metas would accept unfinished proofs.
module ch33_safe_agda.ex03_unsolved_metas where

open import Agda.Builtin.Nat

n : Nat
n = _
