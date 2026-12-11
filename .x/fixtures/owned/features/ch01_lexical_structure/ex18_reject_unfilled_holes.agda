-- feature: lexical_structure/holes
-- expect: reject
-- agda-error: Unsolved interaction metas
module ch01_lexical_structure.ex18_reject_unfilled_holes where

-- `?` and `{! … !}` (which may nest) are holes. The checker ignores their
-- contents, and a batch check fails while holes remain.

open import Agda.Builtin.Nat

question : Nat
question = ?

nested : Nat
nested = {! suc {! 0 !} !}
