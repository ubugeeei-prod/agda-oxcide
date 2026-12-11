{-# OPTIONS --safe --without-K #-}
-- feature: safe_agda/erase_equality
-- expect: reject
-- agda-error: Importing module Agda.Builtin.Equality.Erase not using the
-- With --without-K, primEraseEquality would derive the K axiom. Its
-- module is not --without-K, so a --without-K module cannot import it.
module ch33_safe_agda.ex19_erase_equality where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Erase
