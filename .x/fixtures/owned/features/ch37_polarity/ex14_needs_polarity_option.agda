-- feature: polarity/option
-- expect: reject
-- agda-error: [AttributeKindNotEnabled]
-- Polarity annotations need the --polarity option.
module ch37_polarity.ex14_needs_polarity_option where

open import Agda.Builtin.Nat

strictly-positive : @++ Set → Set
strictly-positive A = Nat → A
