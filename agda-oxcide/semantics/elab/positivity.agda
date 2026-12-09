{-# OPTIONS --safe --without-K #-}

module positivity where

open import Agda.Builtin.Equality using (_≡_; refl)

-- How a datatype occurs in the type of a constructor field: not at all (∅),
-- only strictly positively (⊕), or in some other way (⊖). A definition is
-- accepted when every field is ∅ or ⊕.
data Occurrence : Set where
  ∅ ⊕ ⊖ : Occurrence

-- Occurrences in two parts of a type combine to the worse one.
infixl 6 _∨_

_∨_ : Occurrence → Occurrence → Occurrence
∅ ∨ o = o
⊕ ∨ ∅ = ⊕
⊕ ∨ ⊕ = ⊕
⊕ ∨ ⊖ = ⊖
⊖ ∨ o = ⊖

-- Under an argument position: a strictly positive position keeps the
-- occurrence, any other position turns it into ⊖.
infixl 7 _∙_

_∙_ : (position inner : Occurrence) → Occurrence
p ∙ ∅ = ∅
∅ ∙ ⊕ = ⊖
∅ ∙ ⊖ = ⊖
⊕ ∙ ⊕ = ⊕
⊕ ∙ ⊖ = ⊖
⊖ ∙ ⊕ = ⊖
⊖ ∙ ⊖ = ⊖

∨-identityˡ : ∀ o → ∅ ∨ o ≡ o
∨-identityˡ o = refl

∨-identityʳ : ∀ o → o ∨ ∅ ≡ o
∨-identityʳ ∅ = refl
∨-identityʳ ⊕ = refl
∨-identityʳ ⊖ = refl

∨-idem : ∀ o → o ∨ o ≡ o
∨-idem ∅ = refl
∨-idem ⊕ = refl
∨-idem ⊖ = refl

∨-comm : ∀ a b → a ∨ b ≡ b ∨ a
∨-comm ∅ ∅ = refl
∨-comm ∅ ⊕ = refl
∨-comm ∅ ⊖ = refl
∨-comm ⊕ ∅ = refl
∨-comm ⊕ ⊕ = refl
∨-comm ⊕ ⊖ = refl
∨-comm ⊖ ∅ = refl
∨-comm ⊖ ⊕ = refl
∨-comm ⊖ ⊖ = refl

∨-assoc : ∀ a b c → (a ∨ b) ∨ c ≡ a ∨ (b ∨ c)
∨-assoc ∅ b c = refl
∨-assoc ⊕ ∅ c = refl
∨-assoc ⊕ ⊕ ∅ = refl
∨-assoc ⊕ ⊕ ⊕ = refl
∨-assoc ⊕ ⊕ ⊖ = refl
∨-assoc ⊕ ⊖ c = refl
∨-assoc ⊖ b c = refl

-- One bad occurrence anywhere rejects the whole field.
⊖-absorbs : ∀ o → o ∨ ⊖ ≡ ⊖
⊖-absorbs ∅ = refl
⊖-absorbs ⊕ = refl
⊖-absorbs ⊖ = refl

-- An absent datatype stays absent under any position.
∙-absent : ∀ p → p ∙ ∅ ≡ ∅
∙-absent p = refl

-- Nesting inside a strictly positive parameter, such as List D, is harmless.
∙-positive : ∀ o → ⊕ ∙ o ≡ o
∙-positive ∅ = refl
∙-positive ⊕ = refl
∙-positive ⊖ = refl

-- Under any other position an occurrence is bad: (D → A) → D is rejected.
∙-negative : ∀ p → ⊖ ∙ ⊕ ≡ ⊖ ∨ p ∙ ∅
∙-negative p = refl

-- To the left of an arrow every occurrence is bad.
left-of-arrow : Occurrence → Occurrence
left-of-arrow o = ⊖ ∙ o

left-of-arrow-bad : ∀ o → left-of-arrow o ∨ o ≡ left-of-arrow o ∨ ⊖ ∙ o
left-of-arrow-bad ∅ = refl
left-of-arrow-bad ⊕ = refl
left-of-arrow-bad ⊖ = refl

-- A position that is not strictly positive never yields ⊕.
data ⊥ : Set where

never-positive : ∀ o → ⊖ ∙ o ≡ ⊕ → ⊥
never-positive ∅ ()
never-positive ⊕ ()
never-positive ⊖ ()

-- That strict positivity makes datatypes well-founded is the standard
-- metatheory of inductive types and is assumed, not proved here.
