-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module named_binder_level where

-- The level of Set _ is created under the named binders b and ℓ. After
-- the clause matches b, the equation applies the level to true, which a
-- solution can match on. Pinned Agda 2.8.0 leaves the level unsolved.
-- Under anonymous arrows, as in owned/solvable_metas.agda, the level does
-- not depend on the matched argument at all.

open import Agda.Primitive using (Level)
open import Agda.Builtin.Bool using (Bool; true; false)

universe : (b : Bool) (ℓ : Level) → Set _
universe true ℓ = Set ℓ
universe false ℓ = Set ℓ
