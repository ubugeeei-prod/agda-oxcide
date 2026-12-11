-- feature: flat/option
-- expect: reject
-- agda-error: Cohesion attributes have not been enabled (use --cohesion to enable
module ch48_flat.ex05_flat_needs_cohesion where

-- The flat attribute is available only with --cohesion.

crispId : {A : Set} (@♭ x : A) → A
crispId x = x
