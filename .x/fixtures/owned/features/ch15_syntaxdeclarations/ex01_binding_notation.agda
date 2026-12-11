-- feature: syntax_declarations/binding_syntax
-- expect: accept
-- note: adapted from the Agda user manual (syntax-declarations), MIT license
module ch15_syntaxdeclarations.ex01_binding_notation where

-- A syntax declaration can bind a variable: in `[ x ∈ A ] × B`, the
-- name `x` is bound in `B`. The plain name `Σ` remains usable as well.

record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B fst

syntax Σ A (λ x → B) = [ x ∈ A ] × B

witness : ∀ {A B} → [ x ∈ A ] × B → A
witness (x , _) = x

plainName : (A : Set) → (A → Set) → Set
plainName A B = Σ A B
