{-# OPTIONS --safe --without-K #-}

module bitset where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)

private
  variable
    n : Nat

-- The capacity determines the available positions. The model represents each
-- logical lane directly. Native tests exercise the word masks and byte offsets.
data Index : Nat → Set where
  first : Index (suc n)
  next : Index n → Index (suc n)

data Bits : Nat → Set where
  empty : Bits zero
  _∷_ : Bool → Bits n → Bits (suc n)

contains : Index n → Bits n → Bool
contains first (b ∷ _) = b
contains (next i) (_ ∷ bs) = contains i bs

write : Index n → Bool → Bits n → Bits n
write first v (_ ∷ bs) = v ∷ bs
write (next i) v (b ∷ bs) = b ∷ write i v bs

insert : Index n → Bits n → Bits n
insert i = write i true

record Removal (size : Nat) : Set where
  constructor removed
  field
    wasPresent : Bool
    remaining : Bits size

remove : Index n → Bits n → Removal n
remove i bs = removed (contains i bs) (write i false bs)

clear : ∀ n → Bits n
clear zero = empty
clear (suc n) = false ∷ clear n

isEmpty : Bits n → Bool
isEmpty empty = true
isEmpty (true ∷ _) = false
isEmpty (false ∷ bs) = isEmpty bs

checkedIndex : ∀ n → Nat → Maybe (Index n)
checkedIndex zero _ = nothing
checkedIndex (suc n) zero = just first
checkedIndex (suc n) (suc k) with checkedIndex n k
... | nothing = nothing
... | just i = just (next i)

outside-capacity : ∀ n extra → checkedIndex n (n + extra) ≡ nothing
outside-capacity zero _ = refl
outside-capacity (suc n) extra rewrite outside-capacity n extra = refl

write-at-index : ∀ (i : Index n) v bs → contains i (write i v bs) ≡ v
write-at-index first v (b ∷ bs) = refl
write-at-index (next i) v (b ∷ bs) = write-at-index i v bs

-- A write leaves the membership of every distinct index intact.
data Distinct : {size : Nat} → Index size → Index size → Set where
  before : ∀ {j : Index n} → Distinct first (next j)
  after : ∀ {i : Index n} → Distinct (next i) first
  deeper : ∀ {i j : Index n} → Distinct i j → Distinct (next i) (next j)

write-at-other : ∀ {i j : Index n} → Distinct i j → ∀ v bs →
  contains j (write i v bs) ≡ contains j bs
write-at-other before v (b ∷ bs) = refl
write-at-other after v (b ∷ bs) = refl
write-at-other (deeper d) v (b ∷ bs) = write-at-other d v bs

insert-present : ∀ (i : Index n) bs → contains i (insert i bs) ≡ true
insert-present i bs = write-at-index i true bs

remove-absent : ∀ (i : Index n) bs →
  contains i (Removal.remaining (remove i bs)) ≡ false
remove-absent i bs = write-at-index i false bs

remove-reports-previous : ∀ (i : Index n) bs →
  Removal.wasPresent (remove i bs) ≡ contains i bs
remove-reports-previous i bs = refl

clear-absent : ∀ (i : Index n) → contains i (clear n) ≡ false
clear-absent first = refl
clear-absent (next i) = clear-absent i

clear-empty : ∀ n → isEmpty (clear n) ≡ true
clear-empty zero = refl
clear-empty (suc n) = clear-empty n

empty-absent : ∀ (i : Index n) bs → isEmpty bs ≡ true → contains i bs ≡ false
empty-absent first (true ∷ _) ()
empty-absent first (false ∷ _) p = refl
empty-absent (next i) (true ∷ _) ()
empty-absent (next i) (false ∷ bs) p = empty-absent i bs p
