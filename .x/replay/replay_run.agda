{-# OPTIONS --safe --without-K #-}

-- A specification of how the replay judges a generated case and when it
-- fails. It is a proof about this model, not about replay_run.ml: the native
-- tests check the executable on cases of every outcome.
module replay_run where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)

infixr 4 _,_
infixr 2 _×_

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl same = same

-- agx decides every case. Agda may stop without a decision: it crashed, was
-- stopped, or ran out of time.
data Decision : Set where
  accept reject : Decision

data AgdaVerdict : Set where
  decided : Decision → AgdaVerdict
  unknown : AgdaVerdict

data Outcome : Set where
  agree wrong-acceptance refusal undecided : Outcome

classify : Decision → AgdaVerdict → Outcome
classify accept (decided accept) = agree
classify reject (decided reject) = agree
classify accept (decided reject) = wrong-acceptance
classify reject (decided accept) = refusal
classify _ unknown = undecided

-- The sides agree exactly when Agda decided the same way.
agree-same : ∀ d → classify d (decided d) ≡ agree
agree-same accept = refl
agree-same reject = refl

agree-only-same : ∀ d v → classify d v ≡ agree → v ≡ decided d
agree-only-same accept (decided accept) refl = refl
agree-only-same reject (decided reject) refl = refl

-- A wrong acceptance is exactly agx accepting what Agda rejected, and a
-- refusal exactly agx rejecting what Agda accepted.
wrong-only :
  ∀ d v → classify d v ≡ wrong-acceptance → (d ≡ accept) × (v ≡ decided reject)
wrong-only accept (decided reject) refl = refl , refl
wrong-only reject (decided accept) ()
wrong-only reject (decided reject) ()
wrong-only reject unknown ()

refusal-only :
  ∀ d v → classify d v ≡ refusal → (d ≡ reject) × (v ≡ decided accept)
refusal-only reject (decided accept) refl = refl , refl
refusal-only accept (decided accept) ()
refusal-only accept (decided reject) ()
refusal-only accept unknown ()

-- An unknown Agda verdict never counts as agreement or as a disagreement.
undecided-only : ∀ d v → classify d v ≡ undecided → v ≡ unknown
undecided-only accept unknown refl = refl
undecided-only reject unknown refl = refl
undecided-only accept (decided accept) ()
undecided-only accept (decided reject) ()
undecided-only reject (decided accept) ()
undecided-only reject (decided reject) ()

-- The summary counts each outcome among the judged cases.
_==_ : Outcome → Outcome → Bool
agree == agree = true
wrong-acceptance == wrong-acceptance = true
refusal == refusal = true
undecided == undecided = true
_ == _ = false

count : Outcome → List Outcome → Nat
count o [] = zero
count o (x ∷ xs) with o == x
... | true = suc (count o xs)
... | false = count o xs

length : List Outcome → Nat
length [] = zero
length (_ ∷ xs) = suc (length xs)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

total : List Outcome → Nat
total os =
  count agree os + (count wrong-acceptance os + (count refusal os
    + count undecided os))

-- The four counts partition the cases: every case is counted exactly once.
partition : ∀ os → total os ≡ length os
partition [] = refl
partition (agree ∷ os) = cong suc (partition os)
partition (wrong-acceptance ∷ os) =
  trans (+-suc (count agree os) _) (cong suc (partition os))
partition (refusal ∷ os) =
  trans
    (cong (count agree os +_) (+-suc (count wrong-acceptance os) _))
    (trans (+-suc (count agree os) _) (cong suc (partition os)))
partition (undecided ∷ os) =
  trans
    (cong (count agree os +_)
      (trans
        (cong (count wrong-acceptance os +_) (+-suc (count refusal os) _))
        (+-suc (count wrong-acceptance os) _)))
    (trans (+-suc (count agree os) _) (cong suc (partition os)))

-- The replay fails exactly when some case is a wrong acceptance.
data _∈_ (o : Outcome) : List Outcome → Set where
  here : ∀ {xs} → o ∈ (o ∷ xs)
  there : ∀ {x xs} → o ∈ xs → o ∈ (x ∷ xs)

positive : Nat → Bool
positive zero = false
positive (suc _) = true

fails : List Outcome → Bool
fails os = positive (count wrong-acceptance os)

fails-on-wrong : ∀ os → wrong-acceptance ∈ os → fails os ≡ true
fails-on-wrong (_ ∷ os) here = refl
fails-on-wrong (agree ∷ os) (there w) = fails-on-wrong os w
fails-on-wrong (wrong-acceptance ∷ os) (there w) = refl
fails-on-wrong (refusal ∷ os) (there w) = fails-on-wrong os w
fails-on-wrong (undecided ∷ os) (there w) = fails-on-wrong os w

fails-only-on-wrong : ∀ os → fails os ≡ true → wrong-acceptance ∈ os
fails-only-on-wrong (agree ∷ os) f = there (fails-only-on-wrong os f)
fails-only-on-wrong (wrong-acceptance ∷ os) f = here
fails-only-on-wrong (refusal ∷ os) f = there (fails-only-on-wrong os f)
fails-only-on-wrong (undecided ∷ os) f = there (fails-only-on-wrong os f)
