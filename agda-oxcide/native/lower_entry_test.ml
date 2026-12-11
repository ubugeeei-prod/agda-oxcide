let describe, assert_eq, raises, fail = Test.(describe, assert_eq, raises, fail)

let () =
  describe "lower_entry" @@ fun it ->
  let refuses reason action =
    raises
      ~expected:(Printf.sprintf "Lower_entry.Refused (Unsupported %S)" reason)
      ~matches:(function
        | Lower_entry.Refused (Lower_entry.Unsupported message) ->
            String.equal message reason
        | _ -> false)
      action
  in
  it "should refuse globals outside the checked HIR" (fun () ->
      let checked =
        match
          Check.run ~path:"empty.agda" (Source.of_string "module empty where\n")
        with
        | Ok checked -> checked
        | Error error -> fail error.message
      in
      List.iter
        (fun id ->
          refuses "global outside the checked HIR" (fun () ->
              match Lower_entry.definition checked id with _ -> ()))
        [ Check.Hir.first_definition - 1; Check.Hir.global_count checked ]);
  it "should refuse references that do not precede their owner" (fun () ->
      Lower_entry.earlier ~owner:3 2;
      List.iter
        (fun id ->
          refuses "reference must precede its caller" (fun () ->
              Lower_entry.earlier ~owner:3 id))
        [ 3; 4 ]);
  it "should run, emit, and dump the entry built in its first block" (fun () ->
      let native, block = Lower_entry.create () in
      Cranelift.return block (Cranelift.iconst block 42);
      assert_eq ~expected:(Ok 42L) (Lower_entry.run native);
      assert_eq ~expected:true (Result.is_ok (Lower_entry.object_code native));
      assert_eq ~expected:true (Result.is_ok (Lower_entry.dump native)));
  it "should report a Cranelift failure as its message" (fun () ->
      let native, _ = Lower_entry.create () in
      assert_eq ~expected:true (Result.is_error (Lower_entry.run native)))
