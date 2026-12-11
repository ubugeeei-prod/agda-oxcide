{-# OPTIONS --safe #-}
-- feature: built_ins/equality/trust_me
-- expect: reject
-- agda-error: Importing module Agda.Builtin.TrustMe not using the --safe flag
module ch19_built_ins.ex28_reject_trust_me_safe where

-- `Agda.Builtin.TrustMe` is not safe, so a `--safe` module cannot import
-- it.

open import Agda.Builtin.TrustMe
