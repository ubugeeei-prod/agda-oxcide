let () =
  Test.describe "native word selection" @@ fun it ->
  it "should retain both signed immediates across a major collection" (fun () ->
      List.iter
        (fun (low, high) ->
          let code =
            Option.get (Word_select.compile ~if_false:low ~if_true:high)
          in
          Gc.full_major ();
          Test.assert_eq ~expected:low (Word_select.call code false);
          Test.assert_eq ~expected:high (Word_select.call code true))
        [ (min_int, max_int); (42, -1); (17, 17) ])
