open Test_support
open Core

let set = Sort (Universe (Def level_zero))
let set_value = VSort (VUniverse zero_level)

let add st name type_ definition =
  add_global st ~name ~type_ ~type_value:(eval st [] type_) definition

let function_ () = Function { tree = None; constant = None; builtin = None }

(* data ℕ : Set where zero : ℕ; suc : ℕ → ℕ, and _+_ by cases on the first
   argument. *)
let naturals st =
  let nat =
    add st "ℕ" set
      (Datatype
         {
           parameters = 0;
           indices = 0;
           constructors = [||];
           record = false;
           eta = false;
           projections = [||];
           irrelevant = [||];
           positive = [||];
           defined = false;
         })
  in
  let zero =
    add st "zero" (Def nat)
      (Constructor { datatype = nat; ordinal = 0; parameters = 0; fields = 0 })
  in
  let suc =
    add st "suc"
      (Pi (explicit "n", Def nat, Def nat))
      (Constructor { datatype = nat; ordinal = 1; parameters = 0; fields = 1 })
  in
  (match (global st nat).definition with
  | Datatype info ->
      info.constructors <- [| zero; suc |];
      info.defined <- true
  | _ -> fail "not a datatype");
  let plus =
    add st "_+_"
      (Pi (explicit "m", Def nat, Pi (explicit "n", Def nat, Def nat)))
      (function_ ())
  in
  (match (global st plus).definition with
  | Function fn ->
      fn.tree <-
        Some
          (Bind
             (Bind
                (Split
                   {
                     slot = 0;
                     data = nat;
                     branches =
                       [|
                         Some (0, Body (Var 0));
                         Some
                           ( 1,
                             Body
                               (App (Con suc, App (App (Def plus, Var 0), Var 1)))
                           );
                       |];
                   })))
  | _ -> fail "not a function");
  (nat, zero, suc, plus)

let rec numeral zero suc count =
  if count = 0 then Con zero else App (Con suc, numeral zero suc (count - 1))

let beta_reduction_and_quotation_agree () =
  let st = create () in
  let identity = Lam (explicit "x", Var 0) in
  let applied = App (identity, set) in
  require (quote st 0 (eval st [] applied) = set) "beta redex did not reduce";
  require
    (quote st 0 (eval st [] identity) = identity)
    "a normal lambda changed under quotation"

let case_trees_compute_by_constructor () =
  let st = create () in
  let _, zero, suc, plus = naturals st in
  let sum = App (App (Def plus, numeral zero suc 2), numeral zero suc 3) in
  require
    (quote st 0 (eval st [] sum) = numeral zero suc 5)
    "two plus three is not five"

let stuck_applications_stay_neutral () =
  let st = create () in
  let nat, _, suc, plus = naturals st in
  ignore nat;
  (* x + one is blocked on the variable x; one + x reduces. *)
  let one = App (Con suc, Con (suc - 1)) in
  let variable = VRigid (0, []) in
  (match eval st [ variable ] (App (App (Def plus, Var 0), one)) with
  | VBlocked (id, _, blocker) ->
      equal_int ~expected:plus id;
      equal_int ~expected:rigid blocker
  | _ -> fail "a match on a variable reduced");
  match eval st [ variable ] (App (App (Def plus, one), Var 0)) with
  | VCon (constructor, [ VRigid (0, []) ]) ->
      equal_int ~expected:suc constructor
  | _ -> fail "a match on a constructor did not reduce"

let literals_and_constructors_are_one_representation () =
  let st = create () in
  let _, zero, suc, plus = naturals st in
  bind_naturals st ~zero ~suc;
  let sum = App (App (Def plus, Lit (Nat 2)), numeral zero suc 3) in
  require (quote st 0 (eval st [] sum) = Lit (Nat 5)) "literal sum is not five";
  (match (global st plus).definition with
  | Function fn -> fn.builtin <- Some Nat_plus
  | _ -> fail "not a function");
  let large = App (App (Def plus, Lit (Nat 1_000_000)), Lit (Nat 1_000_000)) in
  require
    (quote st 0 (eval st [] large) = Lit (Nat 2_000_000))
    "the literal fast path disagrees";
  require
    (convertible st 0 (eval st [] (Lit (Nat 1)))
       (eval st [] (numeral zero suc 1)))
    "a literal and its constructor form differ";
  raises ~expected:"literal overflow"
    ~matches:(function Resource_exhausted Literal -> true | _ -> false)
    (fun () ->
      ignore (eval st [] (App (App (Def plus, Lit (Nat max_int)), Lit (Nat 1)))))

let metavariables_solve_by_pattern_unification () =
  let st = create () in
  let meta = fresh_meta st in
  (* ?m x =?= x → x under one variable gives ?m := λ x. x → x *)
  let variable = VRigid (0, []) in
  let target = eval st [ variable ] (Pi (explicit "_", Var 0, Var 1)) in
  equate st 1 (VFlex (meta, [ EApp variable ])) target;
  require (meta_solved st meta) "pattern equation was not solved";
  require
    (quote st 0 (eval st [] (Meta meta))
    = Lam (explicit "x", Pi (explicit "_", Var 0, Var 1)))
    "wrong solution";
  raises ~expected:"mismatch"
    ~matches:(function Mismatch -> true | _ -> false)
    (fun () -> equate st 0 set_value (eval st [] (Def level_type)))

