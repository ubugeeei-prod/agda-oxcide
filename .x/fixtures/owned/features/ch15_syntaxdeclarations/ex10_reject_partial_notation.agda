-- feature: syntax_declarations/full_application
-- expect: reject
-- agda-error: Could not parse the application [ x ∈ A ] ×
module ch15_syntaxdeclarations.ex10_reject_partial_notation where

-- Syntax must be fully applied: leaving out the body of the binding
-- notation does not parse.

record Σ (A : Set) (B : A → Set) : Set where
  field
    fst : A
    snd : B fst

syntax Σ A (λ x → B) = [ x ∈ A ] × B

Partial : Set → Set
Partial A = [ x ∈ A ] ×
