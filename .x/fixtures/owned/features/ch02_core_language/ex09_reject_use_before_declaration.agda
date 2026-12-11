-- feature: core_language/signatures and definitions
-- expect: reject
-- agda-error: Not in scope:
module ch02_core_language.ex09_reject_use_before_declaration where

-- Names must be declared before they are used: `early` mentions `late`
-- before `late` has a signature.

open import Agda.Builtin.Nat

early : Nat
early = late

late : Nat
late = 0
