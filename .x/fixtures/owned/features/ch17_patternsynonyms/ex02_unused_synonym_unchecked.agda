-- feature: pattern_synonyms/definition
-- expect: accept
module ch17_patternsynonyms.ex02_unused_synonym_unchecked where

-- Synonyms are expanded on the abstract syntax: definitions are scope
-- checked but not type checked, so an ill-typed synonym is fine unused.

open import Agda.Builtin.Nat

pattern twoArgs a b = suc a b
