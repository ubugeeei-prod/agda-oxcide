-- feature: irrelevance/irrelevant_fields
-- expect: accept
-- Record fields may be irrelevant; a subset type carries an irrelevant
-- membership certificate.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex12_irrelevant_fields where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Interesting : Set where
  field
    n      : Nat
    m      : Nat
    .prop1 : n + m ≡ n * m + 2

record Subset (A : Set) (P : A → Set) : Set where
  constructor _#_
  field
    elem         : A
    .certificate : P elem

two : Subset Nat (λ n → n ≡ 2)
two = 2 # refl

same : (p q : 2 ≡ 2) → _≡_ {A = Subset Nat (λ n → n ≡ 2)} (2 # p) (2 # q)
same p q = refl
