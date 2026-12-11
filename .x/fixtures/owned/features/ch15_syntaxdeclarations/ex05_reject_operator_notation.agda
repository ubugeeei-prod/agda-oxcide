-- feature: syntax_declarations/restrictions
-- expect: reject
-- agda-error: Syntax declarations are allowed only for simple names (without holes)
-- note: adapted from the Agda user manual (syntax-declarations), MIT license
module ch15_syntaxdeclarations.ex05_reject_operator_notation where

-- Syntax declarations are restricted to ordinary names; an operator such as
-- `_==_` cannot be given one.

postulate
  _==_ : Set → Set → Set

syntax _==_ x y = x === y
