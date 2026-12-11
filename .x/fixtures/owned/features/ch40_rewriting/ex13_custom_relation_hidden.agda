{-# OPTIONS --rewriting #-}
-- feature: rewriting/advanced
-- expect: reject
-- agda-error: [IncorrectTypeForRewriteRelation]
-- A relation whose final arguments are hidden does not qualify.
module ch40_rewriting.ex13_custom_relation_hidden where

postulate
  Rel : {A : Set} {x y : A} → Set

{-# BUILTIN REWRITE Rel #-}
