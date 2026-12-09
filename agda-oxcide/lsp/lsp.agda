{-# OPTIONS --safe --without-K #-}

module lsp where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A session moves through four phases. The exit code tells the client whether
-- it shut the server down first.

data Phase : Set where
  created running shutdown : Phase
  exited : (code : ℕ) → Phase

-- What matters about a message: the initialize request, the shutdown request,
-- the exit notification, or anything else.
data Message : Set where
  initialize shut exit other : Message

step : Phase → Message → Phase
step (exited code) m = exited code
step shutdown exit = exited 0
step created exit = exited 1
step running exit = exited 1
step created initialize = running
step created shut = created
step created other = created
step running shut = shutdown
step running initialize = running
step running other = running
step shutdown initialize = shutdown
step shutdown shut = shutdown
step shutdown other = shutdown

run : Phase → List Message → Phase
run p [] = p
run p (m ∷ ms) = run (step p m) ms

infixr 1 _⊎_

data _⊎_ (A B : Set) : Set where
  inj₁ : A → A ⊎ B
  inj₂ : B → A ⊎ B

------------------------------------------------------------------------
-- Exit

-- After exit nothing is processed.
exited-absorbs : ∀ code ms → run (exited code) ms ≡ exited code
exited-absorbs code [] = refl
exited-absorbs code (m ∷ ms) = exited-absorbs code ms

-- The session exits with 0 only from the shutdown phase.
clean-exit : ∀ p m → step p m ≡ exited 0 → (p ≡ shutdown) ⊎ (p ≡ exited 0)
clean-exit (exited .0) m refl = inj₂ refl
clean-exit shutdown m q = inj₁ refl
clean-exit created exit ()
clean-exit created initialize ()
clean-exit created shut ()
clean-exit created other ()
clean-exit running exit ()
clean-exit running initialize ()
clean-exit running shut ()
clean-exit running other ()

-- The exit code of a session is 0 or 1.
data Code : ℕ → Set where
  clean : Code 0
  abrupt : Code 1

data Coded : Phase → Set where
  open-created : Coded created
  open-running : Coded running
  open-shutdown : Coded shutdown
  closed : ∀ {code} → Code code → Coded (exited code)

step-coded : ∀ {p} m → Coded p → Coded (step p m)
step-coded m (closed code) = closed code
step-coded exit open-shutdown = closed clean
step-coded exit open-created = closed abrupt
step-coded exit open-running = closed abrupt
step-coded initialize open-created = open-running
step-coded shut open-created = open-created
step-coded other open-created = open-created
step-coded shut open-running = open-shutdown
step-coded initialize open-running = open-running
step-coded other open-running = open-running
step-coded initialize open-shutdown = open-shutdown
step-coded shut open-shutdown = open-shutdown
step-coded other open-shutdown = open-shutdown

run-coded : ∀ {p} ms → Coded p → Coded (run p ms)
run-coded [] c = c
run-coded (m ∷ ms) c = run-coded ms (step-coded m c)

exit-code : ∀ ms code → run created ms ≡ exited code → Code code
exit-code ms code q with run created ms | run-coded {created} ms open-created
exit-code ms code refl | .(exited code) | closed c = c

------------------------------------------------------------------------
-- Order of the phases

-- Before initialize, no other message starts the session.
uninitialized : ∀ m → step created m ≡ running → m ≡ initialize
uninitialized initialize q = refl

-- Shutdown is final: only exit leaves it.
data Down : Phase → Set where
  down : Down shutdown
  gone : ∀ code → Down (exited code)

step-down : ∀ {p} m → Down p → Down (step p m)
step-down m (gone code) = gone code
step-down exit down = gone 0
step-down initialize down = down
step-down shut down = down
step-down other down = down

run-down : ∀ {p} ms → Down p → Down (run p ms)
run-down [] d = d
run-down (m ∷ ms) d = run-down ms (step-down m d)

-- The orderly session.
_ : run created (initialize ∷ other ∷ shut ∷ exit ∷ []) ≡ exited 0
_ = refl

-- Exit without shutdown is reported.
_ : run created (initialize ∷ other ∷ exit ∷ []) ≡ exited 1
_ = refl

-- Which requests each phase answers, and with which error codes, is covered
-- by the executable cases.
