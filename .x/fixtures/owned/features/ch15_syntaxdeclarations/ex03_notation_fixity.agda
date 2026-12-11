-- feature: syntax_declarations/fixity
-- expect: accept
module ch15_syntaxdeclarations.ex03_notation_fixity where

-- A fixity declaration for `Σ` applies to its syntax. At level 5 the
-- notation's last hole extends over the lower-level `_⊎_`.

data _⊎_ (A B : Set) : Set where
  inj₁ : A → A ⊎ B
  inj₂ : B → A ⊎ B

infixr 1 _⊎_

record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B fst

infix 5 Σ
syntax Σ A (λ x → B) = [ x ∈ A ] × B

pairOrNot : (A B : Set) → Set
pairOrNot A B = [ x ∈ A ] × B ⊎ A

fromPair : {A B : Set} → B → [ x ∈ A ] × B → pairOrNot A B
fromPair b (a , _) = inj₂ a
