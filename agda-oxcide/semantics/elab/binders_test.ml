open Test_support
open Source_cases

let sigma = "open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)\n"

let a_binder_may_take_a_record_apart () =
  (* The names of the pattern stand for the projections in the rest of the
     type. *)
  accepts
    (sigma
   ^ {|
second : {A : Set} {B : A → Set} → ((a , b) : Σ A B) → B a
second (x , y) = y
use : second {B = λ _ → ℕ} (1 , 2) ≡ 2
use = refl
sum : ((m , n) : Σ ℕ (λ _ → ℕ)) → Σ ℕ (λ k → k ≡ m + n)
sum (m , n) = m + n , refl
nested : ((a , (b , c)) : Σ ℕ (λ _ → Σ ℕ (λ _ → ℕ))) → a + b + c ≡ c + b + a → ℕ
nested (a , (b , c)) eq = a
|}
    );
  (* They shadow variables of the same name. *)
  accepts
    (sigma
   ^ {|
open import Agda.Primitive using (Level)
f : {a : Level} {A : Set a} {B : A → Set a} → ((a , b) : Σ A B) → B a
f (x , y) = y
|}
    );
  (* And they are gone after the type. *)
  rejects
    (sigma ^ "g : ((m , n) : Σ ℕ (λ _ → ℕ)) → ℕ\ng p = m\n")
    "not in scope: m";
  (* Only a record with eta is its constructor applied to its projections. *)
  rejects "g : ((suc n) : ℕ) → n ≡ n\ng m = refl\n"
    "a pattern binder needs the constructor of a record with eta";
  rejects
    (sigma ^ "g : ((a , b , c) : Σ ℕ (λ _ → ℕ)) → ℕ\ng p = 0\n")
    "a pattern binder needs the constructor of a record with eta"

let () =
  run "binders"
    [ case "a binder may take a record apart" a_binder_may_take_a_record_apart ]
