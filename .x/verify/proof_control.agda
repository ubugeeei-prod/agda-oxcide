{-# OPTIONS --safe --without-K #-}

module proof_control where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc)

-- Each bit says whether a complete source line matches the requested
-- clause. An edit may proceed only when precisely one line matches.
data Result : Set where
  missing repeated : Result
  found : Nat → Result

prepend : Bool → Result → Result
prepend false missing = missing
prepend false repeated = repeated
prepend false (found n) = found (suc n)
prepend true missing = found zero
prepend true repeated = repeated
prepend true (found n) = repeated

locate : List Bool → Result
locate [] = missing
locate (b ∷ bs) = prepend b (locate bs)

data Absent : List Bool → Set where
  empty : Absent []
  skip : ∀ {bs} → Absent bs → Absent (false ∷ bs)

-- The index counts preceding lines. Diagnostics add one for display.
data Unique : Nat → List Bool → Set where
  here : ∀ {bs} → Absent bs → Unique zero (true ∷ bs)
  later : ∀ {n bs} → Unique n bs → Unique (suc n) (false ∷ bs)

absent : ∀ bs → locate bs ≡ missing → Absent bs
absent [] p = empty
absent (false ∷ bs) p with locate bs in tail
... | missing = skip (absent bs tail)
absent (true ∷ bs) p with locate bs
absent (true ∷ bs) () | missing
absent (true ∷ bs) () | repeated
absent (true ∷ bs) () | found n

sound : ∀ bs n → locate bs ≡ found n → Unique n bs
sound (true ∷ bs) n p with locate bs in tail
sound (true ∷ bs) .zero refl | missing = here (absent bs tail)
sound (false ∷ bs) n p with locate bs in tail
sound (false ∷ bs) .(suc m) refl | found m = later (sound bs m tail)

miss : ∀ {bs} → Absent bs → locate bs ≡ missing
miss empty = refl
miss (skip p) rewrite miss p = refl

complete : ∀ {bs n} → Unique n bs → locate bs ≡ found n
complete (here p) rewrite miss p = refl
complete (later p) rewrite complete p = refl
