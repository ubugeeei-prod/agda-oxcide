{-# OPTIONS --safe --without-K #-}

module document_imports where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat)

-- A source is represented by its identity. An explicit refusal terminates
-- the ordered search. A missing candidate gives the next root a chance.
data Read : Set where
  missing refused : Read
  loaded : Nat → Read

read : Maybe Nat → Read → Read
read (just snapshot) disk = loaded snapshot
read nothing disk = disk

resolve : List Read → Read
resolve [] = missing
resolve (missing ∷ rest) = resolve rest
resolve (refused ∷ rest) = refused
resolve (loaded snapshot ∷ rest) = loaded snapshot

overlay-wins : ∀ snapshot disk rest →
  resolve (read (just snapshot) disk ∷ rest) ≡ loaded snapshot
overlay-wins snapshot disk rest = refl

closed-reads-disk : ∀ disk rest →
  resolve (read nothing disk ∷ rest) ≡ resolve (disk ∷ rest)
closed-reads-disk disk rest = refl

only-missing-continues : ∀ rest → resolve (missing ∷ rest) ≡ resolve rest
only-missing-continues rest = refl

refusal-stops : ∀ rest → resolve (refused ∷ rest) ≡ refused
refusal-stops rest = refl

-- The disk event is relevant only to a recorded dependency with no overlay.
refresh : Maybe Nat → Bool → Bool
refresh (just _) _ = false
refresh nothing affected = affected

open-file-ignores-disk-event : ∀ snapshot affected →
  refresh (just snapshot) affected ≡ false
open-file-ignores-disk-event snapshot affected = refl

closed-dependency-refreshes : refresh nothing true ≡ true
closed-dependency-refreshes = refl

unrelated-file-ignored : refresh nothing false ≡ false
unrelated-file-ignored = refl
