-- feature: abstract_definitions/scope
-- expect: reject
-- agda-error: Not in scope:
module ch20_abstractdefinitions.ex20_reject_copied_sealed_pair where

-- A module application copies a record together with its constructor, even
-- an alias without arguments. The constructor of an abstract record is out
-- of scope outside abstract definitions, so the copy fails.

module Inner where
  abstract
    record Pair : Set₁ where
      field
        fst : Set

module M = Inner
