-- feature: reflection/argumentless_alias_names
-- expect: reject
-- agda-error: [CantResolveOverloadedConstructorsTargetingSameDatatype]
module ch49_reflection.ex26_reject_ambiguous_alias_constructors where

-- Bringing a constructor and its copy into scope leaves two choices for
-- the same type. Each keeps its own identity during overload resolution.

module Original where
  data D : Set where
    c : D

module Alias = Original
open Original using (c)
open Alias using (c)

bad : Original.D
bad = c
