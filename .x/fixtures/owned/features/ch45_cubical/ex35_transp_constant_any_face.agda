{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: accept
module ch45_cubical.ex35_transp_constant_any_face where

-- Along a constant line of a closed type, `transp` is the identity for
-- every formula, not only for `i1`, and on variables as well as on
-- values. The closed types are universes, datatypes and records without
-- parameters, and the builtin types.

open import Agda.Builtin.Bool
open import Agda.Builtin.Char
open import Agda.Builtin.Nat
open import Agda.Builtin.String
open import Agda.Builtin.Unit
open import Agda.Builtin.Word
open import ch45_cubical.ex01_path_basics

data Empty : Set where

record Fieldless : Set where

nat : (φ : I) (x : Nat) → transp (λ _ → Nat) φ x ≡ x
nat φ x = refl

bool : (φ : I) (x : Bool) → transp (λ _ → Bool) φ x ≡ x
bool φ x = refl

empty : (φ : I) (x : Empty) → transp (λ _ → Empty) φ x ≡ x
empty φ x = refl

unit : (φ : I) (x : ⊤) → transp (λ _ → ⊤) φ x ≡ x
unit φ x = refl

fieldless : (φ : I) (x : Fieldless) → transp (λ _ → Fieldless) φ x ≡ x
fieldless φ x = refl

char : (φ : I) (x : Char) → transp (λ _ → Char) φ x ≡ x
char φ x = refl

string : (φ : I) (x : String) → transp (λ _ → String) φ x ≡ x
string φ x = refl

word : (φ : I) (x : Word64) → transp (λ _ → Word64) φ x ≡ x
word φ x = refl

level : (φ : I) (x : Level) → transp (λ _ → Level) φ x ≡ x
level φ x = refl

set : (φ : I) (A : Set) → transp (λ _ → Set) φ A ≡ A
set φ A = refl

set₁ : (φ : I) (A : Set₁) → transp (λ _ → Set₁) φ A ≡ A
set₁ φ A = refl
