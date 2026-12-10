let describe, expect, to_equal = Test.(describe, expect, to_equal)

let () =
  describe "interface" @@ fun it ->
  let source = Source.of_string "module M where\n" in
  (* Check a module in a session: every event happens, in order. *)
  let check ?(steps = 0) ?(looks = []) ~loaded id events =
    let view = Interface.view () in
    List.iter (Interface.happened ~loaded view) events;
    List.iter (fun name -> ignore (Interface.builtin ~loaded view name)) looks;
    ( view,
      Interface.finish ~loaded view ~id ~path:"M.agda" ~source ~scope:id ~steps
    )
  in
  let interface ?steps ?looks ~loaded id events =
    snd (check ?steps ?looks ~loaded id events)
  in
  let numbers =
    to_equal ~show:(fun values ->
        String.concat " " (List.map string_of_int values))
  in
  let binding = to_equal ~show:(Option.fold ~none:"none" ~some:string_of_int) in

  it "should keep what a module did in the order it happened" (fun () ->
      let loaded = Interface.view () in
      let nat =
        interface ~loaded 0
          [
            Bound ("NATURAL", 7);
            Naturals { zero = 8; suc = 9 };
            Instance { head = 3; candidate = 20 };
          ]
      in
      expect (List.length nat.events) |> to_equal 3;
      expect nat.id |> to_equal 0;
      expect nat.scope |> to_equal 0;
      expect nat.path |> to_equal "M.agda";
      expect nat.reusable |> to_equal true;
      let user =
        interface ~loaded 1 [ Imported ("Nat", nat); Bound ("X", 1) ]
      in
      match user.events with
      | [ Imported ("Nat", imported); Bound ("X", 1) ] ->
          expect imported.id |> to_equal 0
      | _ -> Test.fail "the events are not those that happened");
  it "should bring what an import and its imports bound" (fun () ->
      let loaded = Interface.view () in
      let nat =
        interface ~loaded 0
          [ Bound ("NATURAL", 7); Naturals { zero = 8; suc = 9 } ]
      in
      let middle =
        interface ~loaded 1
          [ Imported ("Nat", nat); Boolean { value = true; constructor = 4 } ]
      in
      let view, _ = check ~loaded 2 [ Imported ("Middle", middle) ] in
      expect (Interface.builtin ~loaded view "NATURAL") |> binding (Some 7);
      expect (Interface.naturals view) |> to_equal (Some (8, 9));
      expect (Interface.boolean view true) |> binding (Some 4);
      expect (Interface.boolean view false) |> binding None;
      expect (Interface.naturals (Interface.view ())) |> to_equal None);
  it "should bring a module that two imports share only once" (fun () ->
      let loaded = Interface.view () in
      let base =
        interface ~loaded 0 [ Instance { head = 3; candidate = 20 } ]
      in
      let left = interface ~loaded 1 [ Imported ("Base", base) ] in
      let right =
        interface ~loaded 2
          [ Imported ("Base", base); Instance { head = 3; candidate = 21 } ]
      in
      let view, top =
        check ~loaded 3
          [
            Imported ("Left", left);
            Imported ("Right", right);
            Imported ("Base", base);
          ]
      in
      expect (Interface.candidates view 3) |> numbers [ 21; 20 ];
      expect (Interface.candidates loaded 3) |> numbers [ 21; 20 ];
      expect (Interface.candidates view 4) |> numbers [];
      expect top.reusable |> to_equal true);
  it "should let a later binding of a builtin replace an earlier one" (fun () ->
      let loaded = Interface.view () in
      let first = interface ~loaded 0 [ Bound ("NATURAL", 7) ] in
      let second = interface ~loaded 1 [ Bound ("NATURAL", 30) ] in
      let view, both =
        check ~loaded 2 ~looks:[ "NATURAL" ]
          [ Imported ("First", first); Imported ("Second", second) ]
      in
      expect (Interface.builtin ~loaded view "NATURAL") |> binding (Some 30);
      expect both.reusable |> to_equal true);
  it "should stay reusable while the session answers as the imports do"
    (fun () ->
      let loaded = Interface.view () in
      let nat = interface ~loaded 0 [ Bound ("NATURAL", 7) ] in
      let user =
        interface ~loaded 1
          ~looks:[ "NATURAL"; "NATURAL"; "MISSING" ]
          [ Imported ("Nat", nat) ]
      in
      expect user.reusable |> to_equal true);
  it "should not be reusable after seeing a builtin that no import brought"
    (fun () ->
      let loaded = Interface.view () in
      let _nat = interface ~loaded 0 [ Bound ("NATURAL", 7) ] in
      (* The session knows NATURAL from a module that this one does not
         import: alone, the lookup would have found nothing. *)
      let view, leaky = check ~loaded 1 ~looks:[ "NATURAL" ] [] in
      expect (Interface.builtin ~loaded view "NATURAL") |> binding (Some 7);
      expect leaky.reusable |> to_equal false;
      let untouched = interface ~loaded 2 ~looks:[ "MISSING" ] [] in
      expect untouched.reusable |> to_equal true);
  it "should not be reusable when the session binds a builtin otherwise"
    (fun () ->
      let loaded = Interface.view () in
      let first = interface ~loaded 0 [ Bound ("NATURAL", 7) ] in
      let _second = interface ~loaded 1 [ Bound ("NATURAL", 30) ] in
      let user =
        interface ~loaded 2 ~looks:[ "NATURAL" ] [ Imported ("First", first) ]
      in
      expect user.reusable |> to_equal false);
  it "should not be reusable when the kernel folds literals otherwise"
    (fun () ->
      let loaded = Interface.view () in
      let first = interface ~loaded 0 [ Naturals { zero = 8; suc = 9 } ] in
      let _second = interface ~loaded 1 [ Naturals { zero = 40; suc = 41 } ] in
      let naturals = interface ~loaded 2 [ Imported ("First", first) ] in
      expect naturals.reusable |> to_equal false;
      let loaded = Interface.view () in
      let first =
        interface ~loaded 0 [ Boolean { value = false; constructor = 5 } ]
      in
      let _second =
        interface ~loaded 1 [ Boolean { value = false; constructor = 6 } ]
      in
      let booleans = interface ~loaded 2 [ Imported ("First", first) ] in
      expect booleans.reusable |> to_equal false;
      (* Bindings that the module does not bring itself do not count. *)
      let unrelated = interface ~loaded 3 [] in
      expect unrelated.reusable |> to_equal true);
  it "should not be reusable when a module it imports is not" (fun () ->
      let loaded = Interface.view () in
      let _nat = interface ~loaded 0 [ Bound ("NATURAL", 7) ] in
      let leaky = interface ~loaded 1 ~looks:[ "NATURAL" ] [] in
      let direct = interface ~loaded 2 [ Imported ("Leaky", leaky) ] in
      let indirect = interface ~loaded 3 [ Imported ("Direct", direct) ] in
      expect direct.reusable |> to_equal false;
      expect indirect.reusable |> to_equal false);
  it "should count the steps of a module without those of its imports"
    (fun () ->
      let loaded = Interface.view () in
      let view = Interface.view () in
      Interface.spend view 30;
      Interface.spend view 12;
      let checked =
        Interface.finish ~loaded view ~id:0 ~path:"M.agda" ~source ~scope:()
          ~steps:100
      in
      expect checked.cost |> to_equal 58;
      let alone =
        Interface.finish ~loaded (Interface.view ()) ~id:1 ~path:"M.agda"
          ~source ~scope:() ~steps:7
      in
      expect alone.cost |> to_equal 7);
  it "should not bring to the session again what a finished module did"
    (fun () ->
      let loaded = Interface.view () in
      let base =
        interface ~loaded 0 [ Instance { head = 3; candidate = 20 } ]
      in
      let _user = interface ~loaded 1 [ Imported ("Base", base) ] in
      let _again = interface ~loaded 2 [ Imported ("Base", base) ] in
      expect (Interface.candidates loaded 3) |> numbers [ 20 ]);
  it "should bring a module that another session checked to this one" (fun () ->
      let other = Interface.view () in
      let base =
        interface ~loaded:other 0
          [ Bound ("NATURAL", 7); Instance { head = 3; candidate = 20 } ]
      in
      let kept = interface ~loaded:other 1 [ Imported ("Base", base) ] in
      (* A session that has loaded nothing receives the whole of it. *)
      let loaded = Interface.view () in
      let view, user =
        check ~loaded 2 ~looks:[ "NATURAL" ] [ Imported ("Kept", kept) ]
      in
      expect (Interface.candidates loaded 3) |> numbers [ 20 ];
      expect (Interface.builtin ~loaded view "NATURAL") |> binding (Some 7);
      expect user.reusable |> to_equal true)
