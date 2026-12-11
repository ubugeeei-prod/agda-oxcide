-- feature: datatypes/indexed datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex11_indexed_predicate where

-- An indexed datatype can describe a predicate: `Even n` holds exactly
-- for even `n`.

open import Agda.Builtin.Nat

data Even : Nat → Set where
  even-zero  : Even zero
  even-plus2 : {n : Nat} → Even n → Even (suc (suc n))

four : Even 4
four = even-plus2 (even-plus2 even-zero)
