{-# OPTIONS --safe --without-K #-}

module mirror where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (zero; suc; _==_; _<_; _-_) renaming (Nat to ℕ)

infixr 6 _∧_
infix 4 _≤_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

cong : ∀ {A B : Set} (f : A → B) {a b} → a ≡ b → f a ≡ f b
cong f refl = refl

-- A rewritten region covers the offsets from its start up to its stop.
data Region : Set where
  region : (start stop : ℕ) → Region

width : Region → ℕ
width (region start stop) = stop - start

covers : ℕ → Region → Bool
covers p (region start stop) = (start < suc p) ∧ (p < stop)

-- The region blamed for an error is the narrowest one around its position.
pick : Bool → Region → Region → Region
pick true r best = r
pick false r best = best

choose : Bool → Region → Maybe Region → Maybe Region
choose false r best = best
choose true r nothing = just r
choose true r (just best) = just (pick (width r < width best) r best)

innermost : ℕ → List Region → Maybe Region → Maybe Region
innermost p [] best = best
innermost p (r ∷ rs) best = innermost p rs (choose (covers p r) r best)

data Covered (p : ℕ) : Maybe Region → Set where
  unset : Covered p nothing
  set : ∀ {r} → covers p r ≡ true → Covered p (just r)

pick-covered : ∀ {p} c r best → covers p r ≡ true → covers p best ≡ true → covers p (pick c r best) ≡ true
pick-covered true r best inside around = inside
pick-covered false r best inside around = around

choose-covered : ∀ {p} b r best → (b ≡ true → covers p r ≡ true) → Covered p best → Covered p (choose b r best)
choose-covered false r best inside kept = kept
choose-covered true r nothing inside unset = set (inside refl)
choose-covered true r (just best) inside (set around) =
  set (pick-covered (width r < width best) r best (inside refl) around)

-- A region that is blamed contains the position of the error.
innermost-covered : ∀ p rs best → Covered p best → Covered p (innermost p rs best)
innermost-covered p [] best kept = kept
innermost-covered p (r ∷ rs) best kept =
  innermost-covered p rs (choose (covers p r) r best)
    (choose-covered (covers p r) r best (λ inside → inside) kept)

data Found : Maybe Region → Set where
  found : ∀ {r} → Found (just r)

data Around (p : ℕ) : List Region → Set where
  here : ∀ {r rs} → covers p r ≡ true → Around p (r ∷ rs)
  there : ∀ {r rs} → Around p rs → Around p (r ∷ rs)

choose-keeps : ∀ b r best → Found best → Found (choose b r best)
choose-keeps false r (just best) found = found
choose-keeps true r (just best) found = found

choose-finds : ∀ b r best → b ≡ true → Found (choose b r best)
choose-finds true r nothing refl = found
choose-finds true r (just best) refl = found

innermost-keeps : ∀ p rs best → Found best → Found (innermost p rs best)
innermost-keeps p [] best kept = kept
innermost-keeps p (r ∷ rs) best kept =
  innermost-keeps p rs (choose (covers p r) r best) (choose-keeps (covers p r) r best kept)

-- An error inside some region is always blamed on one.
innermost-finds : ∀ p rs best → Around p rs → Found (innermost p rs best)
innermost-finds p (r ∷ rs) best (here inside) =
  innermost-keeps p rs (choose (covers p r) r best) (choose-finds (covers p r) r best inside)
innermost-finds p (r ∷ rs) best (there later) =
  innermost-finds p rs (choose (covers p r) r best) later

-- Every failed build skips a region, and the count of regions is the budget:
-- a build that would fail f times runs at most once more than the budget.
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {m} → zero ≤ m
  s≤s : ∀ {k m} → k ≤ m → suc k ≤ suc m

builds : (budget failures : ℕ) → ℕ
builds budget zero = suc zero
builds zero (suc failures) = suc zero
builds (suc budget) (suc failures) = suc (builds budget failures)

builds-bounded : ∀ budget failures → builds budget failures ≤ suc budget
builds-bounded budget zero = s≤s z≤n
builds-bounded zero (suc failures) = s≤s z≤n
builds-bounded (suc budget) (suc failures) = s≤s (builds-bounded budget failures)

-- A file is written only when its text differs, so an unchanged source does
-- not make the mirror rebuild.
data Placed : Set where
  placed : (content : ℕ) (wrote : Bool) → Placed

content : Placed → ℕ
content (placed text _) = text

wrote : Placed → Bool
wrote (placed _ flag) = flag

settle : Bool → ℕ → ℕ → Placed
settle true old text = placed old false
settle false old text = placed text true

place : Maybe ℕ → ℕ → Placed
place nothing text = placed text true
place (just old) text = settle (old == text) old text

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero same = refl
==-sound (suc m) (suc n) same = cong suc (==-sound m n same)

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

settle-content : ∀ b old text → (b ≡ true → old ≡ text) → content (settle b old text) ≡ text
settle-content true old text same = same refl
settle-content false old text same = refl

place-content : ∀ before text → content (place before text) ≡ text
place-content nothing text = refl
place-content (just old) text = settle-content (old == text) old text (==-sound old text)

settle-quiet : ∀ b text → b ≡ true → wrote (settle b text text) ≡ false
settle-quiet true text refl = refl

-- Placing the text that is already there writes nothing.
place-again : ∀ text → wrote (place (just text) text) ≡ false
place-again text = settle-quiet (text == text) text (==-refl text)
