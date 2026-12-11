-- feature: safe_agda/coinfective
-- expect: accept
-- Without --safe, nothing restricts imports, and postulates are allowed.
module ch33_safe_agda.ex29_unsafe_imports_unsafe where

open import ch33_safe_agda.ex26_unsafe_helper

postulate
  witness : Axiom
