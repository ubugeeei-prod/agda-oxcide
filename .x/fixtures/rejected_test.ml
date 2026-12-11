let describe, equal_string, require = Test.(describe, equal_string, require)

(* Each category under [owned/rejected] holds modules that pinned Agda 2.8.0
   rejects; [./x oracle] confirms the upstream error named in each header.
   agx must reject every module too, and its compact diagnostics are
   snapshotted per category. *)
let () =
  describe "rejected owned fixtures" @@ fun it ->
  let executable =
    match Sys.argv with
    | [| _; executable |] -> Filename.concat (Sys.getcwd ()) executable
    | _ -> Test.fail "expected the checker executable"
  in
  let root = "owned/rejected" in
  let sorted directory =
    Sys.readdir directory |> Array.to_list |> List.sort String.compare
  in
  let reject path =
    let result =
      Exec.run ~timeout:60.
        [
          executable;
          "check";
          "--diagnostics";
          "compact";
          "--color";
          "never";
          path;
        ]
    in
    require
      (result.status = Exec.Exited 1)
      (Printf.sprintf "%s was not rejected: %s" path result.stdout);
    equal_string ~expected:"" result.stdout;
    result.stderr
  in
  List.iter
    (fun category ->
      it
        ("should reject every " ^ category ^ " fixture that Agda rejects")
        (fun () ->
          let directory = Filename.concat root category in
          let diagnostics =
            sorted directory
            |> List.filter (fun name -> Filename.check_suffix name ".agda")
            |> List.map (fun name -> reject (Filename.concat directory name))
          in
          let file = ".snap/rejected_" ^ category ^ ".snap" in
          Snap.check ~file ~path:(".x/fixtures/" ^ file)
            (String.concat "" diagnostics)))
    (sorted root)
