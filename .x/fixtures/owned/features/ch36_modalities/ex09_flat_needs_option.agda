-- feature: modalities/flat
-- expect: reject
-- agda-error: [AttributeKindNotEnabled]
-- Without --cohesion, the flat annotation is not available.
module ch36_modalities.ex09_flat_needs_option where

const : {A : Set} → @♭ A → A
const x = x
