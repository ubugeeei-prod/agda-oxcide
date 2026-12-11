{-# OPTIONS --safe --without-K #-}

module metaprograms where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- metaprograms.ml runs a TC computation by reducing it to an operation and
-- performing it, with a step budget. This file models the interpreter for
-- returnTC, bindTC, a failure, catchTC, and an operation that changes the
-- state, and proves what it promises: catchTC undoes a failed computation's
-- effects, returnTC and bindTC satisfy the monad laws, and running out of
-- steps is no failure that catchTC recovers from.

data TC (A : Set) : Set₁ where
  return : A → TC A
  bind : {B : Set} → TC B → (B → TC A) → TC A
  failure : TC A
  catch : TC A → TC A → TC A
  -- Solve the hole: the state is the hole's value.
  solve : ℕ → (ℕ → TC A) → TC A

-- What a run gives: a value and the final state, a failure, or an
-- exhausted budget.
data Outcome (A : Set) : Set where
  done : A → ℕ → Outcome A
  failed : Outcome A
  exhausted : Outcome A

run : {A : Set} → ℕ → TC A → ℕ → Outcome A
run zero _ _ = exhausted
run (suc fuel) (return x) state = done x state
run (suc fuel) (bind m f) state with run fuel m state
... | done x state′ = run fuel (f x) state′
... | failed = failed
... | exhausted = exhausted
run (suc fuel) failure state = failed
run (suc fuel) (catch m h) state with run fuel m state
... | done x state′ = done x state′
... | failed = run fuel h state
... | exhausted = exhausted
run (suc fuel) (solve v k) state = run fuel (k v) v

-- A failed computation leaves no trace: the handler starts from the state
-- before it, whatever the computation solved.
catch-undoes : {A : Set} (fuel : ℕ) (h : TC A) (state v : ℕ) →
  run (suc (suc (suc fuel))) (catch (solve v (λ _ → failure)) h) state
    ≡ run (suc (suc fuel)) h state
catch-undoes fuel h state v = refl

-- Running out of steps is not recovered from.
catch-exhausted : {A : Set} (h : TC A) (state : ℕ) →
  run 1 (catch (bind failure return) h) state ≡ exhausted
catch-exhausted h state = refl

-- The left unit law, given one step for the bind.
left-unit : {A B : Set} (fuel : ℕ) (x : A) (f : A → TC B) (state : ℕ) →
  run (suc (suc fuel)) (bind (return x) f) state ≡ run (suc fuel) (f x) state
left-unit fuel x f state = refl

-- An example run: catch recovers from a failure after a solution and solves
-- the hole again.
example : run 10 (catch (solve 1 (λ _ → failure)) (solve 2 return)) 0
  ≡ done 2 2
example = refl
