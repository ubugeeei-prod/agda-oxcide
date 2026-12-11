-- feature: core_language/signatures and definitions
-- expect: accept
module ch02_core_language.ex07_signature_apart_from_definition where

-- The signature part and the definition part of a declaration may be
-- separated by other declarations.

open import Agda.Builtin.Nat

later : Nat

unrelated : Nat
unrelated = 0

later = suc unrelated
