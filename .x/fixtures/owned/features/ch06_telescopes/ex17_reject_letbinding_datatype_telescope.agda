-- feature: telescopes/let bindings in telescopes
-- expect: reject
-- agda-error: is not allowed in a telescope here.
module ch06_telescopes.ex17_reject_letbinding_datatype_telescope where

-- Data and record telescopes cannot contain `let` bindings.

postulate
  List : Set → Set

data Wrap (X : Set) (let LX = List X) : Set where
  wrap : LX → Wrap X
