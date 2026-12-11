-- feature: core_language/internal syntax
-- expect: reject
-- agda-error: ambiguous constructor on
module ch02_core_language.ex23_reject_ambiguous_overload where

-- Without an expected type an overloaded constructor cannot be resolved.

data Light : Set where
  on off : Light

data Switch : Set where
  on off : Switch

unknown = on
