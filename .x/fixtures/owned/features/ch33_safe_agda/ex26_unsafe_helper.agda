-- feature: safe_agda/coinfective
-- expect: accept
-- An ordinary module without --safe; it uses a postulate. The next cases
-- import it.
module ch33_safe_agda.ex26_unsafe_helper where

postulate
  Axiom : Set
