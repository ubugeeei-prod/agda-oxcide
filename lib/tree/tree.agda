{-# OPTIONS --safe --without-K #-}

module tree where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A green node is a token that owns a non-empty run of source bytes, or an
-- inner node with any number of children. It stores its width but no
-- position. A red view adds the position: the offset of a child is the
-- offset of its parent plus the widths of the children before it.

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {x y u v} →
  x ≡ y → u ≡ v → f x u ≡ f y v
cong₂ f refl refl = refl

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

++-assoc : ∀ {A : Set} (xs ys zs : List A) →
  (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
++-assoc [] ys zs = refl
++-assoc (x ∷ xs) ys zs = cong (λ r → x ∷ r) (++-assoc xs ys zs)

++-identityʳ : ∀ {A : Set} (xs : List A) → xs ++ [] ≡ xs
++-identityʳ [] = refl
++-identityʳ (x ∷ xs) = cong (λ r → x ∷ r) (++-identityʳ xs)

length : ∀ {A : Set} → List A → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

length-++ : ∀ {A : Set} (xs ys : List A) →
  length (xs ++ ys) ≡ length xs + length ys
length-++ [] ys = refl
length-++ (x ∷ xs) ys = cong suc (length-++ xs ys)

drop : ∀ {A : Set} → ℕ → List A → List A
drop zero xs = xs
drop (suc n) [] = []
drop (suc n) (x ∷ xs) = drop n xs

drop-length-++ : ∀ {A : Set} (xs ys : List A) →
  drop (length xs) (xs ++ ys) ≡ ys
drop-length-++ [] ys = refl
drop-length-++ (x ∷ xs) ys = drop-length-++ xs ys

concat : ∀ {A : Set} → List (List A) → List A
concat [] = []
concat (xs ∷ xss) = xs ++ concat xss

------------------------------------------------------------------------
-- Green nodes

data Green : Set where
  token : (b : ℕ) (bs : List ℕ) → Green
  node : List Green → Green

-- The source text a node stands for, and the width it caches.
mutual
  text : Green → List ℕ
  text (token b bs) = b ∷ bs
  text (node gs) = texts gs

  texts : List Green → List ℕ
  texts [] = []
  texts (g ∷ gs) = text g ++ texts gs

mutual
  width : Green → ℕ
  width (token b bs) = suc (length bs)
  width (node gs) = widths gs

  widths : List Green → ℕ
  widths [] = zero
  widths (g ∷ gs) = width g + widths gs

-- Widths add up: the cached width is the length of the text.
mutual
  length-text : ∀ g → length (text g) ≡ width g
  length-text (token b bs) = refl
  length-text (node gs) = length-texts gs

  length-texts : ∀ gs → length (texts gs) ≡ widths gs
  length-texts [] = refl
  length-texts (g ∷ gs) =
    trans (length-++ (text g) (texts gs))
      (cong₂ _+_ (length-text g) (length-texts gs))

------------------------------------------------------------------------
-- Reconstruction

-- Output visits the tokens in order with an explicit continuation instead
-- of concatenating at every node: leaves g k is the tokens of g before k.
mutual
  leaves : Green → List (List ℕ) → List (List ℕ)
  leaves (token b bs) k = (b ∷ bs) ∷ k
  leaves (node gs) k = leaves* gs k

  leaves* : List Green → List (List ℕ) → List (List ℕ)
  leaves* [] k = k
  leaves* (g ∷ gs) k = leaves g (leaves* gs k)

-- The tokens in order spell the text: nothing is lost between nodes.
mutual
  concat-leaves : ∀ g k → concat (leaves g k) ≡ text g ++ concat k
  concat-leaves (token b bs) k = refl
  concat-leaves (node gs) k = concat-leaves* gs k

  concat-leaves* : ∀ gs k → concat (leaves* gs k) ≡ texts gs ++ concat k
  concat-leaves* [] k = refl
  concat-leaves* (g ∷ gs) k =
    trans
      (trans (concat-leaves g (leaves* gs k))
        (cong (λ r → text g ++ r) (concat-leaves* gs k)))
      (sym (++-assoc (text g) (texts gs) (concat k)))

lossless : ∀ g → concat (leaves g []) ≡ text g
lossless g = trans (concat-leaves g []) (++-identityʳ (text g))

------------------------------------------------------------------------
-- Red offsets

texts-++ : ∀ gs hs → texts (gs ++ hs) ≡ texts gs ++ texts hs
texts-++ [] hs = refl
texts-++ (g ∷ gs) hs =
  trans (cong (λ r → text g ++ r) (texts-++ gs hs))
    (sym (++-assoc (text g) (texts gs) (texts hs)))

-- A child preceded by the siblings pre starts widths pre bytes into its
-- parent: dropping that many bytes of the parent's text leaves the child's
-- text followed by that of the later siblings. This is the offset a red
-- view adds, and the start the parent caches for byte lookup.
child-offset : ∀ pre g post →
  drop (widths pre) (texts (pre ++ g ∷ post)) ≡ text g ++ texts post
child-offset pre g post =
  trans (cong₂ drop (sym (length-texts pre)) (texts-++ pre (g ∷ post)))
    (drop-length-++ (texts pre) (text g ++ texts post))

-- An empty node, as error recovery inserts, is invisible in the text and
-- shifts no later sibling.
empty-node-text : ∀ pre post →
  texts (pre ++ node [] ∷ post) ≡ texts (pre ++ post)
empty-node-text pre post =
  trans (texts-++ pre (node [] ∷ post)) (sym (texts-++ pre post))

empty-node-width : ∀ pre post →
  widths (pre ++ node [] ∷ post) ≡ widths (pre ++ post)
empty-node-width [] post = refl
empty-node-width (g ∷ pre) post =
  cong (λ w → width g + w) (empty-node-width pre post)

------------------------------------------------------------------------
-- Queries

-- Every node, parents before children and siblings left to right.
mutual
  preorder : Green → List Green
  preorder (token b bs) = token b bs ∷ []
  preorder (node gs) = node gs ∷ preorders gs

  preorders : List Green → List Green
  preorders [] = []
  preorders (g ∷ gs) = preorder g ++ preorders gs

find : (Green → Bool) → List Green → Maybe Green
find p [] = nothing
find p (g ∷ gs) with p g
... | true = just g
... | false = find p gs

-- The first node in preorder that satisfies a predicate.
query : (Green → Bool) → Green → Maybe Green
query p g = find p (preorder g)

-- A search that succeeds returns a node the predicate holds for.
find-sound : ∀ p gs {g} → find p gs ≡ just g → p g ≡ true
find-sound p (h ∷ gs) q with p h in holds
find-sound p (h ∷ gs) refl | true = holds
find-sound p (h ∷ gs) q | false = find-sound p gs q

query-sound : ∀ p root {g} → query p root ≡ just g → p g ≡ true
query-sound p root = find-sound p (preorder root)

-- Children are a list here and an array with cached starts in the
-- implementation. Hash consing, node identity, the explicit traversal
-- stack, binary search for a byte, and the bound on interned nodes are not
-- modelled. This is not a refinement proof of the OxCaml code.
