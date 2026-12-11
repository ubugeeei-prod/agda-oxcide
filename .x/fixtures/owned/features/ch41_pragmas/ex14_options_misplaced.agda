{-# OPTIONS --warning=error #-}
-- feature: pragmas/options
-- expect: reject
-- agda-error: UselessPragma
-- OPTIONS pragmas must come before the top-level module header; a later
-- one is useless (a warning, made fatal by the first pragma).
module ch41_pragmas.ex14_options_misplaced where

{-# OPTIONS --without-K #-}
