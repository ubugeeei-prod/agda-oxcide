open Test_support
open Source_cases

let witness =
  {|
record Witness (n : ℕ) : Set where
  field
    amount : ℕ

value : (n : ℕ) → {{Witness n}} → ℕ
value n {{proof}} = Witness.amount proof

use : (n : ℕ) → {{Witness n}} → ℕ → ℕ
use n {{proof}} m = Witness.amount proof + m
|}

let successor =
  {|
instance
  next : {n : ℕ} → Witness (suc n)
  next {n} = record { amount = n }
|}

let a_hidden_parameter_is_recovered_from_the_goal () =
  accepts
    (witness ^ successor
   ^ {|
direct : value 3 ≡ 2
direct = refl

with-argument : use 3 4 ≡ 6
with-argument = refl
|}
    );
  rejects
    (witness ^ successor ^ "impossible : ℕ\nimpossible = value 0\n")
    "no instance found"

let ordinary_holes_in_instance_bodies_still_need_solutions () =
  let unit =
    {|
open import Agda.Builtin.Unit using (⊤)
record Ready (n : ℕ) : Set where
  field
    evidence : ⊤

instance
  ready : {n : ℕ} → Ready (suc n)
  ready = _

check : (n : ℕ) → .{{Ready n}} → ℕ
check n = n

test : check 2 ≡ 2
test = refl
|}
  in
  accepts unit;
  rejects (unit ^ "bad : ℕ\nbad = check 0\n") "no instance found";
  rejects
    (witness ^ "instance\n  bad : Witness 0\n  bad = _\n")
    "unsolved metavariable";
  rejects
    (witness ^ "instance\n  missing : Witness 0\n")
    "missing definition of instance missing"

let only_registered_or_local_candidates_are_eligible () =
  rejects
    (witness
   ^ {|
ordinary : Witness 0
ordinary = record { amount = 7 }
bad : ℕ
bad = value 0
|}
    )
    "no instance found";
  accepts
    (witness
   ^ {|
relay : (n : ℕ) → {{p : Witness n}} → ℕ
relay n = value n
test : relay 0 {{record { amount = 7 }}} ≡ 7
test = refl
|}
    );
  rejects
    (witness ^ {|
relay : (n : ℕ) → .{{p : Witness n}} → ℕ
relay n = value n
|})
    "no instance found"

let qualified_candidates_follow_scope () =
  let lib =
    ( "Choices",
      "open import Agda.Builtin.Nat renaming (Nat to ℕ)\nmodule Choices where\n"
      ^ witness ^ successor
      ^ {|
private
  instance
    secret : Witness 0
    secret = record { amount = 7 }
|}
    )
  in
  let modules = [ lib ] in
  accepts ~modules
    "import Choices as C renaming (next to successor)\n\
     test : C.value 3 ≡ 2\n\
     test = refl\n";
  rejects ~modules
    "import Choices as C hiding (next)\ntest : ℕ\ntest = C.value 3\n"
    "no instance found";
  rejects ~modules "import Choices as C\ntest : ℕ\ntest = C.value 0\n"
    "no instance found"

let competing_candidates_are_rejected_before_instantiation () =
  rejects
    (witness ^ successor
   ^ {|
instance
  alternative : Witness 3
  alternative = record { amount = 9 }
test : ℕ
test = value 3
|}
    )
    "ambiguous instances"

let () =
  describe "instances"
    [
      it "should recover hidden parameters from the requested record index"
        a_hidden_parameter_is_recovered_from_the_goal;
      it "should finish eta expansion or reject unresolved instance bodies"
        ordinary_holes_in_instance_bodies_still_need_solutions;
      it "should use registered definitions or eligible local arguments"
        only_registered_or_local_candidates_are_eligible;
      it "should follow the lexical visibility of qualified candidates"
        qualified_candidates_follow_scope;
      it "should reject competing candidates before assigning their parameters"
        competing_candidates_are_rejected_before_instantiation;
    ]
