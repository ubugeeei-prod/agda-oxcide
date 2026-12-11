-- feature: universe_levels/intrinsic_properties
-- expect: reject
-- agda-error: [UnequalLevel]
-- `lsuc a` is never the same level as `a`.
module ch28_universe_levels.ex09_level_successor_distinct where

open import Agda.Primitive

lower : {F : (l : Level) → Set l} {a : Level} → F (lsuc a) → F a
lower x = x
