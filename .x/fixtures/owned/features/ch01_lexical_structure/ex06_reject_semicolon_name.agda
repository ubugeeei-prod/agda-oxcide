-- feature: lexical_structure/keywords_and_special_symbols
-- expect: reject
-- agda-error: A `postulate` block can only contain type signatures
module ch01_lexical_structure.ex06_reject_semicolon_name where

-- `;` is a special symbol and never part of a name: `a;b : Set` reads as
-- the bare statement `a` followed by `b : Set`.

postulate
  a;b : Set
