let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, raises = Test.(equal_string, raises)
let invalid_argument = Test.invalid_argument

open Term

let () =
  describe "term" @@ fun it ->
  let set = Sort (Universe (Def level_zero)) in

  let set_value = VSort (VUniverse zero_level) in

  let axiom st name =
    add_global st ~name ~type_:set ~type_value:set_value Axiom
  in
  it "should ensure that identifiers are dense and stable" (fun () ->
      let st = create () in
      let reserved = global_count st in
      equal_int ~expected:5 reserved;
      let first = axiom st "A" in
      let second = axiom st "B" in
      equal_int ~expected:reserved first;
      equal_int ~expected:(reserved + 1) second;
      for _ = 1 to 200 do
        ignore (axiom st "more")
      done;
      equal_string ~expected:"A" (global st first).name;
      equal_string ~expected:"B" (global st second).name;
      equal_int ~expected:(reserved + 202) (global_count st);
      raises ~expected:"an unknown global"
        ~matches:(function Internal _ -> true | _ -> false)
        (fun () -> ignore (global st (global_count st))));
  it "should ensure that the reserved globals are the level primitives"
    (fun () ->
      let st = create () in
      equal_string ~expected:"Level" (global st level_type).name;
      equal_string ~expected:"lzero" (global st level_zero).name;
      equal_string ~expected:"lsuc" (global st level_suc).name;
      equal_string ~expected:"_⊔_" (global st level_max).name;
      require
        (match (global st level_max).definition with
        | Primitive Level_max -> true
        | _ -> false)
        "the maximum is not a primitive";
      require
        (match (global st erased).definition with Axiom -> true | _ -> false)
        "the erased stand-in is not opaque");
  it "should ensure that metavariables remember their origin" (fun () ->
      let st = create () in
      set_origin st 7;
      let first = fresh_meta st in
      set_origin st 9;
      let second = fresh_meta st in
      equal_int ~expected:0 first;
      equal_int ~expected:1 second;
      equal_int ~expected:7 (meta_origin st first);
      equal_int ~expected:9 (meta_origin st second);
      equal_int ~expected:9 (origin st);
      require (not (meta_solved st first)) "a fresh metavariable is solved";
      for _ = 1 to 100 do
        ignore (fresh_meta st)
      done;
      equal_int ~expected:102 (meta_count st);
      equal_int ~expected:7 (meta_origin st first));
  it "should ensure that stores and work are bounded" (fun () ->
      let st =
        create ~max_globals:6 ~max_metas:1 ~max_steps:2 ~max_depth:1 ()
      in
      ignore (axiom st "last");
      raises ~expected:"global limit"
        ~matches:(function Resource_exhausted Globals -> true | _ -> false)
        (fun () -> ignore (axiom st "one too many"));
      ignore (fresh_meta st);
      raises ~expected:"metavariable limit"
        ~matches:(function Resource_exhausted Metas -> true | _ -> false)
        (fun () -> ignore (fresh_meta st));
      tick st;
      tick st;
      equal_int ~expected:0 (remaining_steps st);
      raises ~expected:"step limit"
        ~matches:(function Resource_exhausted Steps -> true | _ -> false)
        (fun () -> tick st);
      enter st;
      raises ~expected:"depth limit"
        ~matches:(function Resource_exhausted Depth -> true | _ -> false)
        (fun () -> enter st);
      restore_depth st 0;
      enter st;
      equal_int ~expected:1 (depth st);
      List.iter
        (fun create -> invalid_argument (fun () -> ignore (create ())))
        [
          (fun () -> create ~max_steps:(-1) ());
          (fun () -> create ~max_depth:(-1) ());
          (fun () -> create ~max_globals:4 ());
          (fun () -> create ~max_metas:(-1) ());
        ]);
  it "should distinguish a bound variable from the newer free variables"
    (fun () ->
      let binder = explicit "x" in
      let term = Pi (binder, Var 2, App (Var 0, Var 2)) in
      assert (free_in_prefix 0 term = false);
      assert (free_in_prefix 1 term = false);
      assert (free_in_prefix 2 term = true);
      assert (free_in_range 2 1 term = true));
  it "should ensure that terms are equal up to binder names" (fun () ->
      let lam name body = Lam (explicit name, body) in
      require (equal_terms (lam "x" (Var 0)) (lam "y" (Var 0))) "names matter";
      require
        (not (equal_terms (lam "x" (Var 0)) (lam "x" (Var 1))))
        "bodies ignored";
      let hidden = { (explicit "x") with visibility = Implicit } in
      require
        (not
           (equal_terms (Pi (explicit "x", set, set)) (Pi (hidden, set, set))))
        "visibility ignored";
      let irrelevant = { (explicit "x") with irrelevant = true } in
      require
        (not
           (equal_terms
              (Pi (explicit "x", set, set))
              (Pi (irrelevant, set, set))))
        "relevance ignored";
      require (equal_terms (Lit (Nat 3)) (Lit (Nat 3))) "literals differ";
      require
        (not (equal_terms (Def 1) (Con 1)))
        "a definition equals a constructor";
      require
        (equal_terms (Proj (Var 0, 1, 7)) (Proj (Var 0, 1, 8)))
        "the projection's display identity matters");
  it "should ensure that free variables respect binders" (fun () ->
      require (free_in 0 (Var 0)) "a variable is not free in itself";
      require (not (free_in 0 (Var 1))) "another variable is free";
      require
        (not (free_in 0 (Lam (explicit "x", Var 0))))
        "a bound variable is free";
      require
        (free_in 0 (Lam (explicit "x", Var 1)))
        "a free variable under a binder";
      require
        (free_in 0 (Pi (explicit "x", Var 0, Var 0)))
        "the domain is outside the binder";
      require (free_in 2 (App (Def 1, Sort (Universe (Var 2))))) "inside a sort";
      require (not (free_in 0 (Sort (Omega 1)))) "Setω has variables";
      (* An occurrence among the arguments of a metavariable may go away when
     the metavariable is solved; any other stays. *)
      require
        (free_in 0 (App (Meta 3, Var 0))
        && not (free_rigidly 0 (App (Meta 3, Var 0))))
        "an argument of a metavariable is a rigid occurrence";
      require
        (not (free_rigidly 0 (App (App (Meta 3, Var 1), App (Def 2, Var 0)))))
        "an occurrence deep in a metavariable's argument is rigid";
      require
        (free_rigidly 0 (App (Def 2, Var 0)))
        "an argument of a definition is not a rigid occurrence";
      require
        (free_rigidly 0 (App (App (Def 2, App (Meta 3, Var 0)), Var 0)))
        "an occurrence beside a metavariable is not rigid";
      require
        (free_rigidly 0 (Lam (explicit "x", Var 1))
        && not (free_rigidly 0 (Lam (explicit "x", Var 0))))
        "binders shift the variable");
  it "should ensure that spines and names are viewed structurally" (fun () ->
      let head, arguments = spine_view [] (App (App (Def 9, Var 0), Var 1)) in
      require
        (head = Def 9 && arguments = [ Var 0; Var 1 ])
        "the spine was reordered";
      let head, arguments = spine_view [] (Var 3) in
      require (head = Var 3 && arguments = []) "a head has arguments";
      equal_string ~expected:"c" (short_name "A.B.c");
      equal_string ~expected:"plain" (short_name "plain");
      equal_string ~expected:"A." (short_name "A."))
