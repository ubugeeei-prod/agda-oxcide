let () =
  Test.describe "native word selection" @@ fun it ->
  it "should retain both signed immediates across a major collection" (fun () ->
      let available =
        Option.is_some (Word_select.compile ~if_false:0 ~if_true:1)
      in
      List.iter
        (fun (low, high) ->
          match Word_select.compile ~if_false:low ~if_true:high with
          | None ->
              Test.require (not available) "could not create another mapping"
          | Some code ->
              Gc.full_major ();
              Test.assert_eq ~expected:low (Word_select.call code false);
              Test.assert_eq ~expected:high (Word_select.call code true))
        [ (min_int, max_int); (42, -1); (17, 17) ])
