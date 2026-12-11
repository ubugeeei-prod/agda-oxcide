-- feature: universe_levels/level_type
-- expect: accept
-- `Level` has no constructors to match on: `lzero` in a pattern is just a
-- fresh variable, so the first clause matches every level.
module ch28_universe_levels.ex14_level_name_is_bound where

open import Agda.Primitive
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

is-zero : Level → Bool
is-zero lzero = true

always : is-zero (lsuc (lsuc lzero)) ≡ true
always = refl
