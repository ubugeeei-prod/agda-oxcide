open Test_support
open Source_cases

let pair =
  {|
record Pair (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
open Pair
|}

let fields_become_projections () =
  accepts
    (pair
   ^ {|
p : Pair ℕ Bool
p = 1 , true
a : fst p ≡ 1
a = refl
b : Pair.snd p ≡ true
b = refl
swap : ∀ {A B} → Pair A B → Pair B A
swap q = snd q , fst q
c : fst (swap p) ≡ true
c = refl
|}
    );
  (* Projections are not in scope until the record module is opened. *)
  rejects
    {|
record R : Set where
  field
    n : ℕ
x : R → ℕ
x r = n r
|}
    "not in scope: n"

let records_have_eta () =
  accepts
    (pair
   ^ {|
η : ∀ {A B} (p : Pair A B) → p ≡ (fst p , snd p)
η p = refl
record Unit : Set where
  constructor tt
one : (u : Unit) → u ≡ tt
one u = refl
|}
    );
  (* A datatype with one constructor has no eta. *)
  rejects
    {|
data Unit : Set where
  tt : Unit
one : (u v : Unit) → u ≡ v
one u v = refl
|}
    "!=<";
  rejects
    {|
record Box : Set where
  no-eta-equality
  constructor box
  field
    out : ℕ
open Box
η : (b : Box) → b ≡ box (out b)
η b = refl
|}
    "!=<"

let later_fields_may_depend_on_earlier_ones () =
  accepts
    {|
record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B fst
open Σ
p : Σ ℕ (λ n → n ≡ 2)
p = 2 , refl
a : fst p ≡ 2
a = refl
q : Σ ℕ (λ n → n ≡ 2)
q = record { fst = 2 ; snd = refl }
|}

let record_constructors_are_patterns_and_copatterns_are_not () =
  accepts
    (pair
   ^ {|
add : Pair ℕ ℕ → ℕ
add (m , n) = m + n
a : add (1 , 2) ≡ 3
a = refl
|})

let fields_must_fit_the_record's_universe () =
  rejects "record R : Set where\n  field\n    T : Set\n"
    "a field does not fit in the universe of its record";
  accepts "record R : Set₁ where\n  field\n    T : Set\n    x : T\n";
  rejects "record R : ℕ → Set where\n  field\n    n : ℕ\n"
    "a record type cannot have indices"

let unsupported_record_features_are_named () =
  rejects "record R : Set where\n  coinductive\n  field\n    n : ℕ\n"
    "unsupported";
  rejects "record R where\n  field\n    n : ℕ\n" "the record R has no signature";
  rejects "record R : Set\nx : ℕ\nx = 0\n" "missing definition of R"

let () =
  run "records"
    [
      case "fields become projections" fields_become_projections;
      case "records have eta" records_have_eta;
      case "later fields may depend on earlier ones"
        later_fields_may_depend_on_earlier_ones;
      case "record constructors are patterns"
        record_constructors_are_patterns_and_copatterns_are_not;
      case "fields must fit the record's universe"
        fields_must_fit_the_record's_universe;
      case "unsupported record features are named"
        unsupported_record_features_are_named;
    ]
