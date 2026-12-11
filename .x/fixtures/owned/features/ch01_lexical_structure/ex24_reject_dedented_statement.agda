-- feature: lexical_structure/layout
-- expect: reject
-- agda-error: suc<ERROR>
module ch01_lexical_structure.ex24_reject_dedented_statement where

-- A line indented less than its block's first statement closes the block;
-- here the stray constructor then sits where no declaration may start.

data Nat : Set where
    zero : Nat
  suc  : Nat → Nat
