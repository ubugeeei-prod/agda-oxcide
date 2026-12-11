-- feature: lexical_structure/comments
-- expect: reject
-- agda-error: Unterminated '{-'
module ch01_lexical_structure.ex20_reject_unterminated_comment where

-- Block comments nest, so the inner `{-` needs its own `-}`; one closing
-- marker leaves the outer comment open at the end of the file.

{- outer {- inner
-}
