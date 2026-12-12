let describe, require, equal_string = Test.(describe, require, equal_string)

open Term

let () =
  describe "print" @@ fun it ->
  let set = Sort (Universe (Def level_zero)) in

  let set_value = VSort (VUniverse zero_level) in

  let state () =
    let st = create () in
    let add name = add_global st ~name ~type_:set ~type_value:set_value Axiom in
    let plus = add "M._+_" in
    let cons = add "_∷_" in
    let ite = add "if_then_else_" in
    let neg = add "¬_" in
    let f = add "f" in
    (st, plus, cons, ite, neg, f)
  in

  let app fn arguments =
    List.fold_left (fun fn argument -> App (fn, argument)) fn arguments
  in
  it "should show a named metavariable by its name alone" (fun () ->
      let st, _, _, _, _, f = state () in
      let meta_name = function 3 -> Some "m" | _ -> None in
      let show = Print.print ~meta_name st [ "x" ] in
      equal_string ~expected:"f m" (show (App (Def f, Meta 3)));
      equal_string ~expected:"f m" (show (App (Def f, App (Meta 3, Var 0))));
      equal_string ~expected:"f (_4 x)"
        (show (App (Def f, App (Meta 4, Var 0)))));
  it "should ensure that operators print in mixfix form" (fun () ->
      let st, plus, cons, ite, neg, f = state () in
      let show = Print.print st [ "y"; "x" ] in
      equal_string ~expected:"x + y" (show (app (Def plus) [ Var 1; Var 0 ]));
      equal_string ~expected:"f (x + y)"
        (show (App (Def f, app (Def plus) [ Var 1; Var 0 ])));
      equal_string ~expected:"f x + y"
        (show (app (Def plus) [ App (Def f, Var 1); Var 0 ]));
      equal_string ~expected:"x ∷ (y ∷ x)"
        (show (app (Def cons) [ Var 1; app (Def cons) [ Var 0; Var 1 ] ]));
      equal_string ~expected:"if x then y else x"
        (show (app (Def ite) [ Var 1; Var 0; Var 1 ]));
      equal_string ~expected:"¬ x" (show (App (Def neg, Var 1)));
      (* Leading arguments beyond the holes are hidden parameters and not shown. *)
      equal_string ~expected:"x + y"
        (show (app (Def plus) [ set; Var 1; Var 0 ]));
      (* An operator that is not fully applied prints by name. *)
      equal_string ~expected:"_+_ x" (show (App (Def plus, Var 1)));
      equal_string ~expected:"_+_" (show (Def plus)));
  it "should ensure that binders show their visibility and relevance" (fun () ->
      let st, _, _, _, _, _ = state () in
      let show = Print.print st [] in
      equal_string ~expected:"Set → Set" (show (Pi (explicit "_", set, set)));
      equal_string ~expected:"(A : Set) → A"
        (show (Pi (explicit "A", set, Var 0)));
      let hidden = { (explicit "A") with visibility = Implicit } in
      equal_string ~expected:"{A : Set} → A" (show (Pi (hidden, set, Var 0)));
      let instance = { (explicit "A") with visibility = Instance } in
      equal_string ~expected:"⦃ A : Set ⦄ → A"
        (show (Pi (instance, set, Var 0)));
      let irrelevant = { (explicit "_") with irrelevant = true } in
      equal_string ~expected:".Set → Set" (show (Pi (irrelevant, set, set)));
      equal_string ~expected:"(Set → Set) → Set"
        (show (Pi (explicit "_", Pi (explicit "_", set, set), set)));
      equal_string ~expected:"λ x → x" (show (Lam (explicit "x", Var 0)));
      equal_string ~expected:"λ {A} → A" (show (Lam (hidden, Var 0))));
  it "should bound names avoid capture" (fun () ->
      let st, _, _, _, _, _ = state () in
      equal_string ~expected:"λ x₁ → x"
        (Print.print st [ "x" ] (Lam (explicit "x", Var 1)));
      equal_string ~expected:"λ x₁ → x₁"
        (Print.print st [ "x" ] (Lam (explicit "x", Var 0)));
      equal_string ~expected:"λ x₂ → x₂"
        (Print.print st [ "x₁"; "x" ] (Lam (explicit "x", Var 0)));
      equal_string ~expected:"@3" (Print.print st [ "x" ] (Var 3)));
  it "should preserve grouping through nested binders and projections"
    (fun () ->
      let st, plus, _, _, _, f = state () in
      let field =
        add_global st ~name:"M.field" ~type_:set ~type_value:set_value Axiom
      in
      let show = Print.print st [ "y"; "x" ] in
      let sum = app (Def plus) [ Var 1; Var 0 ] in
      equal_string ~expected:"λ a → λ b → a"
        (show (Lam (explicit "a", Lam (explicit "b", Var 1))));
      equal_string ~expected:"Set → Set → Set"
        (show (Pi (explicit "_", set, Pi (explicit "_", set, set))));
      equal_string ~expected:"(A : Set → Set) → A"
        (show (Pi (explicit "A", Pi (explicit "_", set, set), Var 0)));
      equal_string ~expected:"x + y → Set" (show (Pi (explicit "A", sum, set)));
      equal_string ~expected:"field (x + y)" (show (Proj (sum, 0, field)));
      equal_string ~expected:"field (f x)"
        (show (Proj (App (Def f, Var 1), 0, field)));
      equal_string ~expected:"f (field x)"
        (show (App (Def f, Proj (Var 1, 0, field))));
      equal_string ~expected:"f (Set y)"
        (show (App (Def f, Sort (Universe (Var 0))))));
  it "should keep record receivers grouped in postfix notation" (fun () ->
      let st, plus, _, _, _, f = state () in
      let field name =
        add_global st ~name ~type_:set ~type_value:set_value Axiom
      in
      let project, leaf, operator =
        (field "M.field", field "M.leaf", field "M.|_|")
      in
      let show = Print.print ~projections:Postfix st [ "y"; "x" ] in
      let first = Proj (Var 1, 0, project) in
      equal_string ~expected:"x .field .leaf" (show (Proj (first, 0, leaf)));
      equal_string ~expected:"f (x .field)" (show (App (Def f, first)));
      equal_string ~expected:"f x .field"
        (show (Proj (App (Def f, Var 1), 0, project)));
      equal_string ~expected:"(x + y) .field"
        (show (Proj (app (Def plus) [ Var 1; Var 0 ], 0, project)));
      equal_string ~expected:"|_| x" (show (Proj (Var 1, 0, operator))));
  it "should ensure that sorts and literals print compactly" (fun () ->
      let st, _, _, _, _, _ = state () in
      let show = Print.print st [ "ℓ" ] in
      let suc level = App (Def level_suc, level) in
      equal_string ~expected:"Set" (show set);
      equal_string ~expected:"Set₁"
        (show (Sort (Universe (suc (Def level_zero)))));
      equal_string ~expected:"Set₁₂"
        (show
           (Sort
              (Universe
                 (List.fold_left
                    (fun level _ -> suc level)
                    (Def level_zero) (List.init 12 Fun.id)))));
      equal_string ~expected:"Set ℓ" (show (Sort (Universe (Var 0))));
      equal_string ~expected:"Set (lsuc ℓ)"
        (show (Sort (Universe (suc (Var 0)))));
      equal_string ~expected:"Prop" (show (Sort (Proposition (Def level_zero))));
      equal_string ~expected:"Setω" (show (Sort (Omega 0)));
      equal_string ~expected:"Setω₁" (show (Sort (Omega 1)));
      equal_string ~expected:"Propω" (show (Sort (Proposition_omega 0)));
      equal_string ~expected:"Propω₂" (show (Sort (Proposition_omega 2)));
      equal_string ~expected:"42" (show (Lit (Nat 42)));
      equal_string ~expected:"_5" (show (Meta 5));
      equal_string ~expected:"_7" (show (Lit (Metavariable 7)));
      equal_string ~expected:"SSet" (show (Sort (Strict (Def level_zero))));
      equal_string ~expected:"SSetω" (show (Sort (Strict_omega 0)));
      equal_string ~expected:"SSetω₃" (show (Sort (Strict_omega 3)));
      equal_string ~expected:"IUniv" (show (Sort Interval_universe));
      equal_string ~expected:"LevelUniv" (show (Sort Level_universe));
      equal_string ~expected:"SizeUniv" (show (Sort Size_universe));
      (* A copied name prints the last part of the spelling it was copied under. *)
      equal_string ~expected:"quote x"
        (show
           (Lit
              (Name
                 (Copied_name
                    {
                      target = 0;
                      refixed = None;
                      stamp = 1;
                      before_global = 0;
                      spelling = "M.N.x";
                      erased = false;
                    }))));
      require
        (Print.closed_level (suc (suc (Def level_zero))) = Some 2)
        "closed level";
      require
        (Print.closed_level (suc (Var 0)) = None)
        "an open level is closed");
  it "should show only the visible text and escape literal delimiters"
    (fun () ->
      let st, _, _, _, _, _ = state () in
      let show = Print.print st [] in
      equal_string ~expected:"\"\\n\\\"\"" (show (Lit (Text ("x\n\"", 1))));
      equal_string ~expected:"'\\x732b'" (show (Lit (Character 0x732b))));
  it "should print the full unsigned range of a word literal" (fun () ->
      let st, _, _, _, _, _ = state () in
      let word = Lit (Word { high = 0xffff_ffff; low = 0xffff_ffff }) in
      equal_string ~expected:"word64[18446744073709551615]"
        (Print.print st [] word));
  it "should abbreviate an argument only after crossing the output limit"
    (fun () ->
      let st, _, _, _, _, _ = state () in
      let call = App (Var 0, Lit (Nat 42)) in
      let at_limit = String.make 65_535 'f'
      and above = String.make 65_536 'f' in
      equal_string ~expected:(at_limit ^ " 42")
        (Print.print st [ at_limit ] call);
      equal_string ~expected:(above ^ " …") (Print.print st [ above ] call));
  it "should ensure that output is bounded" (fun () ->
      let st, _, _, _, _, f = state () in
      let rec deep count =
        if count = 0 then Var 0 else App (Def f, deep (count - 1))
      in
      let text = Print.print st [ "x" ] (deep 100_000) in
      require
        (String.length text < 200_000)
        "an enormous term was printed in full")
