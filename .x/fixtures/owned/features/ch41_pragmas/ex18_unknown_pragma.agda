-- feature: pragmas/index
-- expect: reject
-- agda-error: [ParseError]
-- Only the pragmas in the index are recognised.
module ch41_pragmas.ex18_unknown_pragma where

{-# NOT_A_PRAGMA #-}