let blocked_matches_resume_after_solution () =
  let st = create () in
  let _, zero, suc, plus = naturals st in
  let meta = fresh_meta st in
  let blocked = eval st [] (App (App (Def plus, Meta meta), Con zero)) in
  (match blocked with
  | VBlocked (_, _, blocker) -> equal_int ~expected:meta blocker
  | _ -> fail "a match on a metavariable was not blocked");
  equate st 0 (VFlex (meta, [])) (eval st [] (numeral zero suc 1));
  require
    (quote st 0 blocked = numeral zero suc 1)
    "the blocked match did not resume"

let undecided_equations_are_postponed_not_guessed () =
  let st = create () in
  let meta = fresh_meta st in
  (* ?m Set =?= Set is not a pattern: both λ _. Set and λ x. x solve it. *)
  equate st 0 (VFlex (meta, [ EApp set_value ])) set_value;
  require (not (meta_solved st meta)) "a non-pattern equation was guessed";
  equal_int ~expected:1 (List.length (postponed st));
  equate st 0 (VFlex (meta, [])) (eval st [] (Lam (explicit "x", Var 0)));
  require (retry st = None) "the postponed equation failed";
  equal_int ~expected:0 (List.length (postponed st))

let functions_are_equal_up_to_eta () =
  let st = create () in
  let variable = VRigid (0, []) in
  let expanded =
    eval st [ variable ] (Lam (explicit "x", App (Var 1, Var 0)))
  in
  require
    (convertible st 1 expanded variable)
    "eta expansion changed a function";
  require
    (not (convertible st 2 variable (VRigid (1, []))))
    "distinct variables were identified"

let levels_normalize_as_maxima () =
  let st = create () in
  let a = VRigid (0, []) in
  let b = VRigid (1, []) in
  let ( ||| ) = level_maximum st in
  let suc = level_successor st in
  require (convertible st 2 (a ||| a) a) "⊔ is not idempotent";
  require (convertible st 2 (a ||| b) (b ||| a)) "⊔ is not commutative";
  require
    (convertible st 2 (suc (a ||| b)) (suc a ||| suc b))
    "suc does not distribute";
  require (convertible st 2 (zero_level ||| a) a) "lzero is not neutral";
  require (convertible st 2 (a ||| suc a) (suc a)) "a smaller offset survived";
  require (not (convertible st 2 a (suc a))) "a level equals its successor";
  let meta = fresh_meta st in
  let applied = VFlex (meta, [ EApp a ]) in
  equate st 2 (suc applied) (suc (suc a));
  require
    (convertible st 2 applied (suc a))
    "a successor equation was not inverted"

let dependent_codomain_levels_live_in_omega () =
  let st = create () in
  let level = VDef (level_type, []) in
  ignore level;
  (match pi_sort st 0 (VUniverse zero_level) (VUniverse (VRigid (0, []))) with
  | VOmega 0 -> ()
  | _ -> fail "a level-polymorphic function type has a finite level");
  match
    pi_sort st 0 (VUniverse zero_level)
      (VUniverse (level_successor st zero_level))
  with
  | VUniverse result ->
      require
        (convertible st 0 result (level_successor st zero_level))
        "wrong function sort"
  | _ -> fail "a small function type left the universe hierarchy"

let display_uses_mixfix_names () =
  let st = create () in
  let _, zero, suc, plus = naturals st in
  equal_string ~expected:"suc zero + x"
    (print st [ "x" ] (App (App (Def plus, App (Con suc, Con zero)), Var 0)));
  equal_string ~expected:"(A : Set₁) → A → Set"
    (print st []
       (Pi
          ( explicit "A",
            Sort (Universe (App (Def level_suc, Def level_zero))),
            Pi (explicit "_", Var 0, set) )))

let work_and_depth_are_bounded () =
  let st = create ~max_steps:3 () in
  let _, zero, suc, plus = naturals st in
  raises ~expected:"step budget"
    ~matches:(function Resource_exhausted Steps -> true | _ -> false)
    (fun () ->
      ignore (eval st [] (App (App (Def plus, numeral zero suc 50), Con zero))));
  let st = create ~max_depth:8 () in
  let _, zero, suc, plus = naturals st in
  raises ~expected:"depth budget"
    ~matches:(function Resource_exhausted Depth -> true | _ -> false)
    (fun () ->
      ignore (eval st [] (App (App (Def plus, numeral zero suc 50), Con zero))));
  invalid_argument (fun () -> ignore (create ~max_steps:(-1) ()))

let () =
  Test_support.describe "core"
    [
      it "should ensure that beta reduction and quotation agree"
        beta_reduction_and_quotation_agree;
      it "should ensure that case trees compute by constructor"
        case_trees_compute_by_constructor;
      it "should ensure that stuck applications stay neutral"
        stuck_applications_stay_neutral;
      it "should ensure that literals and constructors are one representation"
        literals_and_constructors_are_one_representation;
      it "should ensure that metavariables solve by pattern unification"
        metavariables_solve_by_pattern_unification;
      it "should ensure that blocked matches resume after a solution"
        blocked_matches_resume_after_solution;
      it "should ensure that undecided equations are postponed, not guessed"
        undecided_equations_are_postponed_not_guessed;
      it "should ensure that functions are equal up to eta"
        functions_are_equal_up_to_eta;
      it "should ensure that levels normalize as maxima"
        levels_normalize_as_maxima;
      it "should ensure that dependent codomain levels live in Setω"
        dependent_codomain_levels_live_in_omega;
      it "should ensure that display uses mixfix names"
        display_uses_mixfix_names;
      it "should ensure that work and depth are bounded"
        work_and_depth_are_bounded;
    ]
