-- feature: syntax_declarations/binding_syntax
-- expect: reject
-- agda-error: Not in scope
module ch15_syntaxdeclarations.ex02_reject_binder_outside_body where

-- The bound variable `x` scopes over `B` only, never over `A`.

record Σ (A : Set) (B : A → Set) : Set where
  field
    fst : A
    snd : B fst

syntax Σ A (λ x → B) = [ x ∈ A ] × B

postulate
  F : Set → Set
  ⊤ : Set

Bad : Set
Bad = [ x ∈ F x ] × ⊤
