{-# OPTIONS --warning=error #-}
-- feature: pragmas/display
-- expect: reject
-- agda-error: NotInScope
-- Display forms are scope checked: an unknown name is reported (as a
-- warning, made fatal here by --warning=error).
module ch41_pragmas.ex02_display_unknown_name where

open import Agda.Builtin.Nat

{-# DISPLAY plus a b = a + b #-}
