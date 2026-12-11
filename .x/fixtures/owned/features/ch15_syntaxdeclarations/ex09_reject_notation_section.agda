-- feature: syntax_declarations/full_application
-- expect: reject
-- agda-error: Could not parse the application _⊕ ⊤
module ch15_syntaxdeclarations.ex09_reject_notation_section where

-- Unlike mixfix operators, syntax cannot be used as a section: `_⊕ ⊤`
-- names no operator.

postulate
  ⊤ : Set
  plus : Set → Set → Set

syntax plus a b = a ⊕ b

partial : Set → Set
partial = _⊕ ⊤
