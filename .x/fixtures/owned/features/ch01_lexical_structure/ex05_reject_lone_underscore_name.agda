-- feature: lexical_structure/names
-- expect: reject
-- agda-error: :<ERROR>  Set where
module ch01_lexical_structure.ex05_reject_lone_underscore_name where

-- A name must contain at least one name part, so a lone `_` cannot name a
-- data type.

data _ : Set where
