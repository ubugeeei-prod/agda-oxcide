{-# OPTIONS --safe --without-K #-}

module rename where

open import Agda.Builtin.Nat using (zero; suc; _==_; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A metavariable applied to distinct variables, ?m x₀ … xₙ = t, is solved by
-- renaming t: each variable of the spine becomes the parameter at its
-- position. The spine is a list of variables; inverting it finds positions.

infix 5 _⟨_⟩

_⟨_⟩ : List ℕ → ℕ → Maybe ℕ
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

map : (ℕ → ℕ) → Maybe ℕ → Maybe ℕ
map f nothing = nothing
map f (just x) = just (f x)

-- The position of a variable in the spine.
invert : List ℕ → ℕ → Maybe ℕ
invert [] x = nothing
invert (y ∷ ys) x with x == y
... | true = just 0
... | false = map suc (invert ys x)

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound (suc m) (suc n) p rewrite ==-sound m n p = refl

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- The renaming is sound: the spine holds the variable at the position found,
-- so instantiating the solution's parameters with the spine restores t.
invert-sound : ∀ σ x i → invert σ x ≡ just i → σ ⟨ i ⟩ ≡ just x
invert-sound (y ∷ ys) x i p with x == y in eq
invert-sound (y ∷ ys) x .0 refl | true rewrite ==-sound x y eq = refl
invert-sound (y ∷ ys) x i p | false with invert ys x in found
invert-sound (y ∷ ys) x .(suc j) refl | false | just j = invert-sound ys x j found

-- A variable that is not in the spine has no position: the equation mentions
-- a variable outside the metavariable's scope and is not solved this way.
escapes : ∀ x → invert [] x ≡ nothing
escapes x = refl

-- The first variable of a spine is at position 0.
invert-head : ∀ x σ → invert (x ∷ σ) x ≡ just 0
invert-head x σ rewrite ==-refl x = refl

-- A variable further down the spine is one position further.
invert-tail : ∀ x y σ → (x == y) ≡ false → invert (y ∷ σ) x ≡ map suc (invert σ x)
invert-tail x y σ p rewrite p = refl

-- Distinctness of the spine and the occurs check are covered by the
-- executable cases; this proves only that a found position is right.

-- A full context is newest first. Recognizing this spine permits constant
-- time variable lookup while retaining the ordinary scope and occurs checks.
descending : ℕ → List ℕ
descending zero = []
descending (suc size) = size ∷ descending size

and : Bool → Bool → Bool
and true right = right
and false right = false

full : ℕ → List ℕ → Bool
full zero [] = true
full (suc size) (x ∷ rest) = and (x == size) (full size rest)
full _ _ = false

and-left : ∀ left right → and left right ≡ true → left ≡ true
and-left true right p = refl

and-right : ∀ left right → and left right ≡ true → right ≡ true
and-right true right p = p

full-exact : ∀ size variables → full size variables ≡ true → variables ≡ descending size
full-exact zero [] p = refl
full-exact (suc size) (x ∷ rest) p with x == size in eq
... | true rewrite ==-sound x size eq | full-exact size rest p = refl

full-complete : ∀ size → full size (descending size) ≡ true
full-complete zero = refl
full-complete (suc size) rewrite ==-refl size | full-complete size = refl

-- A projection of a variable is an argument too, kept under a key of its
-- own: the field's number plus a base times the variable's. The base is 4096
-- in the implementation, and a field beyond it is not taken for an argument.
-- For fields below the base, different projections have different keys.
-- The implementation negates the key, which keeps it apart from the keys of
-- variables; that is not modeled.

data ⊥ : Set where

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

infix 4 _<_

data _<_ : ℕ → ℕ → Set where
  z<s : ∀ {n} → zero < suc n
  s<s : ∀ {m n} → m < n → suc m < suc n

key : ℕ → ℕ → ℕ → ℕ
key b v f = f + v * b

cong : ∀ {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

+-zero : ∀ n → n + zero ≡ n
+-zero zero = refl
+-zero (suc n) = cong suc (+-zero n)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-comm : ∀ m n → m + n ≡ n + m
+-comm zero n = sym (+-zero n)
+-comm (suc m) n = trans (cong suc (+-comm m n)) (sym (+-suc n m))

-- a + (b + c) is b + (a + c): the base can be brought to the front.
+-swap : ∀ a b c → a + (b + c) ≡ b + (a + c)
+-swap zero b c = refl
+-swap (suc a) b c = trans (cong suc (+-swap a b c)) (sym (+-suc b (a + c)))

suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
suc-injective refl = refl

+-cancelˡ : ∀ b x y → b + x ≡ b + y → x ≡ y
+-cancelˡ zero x y p = p
+-cancelˡ (suc b) x y p = +-cancelˡ b x y (suc-injective p)

+-cancelʳ : ∀ b x y → x + b ≡ y + b → x ≡ y
+-cancelʳ b x y p =
  +-cancelˡ b x y (trans (+-comm b x) (trans p (+-comm y b)))

-- A number below the base is not the base plus something.
below : ∀ {f b} k → f < b → f ≡ b + k → ⊥
below k (s<s p) q = below k p (suc-injective q)

-- Projections of different variables have different keys,
key-variable : ∀ b v v′ f f′ → f < b → f′ < b →
  key b v f ≡ key b v′ f′ → v ≡ v′
key-variable b zero zero f f′ p p′ q = refl
key-variable b zero (suc v′) f f′ p p′ q =
  ⊥-elim (below (f′ + v′ * b) p
    (trans (sym (+-zero f)) (trans q (+-swap f′ b (v′ * b)))))
key-variable b (suc v) zero f f′ p p′ q =
  ⊥-elim (below (f + v * b) p′
    (trans (sym (+-zero f′)) (trans (sym q) (+-swap f b (v * b)))))
key-variable b (suc v) (suc v′) f f′ p p′ q =
  cong suc (key-variable b v v′ f f′ p p′
    (+-cancelˡ b (f + v * b) (f′ + v′ * b)
      (trans (sym (+-swap f b (v * b))) (trans q (+-swap f′ b (v′ * b))))))

-- and so have different projections of one variable.
key-field : ∀ b v f f′ → key b v f ≡ key b v f′ → f ≡ f′
key-field b v f f′ q = +-cancelʳ (v * b) f f′ q
