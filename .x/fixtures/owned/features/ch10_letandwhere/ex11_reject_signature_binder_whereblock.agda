-- feature: letandwhere/variable scope
-- expect: reject
-- agda-error: Not in scope:
module ch10_letandwhere.ex11_reject_signature_binder_whereblock where

-- Only the pattern variables of the parent clause are in scope in its
-- where-block. Without the binder `{A}`, the signature's `A` is not.

open import Agda.Builtin.List

reverse : {A : Set} → List A → List A
reverse xs = rev-append xs []
  where
  rev-append : List A → List A → List A
  rev-append []       ys = ys
  rev-append (x ∷ xs) ys = rev-append xs (x ∷ ys)
