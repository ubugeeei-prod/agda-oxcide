-- feature: syntax_declarations/restrictions
-- expect: reject
-- agda-error: syntax must use holes exactly once
module ch15_syntaxdeclarations.ex07_reject_unused_hole where

-- Linearity also forbids dropping an argument: `y` never appears on the
-- right of the declaration.

postulate
  pair : Set → Set → Set

syntax pair x y = x !
