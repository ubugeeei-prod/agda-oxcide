open Test_support
open Source_cases

let decisions =
  {|
data Reflects (A : Set) : Bool → Set where
  ofʸ : A → Reflects A true
  ofⁿ : (A → ⊥) → Reflects A false
infix 2 _because_
record Dec (A : Set) : Set where
  constructor _because_
  field
    does : Bool
    proof : Reflects A does
open Dec
pattern yes a = true because ofʸ a
pattern no ¬a = false because ofⁿ ¬a
|}

let a_synonym_without_all_its_arguments_is_a_function () =
  accepts
    (decisions
   ^ {|
mk : {A : Set} → A → Dec A
mk = yes
a : mk 3 ≡ yes 3
a = refl
|});
  (* Its type comes from where it is used. *)
  rejects (decisions ^ "bad : {A : Set} → A → Dec A\nbad = no\n") "A !=< A → ⊥";
  rejects (decisions ^ "x = yes\n")
    "the pattern synonym yes needs all of its arguments where its type is not \
     known";
  rejects
    (decisions ^ "f : {A : Set} → Dec A → Bool\nf yes = true\nf _ = false\n")
    "the pattern synonym yes needs 1 more argument"

let arguments_are_checked_where_the_constructors_put_them () =
  (* The absurd function gets its type from the constructor it is given
     to, and a wildcard on the right side is inferred. *)
  accepts
    (decisions
   ^ {|
none : Dec ⊥
none = no λ ()
some : Dec ℕ
some = yes 0
pattern certainly a = _ because ofʸ a
sure : Dec ℕ
sure = certainly 1
a : does sure ≡ true
a = refl
|}
    );
  rejects (decisions ^ "bad : Dec ℕ\nbad = yes true\n") "Bool !=< Nat";
  rejects
    (decisions ^ "bad : Dec ℕ\nbad = yes 1 2\n")
    "the pattern synonym yes is given too many arguments"

let () =
  describe "synonym_terms"
    [
      it "should ensure that a synonym without all its arguments is a function"
        a_synonym_without_all_its_arguments_is_a_function;
      it
        "should ensure that arguments are checked where the constructors put \
         them"
        arguments_are_checked_where_the_constructors_put_them;
    ]
