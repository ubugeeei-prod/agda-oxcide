-- feature: datatypes/simple datatypes
-- expect: accept
module ch08_datatypes.ex03_empty_type where

-- A datatype with no constructors has no elements; matching on it with an
-- absurd pattern proves anything.

data False : Set where

explode : {A : Set} → False → A
explode ()
