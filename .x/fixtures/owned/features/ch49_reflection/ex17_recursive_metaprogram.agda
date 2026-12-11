-- feature: reflection/macros
-- expect: reject
-- agda-error: Cannot unquote non-canonical type checking computation
module ch49_reflection.ex17_recursive_metaprogram where

-- Macros cannot be recursive. A recursive helper belongs outside the
-- macro block.

open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

macro
  peel : Term → Term → TC ⊤
  peel (con _ (_ ∷ arg _ x ∷ [])) hole = peel x hole
  peel t hole = unify hole t
