-- feature: lexical_structure/names
-- expect: reject
-- agda-error: a name cannot contain two consecutive underscores
module ch01_lexical_structure.ex04_reject_adjacent_underscores where

-- A name alternates name parts and underscores, so two underscores in a row
-- (`foo__bar`) do not form a valid name.

postulate
  foo__bar : Set
