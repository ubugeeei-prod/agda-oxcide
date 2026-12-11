-- feature: universe_levels/intrinsic_properties
-- expect: reject
-- agda-error: [NotLeqSort]
-- Only the listed laws hold: `a ⊔ b` is not the same as `a` in general.
module ch28_universe_levels.ex08_level_not_equal where

open import Agda.Primitive

drop : {F : (l : Level) → Set l} {a b : Level} → F (a ⊔ b) → F a
drop x = x
