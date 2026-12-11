-- feature: built_ins/universe_levels
-- expect: accept
module ch19_built_ins.ex33_universe_levels where

-- `LEVEL`, `LEVELZERO`, `LEVELSUC`, and `LEVELMAX` are bound in the
-- auto-imported `Agda.Primitive`. Without `--level-universe`, `LevelUniv`
-- is just `Set`.

open import Agda.Primitive

data _≡_ {a} {A : Set a} (x : A) : A → Set a where
  refl : x ≡ x

maxIdempotent : (ℓ : Level) → (ℓ ⊔ ℓ) ≡ ℓ
maxIdempotent ℓ = refl

maxZero : (ℓ : Level) → (lzero ⊔ ℓ) ≡ ℓ
maxZero ℓ = refl

sucDistributes : (a b : Level) → lsuc (a ⊔ b) ≡ (lsuc a ⊔ lsuc b)
sucDistributes a b = refl

LevelSort : LevelUniv
LevelSort = Level
