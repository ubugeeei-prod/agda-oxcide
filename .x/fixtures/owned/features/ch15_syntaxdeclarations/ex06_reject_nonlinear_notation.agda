-- feature: syntax_declarations/restrictions
-- expect: reject
-- agda-error: syntax must use holes exactly once
-- note: adapted from the Agda user manual (syntax-declarations), MIT license
module ch15_syntaxdeclarations.ex06_reject_nonlinear_notation where

-- Syntax must be linear: each hole is used exactly once.

postulate
  wrong : Set → Set

syntax wrong x = x + x
