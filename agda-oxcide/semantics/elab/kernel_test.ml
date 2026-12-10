open Test_support
open Core

(* Candidate terms for goals reach the kernel checker; a goal is filled only
   when the checker accepts the candidate's type. *)
let propose candidate text =
  let solve goal _ = candidate goal in
  match Check.run ~solve (Source.of_string text) with
  | Ok _ -> true
  | Error diagnostic ->
      equal_string ~expected:"unsolved goal" diagnostic.message;
      false

let variable index _ = Some (Var index)
let nat = "data N : Set where\n  z : N\n  s : N → N\n"

let a_variable_of_the_goal's_type_is_accepted () =
  require (propose (variable 0) "f : (A : Set) → A → A\nf A x = ?\n") "x : A";
  require
    (not (propose (variable 1) "f : (A : Set) → A → A\nf A x = ?\n"))
    "A : A";
  require
    (not (propose (variable 5) "f : (A : Set) → A → A\nf A x = ?\n"))
    "an unbound variable"

let lambdas_are_checked_against_function_types () =
  let identity _ = Some (Lam (Core.explicit "y", Var 0)) in
  require (propose identity "f : (A : Set) → A → A\nf A = ?\n") "λ y → y";
  let constant _ = Some (Lam (Core.explicit "y", Var 1)) in
  require
    (not (propose constant "f : (A : Set) → A → A\nf A = ?\n"))
    "a lambda returning a type";
  require (not (propose identity "f : Set₁\nf = ?\n")) "a lambda at a sort"

let constructors_take_their_parameters_from_the_goal () =
  (* In "data N" the globals after the five reserved ones are N, z, s. *)
  let zero _ = Some (Con 6) in
  let one _ = Some (App (Con 7, Con 6)) in
  let ill _ = Some (App (Con 7, Con 7)) in
  require (propose zero (nat ^ "x : N\nx = ?\n")) "z : N";
  require (propose one (nat ^ "x : N\nx = ?\n")) "s z : N";
  require (not (propose ill (nat ^ "x : N\nx = ?\n"))) "s s : N";
  require (not (propose zero (nat ^ "x : Set\nx = ?\n"))) "z : Set";
  (* An under-applied constructor is a function. *)
  let successor _ = Some (Con 7) in
  require (propose successor (nat ^ "x : N → N\nx = ?\n")) "s : N → N";
  require (not (propose zero (nat ^ "x : N → N\nx = ?\n"))) "z : N → N"

let applications_and_sorts_are_inferred () =
  let applied _ = Some (App (Var 1, Var 0)) in
  require
    (propose applied "f : (A : Set) (g : A → A) (x : A) → A\nf A g x = ?\n")
    "g x : A";
  let misapplied _ = Some (App (Var 0, Var 1)) in
  require
    (not
       (propose misapplied
          "f : (A : Set) (g : A → A) (x : A) → A\nf A g x = ?\n"))
    "x g";
  let universe _ = Some (Sort (Universe (Def level_zero))) in
  require (propose universe "u : Set₁\nu = ?\n") "Set : Set₁";
  require (not (propose universe "u : Set\nu = ?\n")) "Set : Set";
  let arrow _ = Some (Pi (Core.explicit "_", Var 0, Var 1)) in
  require (propose arrow "t : (A : Set) → Set\nt A = ?\n") "A → A : Set";
  require (not (propose arrow "t : (A : Set) → A\nt A = ?\n")) "A → A : A"

let a_goal_without_a_candidate_stays_unsolved () =
  require (not (propose (fun _ -> None) "x : Set₁\nx = ?\n")) "no candidate";
  match Check.run (Source.of_string "x : Set₁\nx = ?\n") with
  | Error diagnostic ->
      equal_string ~expected:"unsolved goal" diagnostic.message
  | Ok _ -> fail "a goal checked without a solver"

let () =
  Test_support.describe "kernel"
    [
      it "should ensure that a variable of the goal's type is accepted"
        a_variable_of_the_goal's_type_is_accepted;
      it "should ensure that lambdas are checked against function types"
        lambdas_are_checked_against_function_types;
      it "should ensure that constructors take their parameters from the goal"
        constructors_take_their_parameters_from_the_goal;
      it "should ensure that applications and sorts are inferred"
        applications_and_sorts_are_inferred;
      it "should ensure that a goal without a candidate stays unsolved"
        a_goal_without_a_candidate_stays_unsolved;
    ]
