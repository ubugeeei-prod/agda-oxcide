-- feature: lexical_structure/names
-- expect: reject
-- agda-error: the part data is not valid because it is a keyword
module ch01_lexical_structure.ex03_reject_keyword_name_part where

-- `data_?` splits into the name parts `data` and `?`; a keyword cannot be a
-- name part on its own, so the declaration does not parse.

postulate
  data_? : Set
