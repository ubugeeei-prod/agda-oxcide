{-# OPTIONS --no-positivity-check #-}
-- feature: datatypes/strict positivity
-- expect: accept
-- note: The option disables a safety check; the case shows why the check exists.
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex18_no_positivity_check_paradox where

-- With the positivity check turned off, a negative datatype yields an
-- element of the empty type without any recursion.

data ⊥ : Set where

data Bad : Set where
  bad : (Bad → ⊥) → Bad

self-app : Bad → ⊥
self-app (bad f) = f (bad f)

absurd : ⊥
absurd = self-app (bad self-app)
