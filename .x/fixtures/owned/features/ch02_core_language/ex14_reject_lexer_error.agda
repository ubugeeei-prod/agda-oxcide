-- feature: core_language/lexer
-- expect: reject
-- agda-error: Unterminated '{-'
module ch02_core_language.ex14_reject_lexer_error where

-- The lexer rejects a block comment that is never closed.

{- this comment never ends
