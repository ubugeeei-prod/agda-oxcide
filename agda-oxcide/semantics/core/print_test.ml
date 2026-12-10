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
      equal_string ~expected:"@3" (Print.print st [ "x" ] (Var 3)));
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
      equal_string ~expected:"42" (show (Lit (Nat 42)));
      equal_string ~expected:"_5" (show (Meta 5));
      require
        (Print.closed_level (suc (suc (Def level_zero))) = Some 2)
        "closed level";
      require
        (Print.closed_level (suc (Var 0)) = None)
        "an open level is closed");
  it "should ensure that output is bounded" (fun () ->
      let st, _, _, _, _, f = state () in
      let rec deep count =
        if count = 0 then Var 0 else App (Def f, deep (count - 1))
      in
      let text = Print.print st [ "x" ] (deep 100_000) in
      require
        (String.length text < 200_000)
        "an enormous term was printed in full")
