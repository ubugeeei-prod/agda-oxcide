let describe, raises, fail = Test.(describe, raises, fail)

let () =
  describe "scalar" @@ fun it ->
  let refuses reason action =
    raises
      ~expected:(Printf.sprintf "Scalar.Refused (Unsupported %S)" reason)
      ~matches:(function
        | Scalar.Refused (Scalar.Unsupported message) ->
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
              match Scalar.definition checked id with _ -> ()))
        [ Check.Hir.first_definition - 1; Check.Hir.global_count checked ]);
  it "should refuse references that do not precede their owner" (fun () ->
      Scalar.earlier ~owner:3 2;
      List.iter
        (fun id ->
          refuses "reference must precede its caller" (fun () ->
              Scalar.earlier ~owner:3 id))
        [ 3; 4 ])
