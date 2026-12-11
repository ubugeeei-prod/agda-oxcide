-- Pinned Agda 2.8.0 rejects this module with [Syntax.WrongContentBlock].

module hidden_token where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

module Inner where
  data Token : Set where
    private
      mint : Token

forge : Inner.Token
forge = Inner.mint
