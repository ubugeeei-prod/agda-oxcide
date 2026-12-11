-- feature: mutualrecursion/forward declaration
-- expect: accept
module ch11_mutualrecursion.ex08_definition_hidden_parameters where

-- In the definition part, implicit parameters can be omitted or bound by
-- name.

data Wrap {A : Set} (a : A) : Set
data Wrap a where
  wrap : Wrap a

data Tagged {A : Set} (a : A) : Set
data Tagged {A = X} a where
  tagged : X → Tagged a
