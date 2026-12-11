-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module nested_call_loop where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List
open import Agda.Builtin.Equality using (_≡_; refl)

ack : ℕ → ℕ → ℕ
ack zero n = suc n
ack (suc m) zero = ack m 1
ack (suc m) (suc n) = ack (suc m) (ack (suc m) n)
