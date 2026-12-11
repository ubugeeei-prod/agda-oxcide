{-# OPTIONS --safe --without-K #-}

module solvable_metas where

-- Equations that pinned Agda 2.8.0 solves by pattern unification and
-- pruning. The rejected neighbours in rejected/metas/ are
-- stuck_sum_motive.agda, successor_family.agda,
-- pair_component_family.agda, and named_binder_level.agda.

open import Agda.Primitive using (Level; _⊔_)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_; _*_)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

-- Implicit arguments follow from the types of the explicit ones.
identity : {A : Set} → A → A
identity x = x

two : Nat
two = identity (suc (suc zero))

-- ?P x = Nat applies the motive to a distinct bound variable.
subst : (P : Nat → Set) {x y : Nat} → x ≡ y → P x → P y
subst P refl p = p

transport : (x y : Nat) → x ≡ y → Nat → Nat
transport x y e n = subst (λ _ → _) e n

-- plus n d is a call to clauses that is stuck on rigid variables. Its
-- argument can be pruned because the result t does not mention n or d.
plus : Nat → Nat → Nat
plus zero m = m
plus (suc n) m = suc (plus n m)

swap : (n d t : Nat) → plus n d ≡ plus d n → (Q : Nat → Nat → Set) →
       Q (plus n d) t → Q (plus d n) t
swap n d t e Q q = subst (λ x → Q x _) e q

-- ?F x x = zero repeats x, but zero mentions neither position.
data P : Nat → Set where
  base : (x : Nat) → P zero

family : (F : Nat → Nat → Nat) → ((x : Nat) → P (F x x)) → Set
family F g = Nat

repeated : Set
repeated = family _ base

-- A pair of variables is inverted through its projections.
uncurry : {C : Σ Nat (λ _ → Nat) → Set} →
          ((x y : Nat) → C (x , y)) → (p : Σ Nat (λ _ → Nat)) → C p
uncurry f (x , y) = f x y

pair-sum : (x y : Nat) → uncurry _+_ (x , y) ≡ x + y
pair-sum x y = refl

-- The arrows are not dependent, so the level of Set _ does not depend on
-- the Bool that the clauses match.
Related : {a b : Level} → Set a → Bool → Set b → Set _
Related A true B = A → B
Related A false B = B → A

-- The argument of the unknown function is a projection of a call stuck
-- on x. Neither x nor y occurs in the result r, so the argument is
-- pruned and the function is constant.
record Box : Set where
  no-eta-equality
  field
    value : Nat
open Box

select : Nat → Nat → Box
select zero y = record { value = y }
select (suc x) y = record { value = x }

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

constant : (x y r : Nat) → value (select x y) ≡ value (select y x) → r ≡ r
constant x y r e = cong _ e

-- The argument of Q is relevant, so x occurs in Q x definitely rigidly and
-- the argument is pruned along with x and n. Compare
-- rejected/metas/irrelevant_rigid_argument.agda.
data Q (n : Nat) : Set where

apply : {F : Set → Set} {X : Set} → F X → Nat
apply _ = zero

relevant-argument : (x : Nat) → Nat → Nat
relevant-argument x n = apply {X = Q x} n

-- An irrelevant argument of an unknown is not inverted: the solution
-- ignores it, whether it is a variable given elsewhere or another term.
apply-irrelevant : {F : .(n : Nat) → Set} {x : Nat} → F x → Nat
apply-irrelevant _ = zero

irrelevant-variable : (x : Nat) → Q x → Nat
irrelevant-variable x q = apply-irrelevant {x = x} q

irrelevant-term : (y : Nat) → Q y → Nat
irrelevant-term y q = apply-irrelevant {x = suc y} q

-- A stuck application is compared argument by argument, skipping the
-- arguments that no clause uses. Compare
-- rejected/metas/nonvariant_argument.agda.
unused : Nat → Nat → Nat
unused zero m = zero
unused (suc n) m = n

data R : Nat → Set where

same-unused : ∀ n x y → R (unused n x) → (R (unused n y) → Set) → Set
same-unused n x y r k = k r

used : Nat → Nat → Nat
used zero m = m
used (suc n) m = n

used-implicit : ∀ n {m : Nat} → R (used n m) → Set
used-implicit n r = Nat

determined : ∀ n k → R (used n k) → Set
determined n k r = used-implicit n r

-- A generalized variable is a fixed unknown once the signature is
-- generalized, so m + _ against m + n is compared argument by argument.
data Vec (A : Set) : Nat → Set where
  [] : Vec A zero
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

take : ∀ {A} m {n} → Vec A (m + n) → Vec A m
take zero xs = []
take (suc m) (x ∷ xs) = x ∷ take m xs

variable
  A : Set
  m : Nat

take-self : ∀ {n} (xs : Vec A (m + n)) → take m xs ≡ take m xs
take-self xs = refl

-- Record 0525: f returns a in its zero clause only, so f _ ≡ a inverts f
-- through that clause and solves _ := zero.
data Three : Set where
  a b c : Three

pick-three : Nat → Three
pick-three zero = a
pick-three (suc n) = b

inverted : pick-three _ ≡ a
inverted = refl

-- Instance search retries a postponed equation for each candidate. The
-- irrelevant NonZero ?o has two local candidates, and only m keeps
-- ?d % ?o = (o % (p * m)) % m solvable; _%_ can reduce to anything, so
-- that equation waits.
data Empty : Set where

record Unit : Set where

Holds : Bool → Set
Holds true = Unit
Holds false = Empty

positive : Nat → Bool
positive zero = false
positive (suc _) = true

record NonZero (n : Nat) : Set where
  field nonZero : Holds (positive n)

instance
  suc-nonzero : ∀ {n} → NonZero (suc n)
  suc-nonzero = _

infixl 7 _%_
_%_ : (dividend divisor : Nat) .{{_ : NonZero divisor}} → Nat
m % suc n = m + n

%-lemma : ∀ m n .{{_ : NonZero n}} → m % n ≡ m % n
%-lemma m n = refl

%-congˡ : ∀ {m n o} .{{_ : NonZero o}} → m ≡ n → m % o ≡ n % o
%-congˡ refl = refl

remainder : ∀ m p o .{{_ : NonZero m}} .{{_ : NonZero (p * m)}} →
            o % (p * m) % m ≡ o % (p * m) % m
remainder m p o = %-congˡ (%-lemma o (p * m))
