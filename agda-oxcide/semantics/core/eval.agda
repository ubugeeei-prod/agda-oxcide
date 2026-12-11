{-# OPTIONS --safe --without-K #-}

module eval where

open import Agda.Builtin.Nat using (zero; suc; _+_; _-_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Char using (Char; primCharToNat)
open import Agda.Builtin.Char.Properties using (primCharToNatInjective)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.String using (String; primStringToList; primStringFromList)
open import Agda.Builtin.String.Properties
  using (primStringToListInjective; primStringFromListInjective)
open import Agda.Builtin.Strict using (primForce; primForceLemma)
open import Agda.Builtin.Word using (Word64; primWord64FromNat; primWord64ToNat)
open import Agda.Builtin.Word.Properties using (primWord64ToNatInjective)

-- A numeral has a ready head. A variable needs the propositional witness.
strict-ready : ∀ (f : ℕ → ℕ) → primForce 2 f ≡ f 2
strict-ready f = refl

strict-witness : ∀ (x : ℕ) (f : ℕ → ℕ) → primForce x f ≡ f x
strict-witness x f = primForceLemma x f

word-zero : primWord64ToNat (primWord64FromNat 0) ≡ 0
word-zero = refl

word-low-boundary : primWord64ToNat (primWord64FromNat 4294967295) ≡ 4294967295
word-low-boundary = refl

word-high-boundary : primWord64ToNat (primWord64FromNat 4294967296) ≡ 4294967296
word-high-boundary = refl

word-largest-nat : primWord64ToNat (primWord64FromNat 4611686018427387903) ≡ 4611686018427387903
word-largest-nat = refl

word-injective-refl : ∀ (word : Word64) →
  primWord64ToNatInjective word word refl ≡ refl
word-injective-refl word = refl

char-code : primCharToNat 'λ' ≡ 955
char-code = refl

char-injective-refl : ∀ (char : Char) →
  primCharToNatInjective char char refl ≡ refl
char-injective-refl char = refl

string-to-list-injective-refl : ∀ (text : String) →
  primStringToListInjective text text refl ≡ refl
string-to-list-injective-refl text = refl

string-from-list-injective-refl : ∀ (chars : List Char) →
  primStringFromListInjective chars chars refl ≡ refl
string-from-list-injective-refl chars = refl

string-list-round-trip : primStringFromList (primStringToList "λ😀") ≡ "λ😀"
string-list-round-trip = refl

list-string-round-trip : primStringToList (primStringFromList ('λ' ∷ [])) ≡ ('λ' ∷ [])
list-string-round-trip = refl

-- Terms name a variable by its distance from the innermost binder (an index);
-- values name it by its distance from the outermost (a level). With n
-- variables in scope the two are related by ⌊ n , x ⌋ = n ∸ suc x.

⌊_,_⌋ : (n x : ℕ) → ℕ
⌊ n , x ⌋ = n - suc x

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl

+-∸-cancelˡ : ∀ m n → (m + n) - m ≡ n
+-∸-cancelˡ zero n = refl
+-∸-cancelˡ (suc m) n = +-∸-cancelˡ m n

+-zero : ∀ m → m + 0 ≡ m
+-zero zero = refl
+-zero (suc m) rewrite +-zero m = refl

+-∸-cancelʳ : ∀ m n → (m + n) - n ≡ m
+-∸-cancelʳ m zero rewrite +-zero m = refl
+-∸-cancelʳ m (suc n) rewrite +-suc m n = +-∸-cancelʳ m n

-- A scope of l + suc k variables has l variables outside the one at level l
-- and k inside it.

-- The variable at level l has index k …
level⇒index : ∀ l k → ⌊ l + suc k , l ⌋ ≡ k
level⇒index zero k = refl
level⇒index (suc l) k = level⇒index l k

-- … and the variable at index k has level l, so quoting a value and
-- evaluating the result name the same variable.
index⇒level : ∀ l k → ⌊ l + suc k , k ⌋ ≡ l
index⇒level l k rewrite +-suc l k = +-∸-cancelʳ l k

-- The conversion is an involution on variables in scope.
⌊⌋-involutive : ∀ l k → ⌊ l + suc k , ⌊ l + suc k , l ⌋ ⌋ ≡ l
⌊⌋-involutive l k rewrite level⇒index l k = index⇒level l k

-- The innermost variable has index 0 and the highest level.
innermost : ∀ n → ⌊ suc n , n ⌋ ≡ 0
innermost zero = refl
innermost (suc n) = innermost n

-- Entering a binder shifts every existing index by one and leaves every
-- level unchanged, which is why values need no shifting.
under-binder : ∀ l k → ⌊ suc (l + suc k) , l ⌋ ≡ suc ⌊ l + suc k , l ⌋
under-binder l k rewrite level⇒index l k | +-suc l k = shifted l k
  where
  shifted : ∀ l k → suc (l + k) - l ≡ suc k
  shifted zero k = refl
  shifted (suc l) k = shifted l k

-- This is the arithmetic of variables only. Closures, case trees, and the
-- level normal form are covered by the executable cases and by core.agda.

module Levels where
  open import Agda.Primitive using (Level; lsuc; _⊔_)

  -- Adding an independent atom to a maximum keeps the meaning of its tail.
  independent : ∀ {a b c : Level} →
    Set (a ⊔ (b ⊔ c)) → Set ((a ⊔ b) ⊔ c)
  independent A = A

  -- Repeated atoms still contribute the largest offset.
  repeated : ∀ {a b : Level} →
    Set (a ⊔ (b ⊔ lsuc a)) → Set (lsuc a ⊔ b)
  repeated A = A
